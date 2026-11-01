import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:meta/meta.dart';

import '../../../core/db/app_database.dart';
import '../../../core/ids.dart';
import '../../../core/sync/fractional_index.dart';
import '../../../core/time/local_date.dart';
import '../domain/event.dart';
import '../domain/occurrence.dart';
import 'mappers.dart';

/// Restores what an action changed. Shown as Undo on a snackbar.
typedef UndoAction = Future<void> Function();

enum EditScope { thisEvent, thisAndFollowing, allEvents }

/// The Planner's raw data, before occurrences are expanded.
@immutable
class PlannerData {
  const PlannerData({
    this.events = const [],
    this.exceptions = const [],
    this.completions = const [],
  });

  final List<PlannerEvent> events;
  final List<EventException> exceptions;
  final List<Completion> completions;
}

class ValidationFailure implements Exception {
  const ValidationFailure(this.issues);

  final List<ValidationIssue> issues;

  @override
  String toString() => 'ValidationFailure(${issues.map((i) => i.name)})';
}

/// Days a deleted event stays in Trash.
const trashDays = 30;

class PlannerRepository {
  PlannerRepository(this.db, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final AppDatabase db;
  final DateTime Function() _now;

  Stream<PlannerData> watch() => db
      .watchTables({db.events, db.eventExceptions, db.eventCompletions})
      .asyncMap((_) => load());

  Future<PlannerData> load() => db.transaction(() async {
    final events = await (db.select(
      db.events,
    )..where((t) => t.deleted.equals(false))).get();
    final exceptions = await (db.select(
      db.eventExceptions,
    )..where((t) => t.deleted.equals(false))).get();
    final completions = await (db.select(
      db.eventCompletions,
    )..where((t) => t.deleted.equals(false))).get();
    return PlannerData(
      events: events.map(eventFromRow).toList(),
      exceptions: exceptions.map(exceptionFromRow).toList(),
      completions: completions.map(completionFromRow).toList(),
    );
  });

  // ---------------------------------------------------------------------
  // Creating and saving
  // ---------------------------------------------------------------------

  /// Saves a new event at the end of the manual order.
  Future<PlannerEvent> create(EventFields fields) => db.transaction(() async {
    final last = await db
        .customSelect(
          'SELECT MAX(sort_order) AS k FROM events WHERE deleted = 0',
          readsFrom: {db.events},
        )
        .getSingle();
    final key = last.read<String?>('k');
    final event = PlannerEvent(
      fields.copyWith(
        sortOrder: keyBetween(
          key != null && isValidKey(key) ? key : null,
          null,
        ),
      ),
    );
    await _write(event);
    return event;
  });

  /// Writes an event as a local edit.
  Future<void> save(PlannerEvent event) => db.transaction(() => _write(event));

  Future<void> _write(PlannerEvent event) async {
    final issues = validateEvent(event.fields);
    if (issues.isNotEmpty) throw ValidationFailure(issues);
    final clock = await db.stamp(Entities.events, event.id);
    await db.into(db.events).insertOnConflictUpdate(rowFromEvent(event, clock));
  }

  // ---------------------------------------------------------------------
  // Editing and deleting with scopes
  // ---------------------------------------------------------------------

  /// Whether an edit can apply to a single occurrence. Changing the repeat
  /// or removing the date or time only makes sense for the series.
  static bool canEditSingle(Occurrence occurrence, EventFields edited) {
    final series = occurrence.event.fields;
    if (!occurrence.event.repeatsOnCalendar) return false;
    return edited.date != null &&
        edited.repeatMode == series.repeatMode &&
        edited.repeat == series.repeat &&
        (series.startMinute == null) == (edited.startMinute == null) &&
        edited.timeMode == series.timeMode;
  }

  /// Applies an edit made on the review card for [occurrence].
  Future<UndoAction> editOccurrence(
    Occurrence occurrence,
    EventFields edited,
    EditScope scope,
  ) => db.transaction(() async {
    final journal = _Journal(db);
    final event = occurrence.event;
    if (!event.repeatsOnCalendar || scope == EditScope.allEvents) {
      await journal.capture(Entities.events, event.id);
      await _write(PlannerEvent(_seriesEdit(occurrence, edited)));
      if (event.repeatsOnCalendar) {
        await _editOtherParts(journal, occurrence, edited);
      }
    } else if (scope == EditScope.thisEvent) {
      await _writeOverride(journal, occurrence, edited);
    } else {
      await _splitSeries(journal, occurrence, edited);
    }
    return journal.undo;
  });

  /// "All events": keeps the series' own start date unless this
  /// occurrence's date was moved, in which case the series shifts too.
  EventFields _seriesEdit(Occurrence occurrence, EventFields edited) {
    final event = occurrence.event;
    final base = event.fields;
    var result = edited.copyWith(
      id: base.id,
      seriesId: base.seriesId,
      createdAt: base.createdAt,
      sortOrder: base.sortOrder,
    );
    if (event.repeatsOnCalendar && base.date != null) {
      final shown = occurrence.date ?? base.date!;
      final target = edited.date ?? shown;
      final anchor = base.date!.addDays(shown.daysUntil(target));
      final rule = edited.repeat == base.repeat
          ? base.repeat?.followAnchor(base.date!, anchor)
          : edited.repeat;
      result = result.copyWith(date: anchor, repeat: rule);
    } else if (event.repeatsAfterDone && edited.date == occurrence.date) {
      // The shown date is derived from the last check-off; keep it derived
      // so a changed gap takes effect.
      result = result.copyWith(date: base.date);
    }
    return result;
  }

  /// "All events" for a series that "This and following" split: the other
  /// parts get what the edit changed. Each keeps its own day and repeat,
  /// which set the dates it covers.
  Future<void> _editOtherParts(
    _Journal journal,
    Occurrence occurrence,
    EventFields edited,
  ) async {
    final event = occurrence.event;
    final shown = fieldsForOccurrence(occurrence);
    final rows =
        await (db.select(db.events)..where(
              (t) =>
                  t.seriesId.equals(event.seriesId) &
                  t.deleted.equals(false) &
                  t.id.equals(event.id).not(),
            ))
            .get();
    for (final part in rows.map(eventFromRow)) {
      final next = _withChanges(shown, edited, part.fields);
      if (next == part.fields) continue;
      await journal.capture(Entities.events, part.id);
      await _write(PlannerEvent(next));
    }
  }

  /// [part] with what changed from [before] to [after], apart from the day
  /// and the repeat.
  static EventFields _withChanges(
    EventFields before,
    EventFields after,
    EventFields part,
  ) {
    var f = part;
    if (after.title != before.title) f = f.copyWith(title: after.title);
    if (after.description != before.description) {
      f = f.copyWith(description: after.description);
    }
    if (after.startMinute != before.startMinute) {
      f = f.copyWith(startMinute: after.startMinute);
    }
    if (after.durationMin != before.durationMin) {
      f = f.copyWith(durationMin: after.durationMin);
    }
    if (after.timeMode != before.timeMode ||
        after.timeZone != before.timeZone) {
      f = f.copyWith(timeMode: after.timeMode, timeZone: after.timeZone);
    }
    if (after.intent != before.intent) f = f.copyWith(intent: after.intent);
    if (after.userKind != before.userKind) {
      f = f.copyWith(userKind: after.userKind);
    }
    if (after.userCheckable != before.userCheckable) {
      f = f.copyWith(userCheckable: after.userCheckable);
    }
    if (after.importance != before.importance) {
      f = f.copyWith(importance: after.importance);
    }
    if (!_sameItems(after.reminders, before.reminders)) {
      f = f.copyWith(reminders: after.reminders);
    }
    if (!_sameItems(after.tags, before.tags)) f = f.copyWith(tags: after.tags);
    return f;
  }

  Future<void> _writeOverride(
    _Journal journal,
    Occurrence occurrence,
    EventFields edited,
  ) async {
    final instance = occurrence.instanceDate!;
    final base = occurrence.event.fields;
    final override = OccurrenceOverride(
      date: edited.date == instance ? null : edited.date,
      startMinute: edited.startMinute == base.startMinute
          ? null
          : edited.startMinute,
      durationMin: edited.effectiveDuration == base.effectiveDuration
          ? null
          : edited.durationMin,
      title: edited.title.trim() == base.title ? null : edited.title.trim(),
      description: edited.description.trim() == base.description
          ? null
          : edited.description.trim(),
      importance: edited.importance == base.importance
          ? null
          : edited.importance,
      checkable: deriveCheckable(edited) == occurrence.event.checkable
          ? null
          : deriveCheckable(edited),
      reminders: _sameItems(edited.reminders, base.reminders)
          ? null
          : edited.reminders,
    );
    final moved = override.date != null || override.startMinute != null;
    await _putException(
      journal,
      occurrence.event.id,
      instance,
      override.isEmpty
          ? null
          : (moved ? ExceptionAction.moved : ExceptionAction.edited),
      override,
    );
  }

  static bool _sameItems<T>(List<T> a, List<T> b) =>
      a.length == b.length && a.every(b.contains);

  Future<void> _putException(
    _Journal journal,
    String eventId,
    LocalDate instance,
    ExceptionAction? action,
    OccurrenceOverride override,
  ) async {
    final id = occurrenceRecordId('exception', eventId, instance.toIso());
    await journal.capture(Entities.exceptions, id);
    if (action == null) {
      if (await db.rowJson(Entities.exceptions, id) != null) {
        await db.tombstone(Entities.exceptions, id);
      }
      return;
    }
    final clock = await db.stamp(Entities.exceptions, id);
    await db
        .into(db.eventExceptions)
        .insertOnConflictUpdate(
          ExceptionsRowBuilder.build(
            id: id,
            eventId: eventId,
            date: instance,
            action: action,
            override: override,
            clock: clock,
          ),
        );
  }

  /// "This and following": ends the series the day before this occurrence
  /// and starts a new one from it. Both halves keep the series id.
  Future<void> _splitSeries(
    _Journal journal,
    Occurrence occurrence,
    EventFields edited,
  ) async {
    final event = occurrence.event;
    final base = event.fields;
    final instance = occurrence.instanceDate!;
    if (instance <= base.date!) {
      await journal.capture(Entities.events, event.id);
      await _write(PlannerEvent(_seriesEdit(occurrence, edited)));
      return;
    }
    await journal.capture(Entities.events, event.id);
    final oldRule = base.repeat!;
    await _write(
      PlannerEvent(base.copyWith(repeat: oldRule.endingBefore(instance))),
    );

    final newAnchor = edited.date ?? instance;
    var newRule = edited.repeat;
    final ruleUnchanged = edited.repeat == oldRule;
    if (ruleUnchanged) {
      newRule = oldRule.followAnchor(instance, newAnchor);
      if (oldRule.count != null) {
        final remaining =
            oldRule.count! - oldRule.countBefore(base.date!, instance);
        newRule = newRule.endingAfter(remaining < 1 ? 1 : remaining);
      }
    }
    final nextId = newId();
    await journal.capture(Entities.events, nextId);
    await _write(
      PlannerEvent(
        edited.copyWith(
          id: nextId,
          seriesId: base.seriesId,
          date: newAnchor,
          repeat: newRule,
          createdAt: _now().toUtc(),
          sortOrder: base.sortOrder,
        ),
      ),
    );

    // Single-day changes and early check-offs after the split follow the
    // new series when its dates are unchanged; otherwise they are dropped.
    final keepDates =
        ruleUnchanged &&
        newAnchor == instance &&
        edited.startMinute == base.startMinute;
    final laterExceptions =
        await (db.select(db.eventExceptions)..where(
              (t) =>
                  t.eventId.equals(event.id) &
                  t.deleted.equals(false) &
                  t.occurrenceDate.isBiggerOrEqualValue(instance.toIso()),
            ))
            .get();
    for (final row in laterExceptions) {
      await journal.capture(Entities.exceptions, row.id);
      await db.tombstone(Entities.exceptions, row.id);
      if (keepDates) {
        final moved = exceptionFromRow(row);
        await _putException(
          journal,
          nextId,
          moved.occurrenceDate,
          moved.action,
          moved.override,
        );
      }
    }
    final laterCompletions =
        await (db.select(db.eventCompletions)..where(
              (t) =>
                  t.eventId.equals(event.id) &
                  t.deleted.equals(false) &
                  t.occurrenceDate.isBiggerOrEqualValue(instance.toIso()),
            ))
            .get();
    for (final row in laterCompletions) {
      await journal.capture(Entities.completions, row.id);
      await db.tombstone(Entities.completions, row.id);
      if (keepDates) {
        final c = completionFromRow(row);
        await _putCompletion(
          journal,
          eventId: nextId,
          seriesId: base.seriesId,
          instance: c.occurrenceDate,
          status: c.status,
          at: c.completedAt,
        );
      }
    }
  }

  Future<UndoAction> deleteOccurrence(Occurrence occurrence, EditScope scope) =>
      db.transaction(() async {
        final journal = _Journal(db);
        final event = occurrence.event;
        final instance = occurrence.instanceDate;
        if (!event.repeatsOnCalendar || instance == null) {
          await journal.capture(Entities.events, event.id);
          await db.tombstone(Entities.events, event.id);
        } else if (scope == EditScope.thisEvent) {
          await _putException(
            journal,
            event.id,
            instance,
            ExceptionAction.cancelled,
            const OccurrenceOverride(),
          );
        } else {
          // "All events" removes every part of the series, and "This and
          // following" every part from this occurrence on, including the
          // parts that "This and following" edits split off.
          final rows =
              await (db.select(db.events)..where(
                    (t) =>
                        t.seriesId.equals(event.seriesId) &
                        t.deleted.equals(false),
                  ))
                  .get();
          for (final part in rows.map(eventFromRow)) {
            final start = part.date;
            if (scope == EditScope.allEvents ||
                (start != null && start >= instance)) {
              await journal.capture(Entities.events, part.id);
              await db.tombstone(Entities.events, part.id);
            } else if (start != null && part.repeatsOnCalendar) {
              final rule = part.fields.repeat!;
              final last = rule.lastDate(start);
              // A part that already ended earlier keeps its own end.
              if (last != null && last < instance) continue;
              await journal.capture(Entities.events, part.id);
              await _write(
                PlannerEvent(
                  part.fields.copyWith(repeat: rule.endingBefore(instance)),
                ),
              );
            }
          }
        }
        return journal.undo;
      });

  // ---------------------------------------------------------------------
  // Check-offs
  // ---------------------------------------------------------------------

  /// Marks one occurrence done or skipped, or clears it with a null status.
  Future<UndoAction> setStatus(
    Occurrence occurrence,
    CompletionStatus? status,
  ) => setStatusFor(
    eventId: occurrence.event.id,
    seriesId: occurrence.event.seriesId,
    instance: occurrence.instanceDate,
    status: status,
  );

  Future<UndoAction> setStatusFor({
    required String eventId,
    required String seriesId,
    required LocalDate? instance,
    required CompletionStatus? status,
  }) => db.transaction(() async {
    final journal = _Journal(db);
    await _putCompletion(
      journal,
      eventId: eventId,
      seriesId: seriesId,
      instance: instance,
      status: status,
      at: _now().toUtc(),
    );
    return journal.undo;
  });

  Future<void> _putCompletion(
    _Journal journal, {
    required String eventId,
    required String seriesId,
    required LocalDate? instance,
    required CompletionStatus? status,
    required DateTime at,
  }) async {
    final id = occurrenceRecordId('completion', eventId, instance?.toIso());
    await journal.capture(Entities.completions, id);
    if (status == null) {
      final existing = await db.rowJson(Entities.completions, id);
      if (existing != null && existing['deleted'] != true) {
        await db.tombstone(Entities.completions, id);
      }
      return;
    }
    final clock = await db.stamp(Entities.completions, id);
    await db
        .into(db.eventCompletions)
        .insertOnConflictUpdate(
          EventCompletionsCompanion.insert(
            id: id,
            updatedAt: clock,
            deleted: const Value(false),
            deletedAt: const Value(null),
            eventId: eventId,
            seriesId: seriesId,
            occurrenceDate: Value(instance?.toIso() ?? ''),
            status: status.name,
            completedAt: at.toUtc(),
          ),
        );
  }

  // ---------------------------------------------------------------------
  // Moving and ordering
  // ---------------------------------------------------------------------

  /// Moves one occurrence to another day, keeping its time.
  Future<UndoAction> moveOccurrence(Occurrence occurrence, LocalDate to) =>
      db.transaction(() async {
        final journal = _Journal(db);
        final event = occurrence.event;
        final instance = occurrence.instanceDate;
        if (event.repeatsOnCalendar && instance != null) {
          final current =
              occurrence.exception?.override ?? const OccurrenceOverride();
          await _putException(
            journal,
            event.id,
            instance,
            to == instance && current.startMinute == null
                ? null
                : ExceptionAction.moved,
            OccurrenceOverride(
              date: to == instance ? null : to,
              startMinute: current.startMinute,
              durationMin: current.durationMin,
              title: current.title,
              description: current.description,
              importance: current.importance,
              checkable: current.checkable,
              reminders: current.reminders,
            ),
          );
        } else {
          // One-time items move outright. A repeat-after-done item moves its
          // next due date, which the snapshot reads from the start date. An
          // "as soon as I can" item with a deadline stays one, by a new day.
          await journal.capture(Entities.events, event.id);
          await _write(
            PlannerEvent(
              event.fields.deadline != null
                  ? event.fields.copyWith(deadline: to)
                  : event.fields.copyWith(date: to),
            ),
          );
        }
        return journal.undo;
      });

  /// Gives [moved] a manual order between its new neighbours. Falls back to
  /// renumbering the section when the neighbours have no usable keys.
  Future<void> reorder(List<Occurrence> section, int movedIndex) =>
      db.transaction(() async {
        String? keyOf(int i) {
          if (i < 0 || i >= section.length) return null;
          final key = section[i].event.fields.sortOrder;
          return key != null && isValidKey(key) ? key : null;
        }

        final before = keyOf(movedIndex - 1);
        final after = keyOf(movedIndex + 1);
        final hasBefore = movedIndex == 0 || before != null;
        final hasAfter = movedIndex == section.length - 1 || after != null;
        if (hasBefore &&
            hasAfter &&
            (before == null || after == null || before.compareTo(after) < 0)) {
          final event = section[movedIndex].event;
          await _write(
            PlannerEvent(
              event.fields.copyWith(sortOrder: keyBetween(before, after)),
            ),
          );
          return;
        }
        final keys = keysAfter(null, section.length);
        final seen = <String>{};
        for (var i = 0; i < section.length; i++) {
          final event = section[i].event;
          if (!seen.add(event.id)) continue;
          await _write(PlannerEvent(event.fields.copyWith(sortOrder: keys[i])));
        }
      });

  // ---------------------------------------------------------------------
  // Trash
  // ---------------------------------------------------------------------

  /// Events deleted within the last [trashDays] days, newest first.
  Stream<List<(PlannerEvent, DateTime)>> watchTrash() {
    final query = db.select(db.events)
      ..where((t) => t.deleted.equals(true) & t.deletedAt.isNotNull())
      ..orderBy([(t) => OrderingTerm.desc(t.deletedAt)]);
    return query.watch().map((rows) {
      final cutoff = _now().subtract(const Duration(days: trashDays));
      return [
        for (final r in rows)
          if (r.deletedAt!.isAfter(cutoff)) (eventFromRow(r), r.deletedAt!),
      ];
    });
  }

  Future<void> restore(String eventId) => db.transaction(() async {
    final row = await db.rowJson(Entities.events, eventId);
    if (row == null) return;
    await db.putRowJson(Entities.events, {
      ...row,
      'deleted': false,
      'deletedAt': null,
    });
  });

  /// Removes an event from Trash for good. Content-free tombstones stay
  /// behind for sync, dated past the Trash window.
  Future<void> deleteForever(String eventId) => db.transaction(() async {
    final row = await db.rowJson(Entities.events, eventId);
    if (row == null) return;
    final past = _now().toUtc().subtract(const Duration(days: trashDays + 1));
    await _forget(row, past);
  });

  /// Forgets events that have been in Trash for more than [trashDays]
  /// days, as [deleteForever] does.
  Future<void> forgetExpiredTrash() => db.transaction(() async {
    final cutoff = _now().subtract(const Duration(days: trashDays));
    final rows = await (db.select(
      db.events,
    )..where((t) => t.deleted.equals(true) & t.title.equals('').not())).get();
    for (final r in rows) {
      final deletedAt = r.deletedAt;
      if (deletedAt != null && deletedAt.isBefore(cutoff)) {
        await _forget(r.toJson(), deletedAt);
      }
    }
  });

  /// Blanks a deleted event and deletes what was recorded for its
  /// occurrences. Single-day changes can carry their own title and notes,
  /// so their overrides are blanked too.
  Future<void> _forget(Map<String, dynamic> event, DateTime deletedAt) async {
    final eventId = event['id'] as String;
    final at = deletedAt.millisecondsSinceEpoch;
    await db.putRowJson(Entities.events, {
      ...event,
      'title': '',
      'description': '',
      'tags': '[]',
      'deleted': true,
      'deletedAt': at,
    });
    final exceptions = await (db.select(
      db.eventExceptions,
    )..where((t) => t.eventId.equals(eventId))).get();
    for (final r in exceptions) {
      await db.putRowJson(Entities.exceptions, {
        ...r.toJson(),
        'overrides': '{}',
        'deleted': true,
        'deletedAt': at,
      });
    }
    final completions = await (db.select(
      db.eventCompletions,
    )..where((t) => t.eventId.equals(eventId) & t.deleted.equals(false))).get();
    for (final r in completions) {
      await db.putRowJson(Entities.completions, {
        ...r.toJson(),
        'deleted': true,
        'deletedAt': at,
      });
    }
  }
}

/// Builds exception rows; kept apart so the JSON encoding lives in one place.
abstract final class ExceptionsRowBuilder {
  static EventExceptionsCompanion build({
    required String id,
    required String eventId,
    required LocalDate date,
    required ExceptionAction action,
    required OccurrenceOverride override,
    required String clock,
  }) => EventExceptionsCompanion.insert(
    id: id,
    updatedAt: clock,
    deleted: const Value(false),
    deletedAt: const Value(null),
    eventId: eventId,
    occurrenceDate: date.toIso(),
    action: action.name,
    overrides: Value(jsonEncode(override.toJson())),
  );
}

/// Records rows before a change so the change can be undone as new local
/// edits, which then sync like any other edit.
class _Journal {
  _Journal(this.db);

  final AppDatabase db;
  final _before = <(String, String, Map<String, dynamic>?)>[];
  final _seen = <String>{};

  Future<void> capture(String entity, String id) async {
    if (!_seen.add('$entity/$id')) return;
    _before.add((entity, id, await db.rowJson(entity, id)));
  }

  Future<void> undo() => db.transaction(() async {
    for (final (entity, id, row) in _before.reversed) {
      if (row == null) {
        final now = await db.rowJson(entity, id);
        if (now != null && now['deleted'] != true) {
          await db.tombstone(entity, id);
        }
      } else {
        await db.putRowJson(entity, row);
      }
    }
  });
}
