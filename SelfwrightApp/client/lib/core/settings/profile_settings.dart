import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:meta/meta.dart';

import '../db/app_database.dart';

/// Preferences that belong to the person and sync with their data.
@immutable
class ProfileSettings {
  const ProfileSettings({
    this.weekStart = DateTime.monday,
    this.startWithFullForm = false,
    this.defaultReminder = '10',
    this.enabledModules = const {'planner'},
    this.routineSetupOffered = false,
  });

  /// 1 is Monday, 7 is Sunday.
  final int weekStart;
  final bool startWithFullForm;

  /// A reminder code for new timed plans, or `none`.
  final String defaultReminder;
  final Set<String> enabledModules;
  final bool routineSetupOffered;

  static const keys = (
    weekStart: 'weekStart',
    startWithFullForm: 'startWithFullForm',
    defaultReminder: 'defaultReminder',
    enabledModules: 'enabledModules',
    routineSetupOffered: 'routineSetupOffered',
  );

  factory ProfileSettings.fromValues(Map<String, Object?> values) {
    final week = values[keys.weekStart];
    final modules = values[keys.enabledModules];
    return ProfileSettings(
      weekStart: week is int && week >= 1 && week <= 7 ? week : DateTime.monday,
      startWithFullForm: values[keys.startWithFullForm] == true,
      defaultReminder: values[keys.defaultReminder] is String
          ? values[keys.defaultReminder]! as String
          : '10',
      enabledModules: modules is List
          ? {'planner', ...modules.whereType<String>()}
          : const {'planner'},
      routineSetupOffered: values[keys.routineSetupOffered] == true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ProfileSettings &&
      other.weekStart == weekStart &&
      other.startWithFullForm == startWithFullForm &&
      other.defaultReminder == defaultReminder &&
      other.routineSetupOffered == routineSetupOffered &&
      other.enabledModules.length == enabledModules.length &&
      other.enabledModules.containsAll(enabledModules);

  @override
  int get hashCode => Object.hash(
    weekStart,
    startWithFullForm,
    defaultReminder,
    routineSetupOffered,
    Object.hashAllUnordered(enabledModules),
  );
}

class ProfileSettingsRepository {
  ProfileSettingsRepository(this.db);

  final AppDatabase db;

  Stream<ProfileSettings> watch() => (db.select(
    db.profileSettings,
  )..where((t) => t.deleted.equals(false))).watch().map(_fromRows);

  Future<ProfileSettings> load() async => _fromRows(
    await (db.select(
      db.profileSettings,
    )..where((t) => t.deleted.equals(false))).get(),
  );

  static ProfileSettings _fromRows(List<SettingRow> rows) =>
      ProfileSettings.fromValues({
        for (final r in rows) r.id: _decode(r.value),
      });

  static Object? _decode(String raw) {
    try {
      return jsonDecode(raw);
    } on FormatException {
      return null;
    }
  }

  Future<void> set(String key, Object? value) => db.transaction(() async {
    final clock = await db.stamp(Entities.settings, key);
    await db
        .into(db.profileSettings)
        .insertOnConflictUpdate(
          ProfileSettingsCompanion.insert(
            id: key,
            updatedAt: clock,
            deleted: const Value(false),
            deletedAt: const Value(null),
            value: jsonEncode(value),
          ),
        );
  });
}
