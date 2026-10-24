import 'dart:convert';

import 'package:meta/meta.dart';

import '../storage/secret_store.dart';

enum AppTheme { system, light, dark }

enum PlannerRange { week, month }

enum TodoScope { day, month }

/// Where the To-do and Timeline panels go when both show.
enum PanelArrangement {
  /// Side by side on tablets and in landscape, stacked otherwise.
  automatic,

  /// To-do on top, Timeline below.
  stacked,

  /// To-do on the left, Timeline on the right.
  sideBySide,
}

/// How the Planner looks on this phone. Remembered between launches.
@immutable
class PlannerLayout {
  const PlannerLayout({
    this.range = PlannerRange.week,
    this.showTimeline = true,
    this.showTodo = true,
    this.todoScope = TodoScope.day,
    this.showRoutines = true,
    this.dividerFraction = 0.36,
    this.arrangement = PanelArrangement.automatic,
    this.sideDividerFraction = 0.5,
  });

  final PlannerRange range;
  final bool showTimeline;
  final bool showTodo;
  final TodoScope todoScope;
  final bool showRoutines;

  /// The To-do panel's share of the height when the panels are stacked.
  final double dividerFraction;
  final PanelArrangement arrangement;

  /// The To-do panel's share of the width when the panels sit side by side.
  final double sideDividerFraction;

  PlannerLayout copyWith({
    PlannerRange? range,
    bool? showTimeline,
    bool? showTodo,
    TodoScope? todoScope,
    bool? showRoutines,
    double? dividerFraction,
    PanelArrangement? arrangement,
    double? sideDividerFraction,
  }) => PlannerLayout(
    range: range ?? this.range,
    showTimeline: showTimeline ?? this.showTimeline,
    showTodo: showTodo ?? this.showTodo,
    todoScope: todoScope ?? this.todoScope,
    showRoutines: showRoutines ?? this.showRoutines,
    dividerFraction: dividerFraction ?? this.dividerFraction,
    arrangement: arrangement ?? this.arrangement,
    sideDividerFraction: sideDividerFraction ?? this.sideDividerFraction,
  );

  Map<String, dynamic> toJson() => {
    'range': range.name,
    'showTimeline': showTimeline,
    'showTodo': showTodo,
    'todoScope': todoScope.name,
    'showRoutines': showRoutines,
    'dividerFraction': dividerFraction,
    'arrangement': arrangement.name,
    'sideDividerFraction': sideDividerFraction,
  };

  factory PlannerLayout.fromJson(Map<String, dynamic> json) {
    final timeline = json['showTimeline'] as bool? ?? true;
    final todo = json['showTodo'] as bool? ?? true;
    return PlannerLayout(
      range:
          PlannerRange.values.asNameMap()[json['range']] ?? PlannerRange.week,
      // At least one panel always stays on.
      showTimeline: timeline || !todo,
      showTodo: todo,
      todoScope:
          TodoScope.values.asNameMap()[json['todoScope']] ?? TodoScope.day,
      showRoutines: json['showRoutines'] as bool? ?? true,
      dividerFraction: ((json['dividerFraction'] as num?)?.toDouble() ?? 0.36)
          .clamp(0.15, 0.85),
      arrangement:
          PanelArrangement.values.asNameMap()[json['arrangement']] ??
          PanelArrangement.automatic,
      sideDividerFraction:
          ((json['sideDividerFraction'] as num?)?.toDouble() ?? 0.5).clamp(
            0.25,
            0.75,
          ),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PlannerLayout &&
      other.range == range &&
      other.showTimeline == showTimeline &&
      other.showTodo == showTodo &&
      other.todoScope == todoScope &&
      other.showRoutines == showRoutines &&
      other.dividerFraction == dividerFraction &&
      other.arrangement == arrangement &&
      other.sideDividerFraction == sideDividerFraction;

  @override
  int get hashCode => Object.hash(
    range,
    showTimeline,
    showTodo,
    todoScope,
    showRoutines,
    dividerFraction,
    arrangement,
    sideDividerFraction,
  );
}

/// Settings that belong to this phone and never sync: reminders, app lock,
/// theme and layout.
@immutable
class DeviceSettings {
  const DeviceSettings({
    this.lastProfile,
    this.theme = AppTheme.system,
    this.appLock = false,
    this.remindersEnabled = true,
    this.digestEnabled = true,
    this.morningMinute = 8 * 60,
    this.notificationsAsked = false,
    this.exactAlarmAsked = false,
    this.planner = const PlannerLayout(),
    this.lastBackupAt,
    this.backupNudgeAfter,
    this.installedAt,
    this.use24h = true,
  });

  /// Follows the phone's clock setting; stored so notifications, built
  /// without a widget context, format times the same way.
  final bool use24h;

  /// Null on first run.
  final String? lastProfile;
  final AppTheme theme;
  final bool appLock;
  final bool remindersEnabled;
  final bool digestEnabled;

  /// Minutes after midnight, used by the digest and "morning of" reminders.
  final int morningMinute;
  final bool notificationsAsked;
  final bool exactAlarmAsked;
  final PlannerLayout planner;
  final DateTime? lastBackupAt;

  /// The backup reminder stays hidden until this moment.
  final DateTime? backupNudgeAfter;
  final DateTime? installedAt;

  bool get isFirstRun => lastProfile == null;

  DeviceSettings copyWith({
    Object? lastProfile = _unset,
    AppTheme? theme,
    bool? appLock,
    bool? remindersEnabled,
    bool? digestEnabled,
    int? morningMinute,
    bool? notificationsAsked,
    bool? exactAlarmAsked,
    PlannerLayout? planner,
    Object? lastBackupAt = _unset,
    Object? backupNudgeAfter = _unset,
    Object? installedAt = _unset,
    bool? use24h,
  }) => DeviceSettings(
    lastProfile: lastProfile == _unset
        ? this.lastProfile
        : lastProfile as String?,
    theme: theme ?? this.theme,
    appLock: appLock ?? this.appLock,
    remindersEnabled: remindersEnabled ?? this.remindersEnabled,
    digestEnabled: digestEnabled ?? this.digestEnabled,
    morningMinute: morningMinute ?? this.morningMinute,
    notificationsAsked: notificationsAsked ?? this.notificationsAsked,
    exactAlarmAsked: exactAlarmAsked ?? this.exactAlarmAsked,
    planner: planner ?? this.planner,
    lastBackupAt: lastBackupAt == _unset
        ? this.lastBackupAt
        : lastBackupAt as DateTime?,
    backupNudgeAfter: backupNudgeAfter == _unset
        ? this.backupNudgeAfter
        : backupNudgeAfter as DateTime?,
    installedAt: installedAt == _unset
        ? this.installedAt
        : installedAt as DateTime?,
    use24h: use24h ?? this.use24h,
  );

  Map<String, dynamic> toJson() => {
    'lastProfile': lastProfile,
    'theme': theme.name,
    'appLock': appLock,
    'remindersEnabled': remindersEnabled,
    'digestEnabled': digestEnabled,
    'morningMinute': morningMinute,
    'notificationsAsked': notificationsAsked,
    'exactAlarmAsked': exactAlarmAsked,
    'planner': planner.toJson(),
    'lastBackupAt': lastBackupAt?.toUtc().toIso8601String(),
    'backupNudgeAfter': backupNudgeAfter?.toUtc().toIso8601String(),
    'installedAt': installedAt?.toUtc().toIso8601String(),
    'use24h': use24h,
  };

  factory DeviceSettings.fromJson(Map<String, dynamic> json) => DeviceSettings(
    lastProfile: json['lastProfile'] as String?,
    theme: AppTheme.values.asNameMap()[json['theme']] ?? AppTheme.system,
    appLock: json['appLock'] as bool? ?? false,
    remindersEnabled: json['remindersEnabled'] as bool? ?? true,
    digestEnabled: json['digestEnabled'] as bool? ?? true,
    morningMinute: ((json['morningMinute'] as num?)?.toInt() ?? 480).clamp(
      0,
      24 * 60 - 1,
    ),
    notificationsAsked: json['notificationsAsked'] as bool? ?? false,
    exactAlarmAsked: json['exactAlarmAsked'] as bool? ?? false,
    planner: json['planner'] is Map<String, dynamic>
        ? PlannerLayout.fromJson(json['planner'] as Map<String, dynamic>)
        : const PlannerLayout(),
    lastBackupAt: DateTime.tryParse(json['lastBackupAt'] as String? ?? ''),
    backupNudgeAfter: DateTime.tryParse(
      json['backupNudgeAfter'] as String? ?? '',
    ),
    installedAt: DateTime.tryParse(json['installedAt'] as String? ?? ''),
    use24h: json['use24h'] as bool? ?? true,
  );

  static const _key = 'selfwright.v2.device';

  static Future<DeviceSettings> load(SecretStore store) async {
    final raw = await store.read(_key);
    if (raw == null) return const DeviceSettings();
    try {
      return DeviceSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on FormatException {
      return const DeviceSettings();
    }
  }

  Future<void> save(SecretStore store) =>
      store.write(_key, jsonEncode(toJson()));

  @override
  bool operator ==(Object other) =>
      other is DeviceSettings &&
      jsonEncode(other.toJson()) == jsonEncode(toJson());

  @override
  int get hashCode => jsonEncode(toJson()).hashCode;
}

const _unset = Object();
