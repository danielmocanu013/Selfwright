import 'dart:math';

import 'package:drift/drift.dart';

import '../sync/hlc.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// Names of synced record types, used in the outbox, exports and backups.
abstract final class Entities {
  static const events = 'events';
  static const exceptions = 'event_exceptions';
  static const completions = 'event_completions';
  static const goals = 'goals';
  static const settings = 'profile_settings';

  static const all = [events, exceptions, completions, goals, settings];
}

/// One person's encrypted on-device database. The guest and every signed-in
/// account get their own file, so their data never mixes by accident.
@DriftDatabase(
  tables: [
    Events,
    EventExceptions,
    EventCompletions,
    Goals,
    ProfileSettings,
    Outbox,
    Meta,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement(
        'CREATE INDEX events_date ON events(date) WHERE deleted = 0',
      );
      await customStatement('CREATE INDEX events_series ON events(series_id)');
      await customStatement(
        'CREATE INDEX completions_event '
        'ON event_completions(event_id, occurrence_date)',
      );
      await customStatement(
        'CREATE INDEX exceptions_event '
        'ON event_exceptions(event_id, occurrence_date)',
      );
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.addColumn(events, events.deadline);
    },
  );

  /// The synced tables, keyed by entity name.
  Map<String, TableInfo<Table, Object?>> get syncedTables => {
    Entities.events: events,
    Entities.exceptions: eventExceptions,
    Entities.completions: eventCompletions,
    Entities.goals: goals,
    Entities.settings: profileSettings,
  };

  /// The clock as stored in the file. It is read again for every write:
  /// another connection to the same file, such as the reminder action
  /// handler, may have moved it on since this one last wrote.
  Future<Hlc> _loadClock() async {
    final rows = await (select(
      meta,
    )..where((m) => m.key.isIn(const ['hlc', 'node']))).get();
    final values = {for (final r in rows) r.key: r.value};
    var node = values['node'];
    if (node == null) {
      node = _randomNode();
      await into(
        meta,
      ).insertOnConflictUpdate(MetaCompanion.insert(key: 'node', value: node));
    }
    final saved = values['hlc'];
    if (saved == null) return Hlc.zero(node);
    final parsed = Hlc.parse(saved);
    return Hlc(parsed.millis, parsed.counter, node);
  }

  static String _randomNode() {
    final random = Random.secure();
    const alphabet = 'abcdefghijklmnopqrstuvwxyz0123456789';
    return List.generate(10, (_) => alphabet[random.nextInt(36)]).join();
  }

  /// Stamps a write to [entity]/[id]: advances the clock and queues the
  /// record for sync. Call it inside the same transaction as the write.
  Future<String> stamp(String entity, String id) async {
    final next = (await _loadClock()).tick(_now().millisecondsSinceEpoch);
    final encoded = next.encode();
    await into(
      meta,
    ).insertOnConflictUpdate(MetaCompanion.insert(key: 'hlc', value: encoded));
    await into(outbox).insertOnConflictUpdate(
      OutboxCompanion.insert(entity: entity, recordId: id, clock: encoded),
    );
    return encoded;
  }

  Future<String?> readMeta(String key) async => (await (select(
    meta,
  )..where((m) => m.key.equals(key))).getSingleOrNull())?.value;

  Future<void> writeMeta(String key, String? value) async {
    if (value == null) {
      await (delete(meta)..where((m) => m.key.equals(key))).go();
    } else {
      await into(meta)
          .insertOnConflictUpdate(MetaCompanion.insert(key: key, value: value));
    }
  }

  /// Emits whenever any of [tables] changes through this connection.
  Stream<void> watchTables(
    Set<ResultSetImplementation<dynamic, dynamic>> tables,
  ) => customSelect('SELECT 1', readsFrom: tables).watch().map((_) {});

  /// Re-runs every watched query. Call after another isolate, such as a
  /// notification action handler, wrote to the same file.
  void notifyExternalChange() => markTablesUpdated(allTables);

  /// Every row of the synced tables, tombstones included, as JSON.
  Future<Map<String, List<Map<String, dynamic>>>> exportRows() async => {
    Entities.events: [for (final r in await select(events).get()) r.toJson()],
    Entities.exceptions: [
      for (final r in await select(eventExceptions).get()) r.toJson(),
    ],
    Entities.completions: [
      for (final r in await select(eventCompletions).get()) r.toJson(),
    ],
    Entities.goals: [for (final r in await select(goals).get()) r.toJson()],
    Entities.settings: [
      for (final r in await select(profileSettings).get()) r.toJson(),
    ],
  };

  /// Applies rows from a backup or another device. Per record the newer
  /// clock wins, and a tombstone beats older edits. Returns the number of
  /// rows that changed.
  Future<int> mergeRows(String entity, Iterable<Map<String, dynamic>> rows) =>
      transaction(() async {
        final table = syncedTables[entity];
        if (table == null) throw ArgumentError.value(entity, 'entity');
        var clock = await _loadClock();
        var changed = 0;
        for (final json in rows) {
          final id = json['id'];
          final remote = json['updatedAt'];
          if (id is! String || remote is! String) {
            throw const FormatException('A record is missing its id or clock.');
          }
          final remoteClock = Hlc.parse(remote);
          final local = await customSelect(
            'SELECT updated_at FROM ${table.actualTableName} WHERE id = ?',
            variables: [Variable(id)],
            readsFrom: {table},
          ).getSingleOrNull();
          final localStamp = local?.read<String>('updated_at');
          if (localStamp != null && localStamp.compareTo(remote) >= 0) continue;
          try {
            clock = clock.receive(remoteClock, _now().millisecondsSinceEpoch);
          } on StateError {
            // A clock far in the future would freeze every later edit.
            continue;
          }
          await _upsertJson(entity, json);
          await into(outbox).insertOnConflictUpdate(
            OutboxCompanion.insert(entity: entity, recordId: id, clock: remote),
          );
          changed++;
        }
        await writeMeta('hlc', clock.encode());
        return changed;
      });

  /// One synced row as JSON, tombstones included, or null if it never
  /// existed.
  Future<Map<String, dynamic>?> rowJson(String entity, String id) async =>
      switch (entity) {
        Entities.events => (await (select(
          events,
        )..where((t) => t.id.equals(id))).getSingleOrNull())?.toJson(),
        Entities.exceptions => (await (select(
          eventExceptions,
        )..where((t) => t.id.equals(id))).getSingleOrNull())?.toJson(),
        Entities.completions => (await (select(
          eventCompletions,
        )..where((t) => t.id.equals(id))).getSingleOrNull())?.toJson(),
        Entities.goals => (await (select(
          goals,
        )..where((t) => t.id.equals(id))).getSingleOrNull())?.toJson(),
        Entities.settings => (await (select(
          profileSettings,
        )..where((t) => t.id.equals(id))).getSingleOrNull())?.toJson(),
        _ => throw ArgumentError.value(entity, 'entity'),
      };

  /// Writes a row from JSON as a new local edit, with a fresh clock.
  Future<void> putRowJson(String entity, Map<String, dynamic> json) async {
    final id = json['id'] as String;
    final clock = await stamp(entity, id);
    await _upsertJson(entity, {...json, 'updatedAt': clock});
  }

  /// Marks a row deleted. The tombstone syncs, so other phones delete it
  /// too.
  Future<void> tombstone(String entity, String id) async {
    final table = syncedTables[entity];
    if (table == null) throw ArgumentError.value(entity, 'entity');
    final clock = await stamp(entity, id);
    await customUpdate(
      'UPDATE ${table.actualTableName} '
      'SET deleted = 1, deleted_at = ?, updated_at = ? WHERE id = ?',
      variables: [
        Variable(_now().toUtc().toIso8601String()),
        Variable(clock),
        Variable(id),
      ],
      updates: {table},
    );
  }

  Future<void> _upsertJson(String entity, Map<String, dynamic> json) =>
      switch (entity) {
        Entities.events => into(
          events,
        ).insertOnConflictUpdate(EventRow.fromJson(json)),
        Entities.exceptions => into(
          eventExceptions,
        ).insertOnConflictUpdate(ExceptionRow.fromJson(json)),
        Entities.completions => into(
          eventCompletions,
        ).insertOnConflictUpdate(CompletionRow.fromJson(json)),
        Entities.goals => into(
          goals,
        ).insertOnConflictUpdate(GoalRow.fromJson(json)),
        Entities.settings => into(
          profileSettings,
        ).insertOnConflictUpdate(SettingRow.fromJson(json)),
        _ => throw ArgumentError.value(entity, 'entity'),
      };

  /// Removes tombstones deleted before [cutoff]. Sync keeps them for a year
  /// so a phone that was offline cannot bring deleted records back.
  Future<void> purgeTombstones(DateTime cutoff) => transaction(() async {
    // Check-offs and single-day changes go with their event, deleted
    // themselves or not, so none is left behind without it.
    const purgedEvents =
        'SELECT id FROM events WHERE deleted = 1 AND deleted_at < ?';
    for (final entity in const [Entities.exceptions, Entities.completions]) {
      final table = syncedTables[entity]!.actualTableName;
      await customStatement(
        'DELETE FROM outbox WHERE entity = ? AND record_id IN '
        '(SELECT id FROM $table WHERE event_id IN ($purgedEvents))',
        [entity, cutoff.toUtc().toIso8601String()],
      );
      await customStatement(
        'DELETE FROM $table WHERE event_id IN ($purgedEvents)',
        [cutoff.toUtc().toIso8601String()],
      );
    }
    for (final entry in syncedTables.entries) {
      final table = entry.value.actualTableName;
      await customStatement(
        'DELETE FROM outbox WHERE entity = ? AND record_id IN '
        '(SELECT id FROM $table WHERE deleted = 1 AND deleted_at < ?)',
        [entry.key, cutoff.toUtc().toIso8601String()],
      );
      await customStatement(
        'DELETE FROM $table WHERE deleted = 1 AND deleted_at < ?',
        [cutoff.toUtc().toIso8601String()],
      );
    }
  });
}
