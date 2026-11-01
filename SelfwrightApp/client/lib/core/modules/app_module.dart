import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../time/local_date.dart';

/// The contract every module implements. The shell builds the module bar
/// from the enabled modules, so adding Fitness later means registering one
/// new module, with no shell changes.
abstract interface class AppModule {
  /// Stable id, such as `planner` or `goals`.
  String get id;

  String label(AppLocalizations l10n);
  IconData get icon;
  IconData get selectedIcon;

  /// Shown only with the Empowered entitlement.
  bool get requiresEmpowered;

  /// Cannot be turned off, like the Planner.
  bool get alwaysEnabled;

  /// The module's routes. Each module keeps its own navigation stack.
  StatefulShellBranch branch();

  /// The centre of the app-wide top bar while this module is active.
  Widget title(BuildContext context);

  /// The module's floating "+" while it is active, or null. The shell
  /// hosts it, so messages at the bottom of the screen float above it.
  Widget? addButton(BuildContext context);

  /// What Goals can measure in this module.
  List<MetricDefinition> metrics();

  /// What the assistant can do in this module.
  List<AssistantTool> tools();

  /// Read-only items this module shows in the Planner, such as bills.
  List<PlannerFeed> plannerFeeds();
}

enum Aggregation {
  count,
  sum,
  average,
  latest,

  /// Sessions attended, against an aim out of a whole period. Needs
  /// [MetricDefinition.sessions].
  attendance,
}

/// One measurement request from the Goals engine.
@immutable
class MetricQuery {
  const MetricQuery({
    required this.measure,
    required this.aggregation,
    required this.from,
    required this.to,
    this.filter = const {},
  });

  final String measure;
  final Aggregation aggregation;
  final Map<String, Object?> filter;
  final LocalDate from;
  final LocalDate to;
}

/// Scheduled sessions of something that repeats, for attendance goals.
/// Skipped sessions are left out, so they count neither for nor against.
@immutable
class SessionCount {
  const SessionCount({
    this.attended = 0,
    this.missed = 0,
    this.upcoming = 0,
    this._whole,
  });

  static const none = SessionCount();

  final int attended;

  /// Sessions that can no longer be attended: past ones never checked off,
  /// and those skipped or removed.
  final int missed;

  /// Sessions not due yet. Today's stays here until the day is over.
  final int upcoming;

  final int? _whole;

  /// Every session the schedule puts in the period, which an aim is out of.
  /// What happened to them makes no difference, and those from before the
  /// task's first day count too, without being missed. With no schedule, the
  /// sessions there are.
  int get whole => _whole ?? attended + missed + upcoming;

  SessionCount operator +(SessionCount other) => SessionCount(
    attended: attended + other.attended,
    missed: missed + other.missed,
    upcoming: upcoming + other.upcoming,
    whole: whole + other.whole,
  );

  @override
  bool operator ==(Object other) =>
      other is SessionCount &&
      other.attended == attended &&
      other.missed == missed &&
      other.upcoming == upcoming &&
      other.whole == whole;

  @override
  int get hashCode => Object.hash(attended, missed, upcoming, whole);

  @override
  String toString() => 'SessionCount($attended, $missed, $upcoming, of $whole)';
}

/// Something a module can measure. [evaluate] watches the module's data
/// through [ref], so goal progress updates as the data changes.
@immutable
class MetricDefinition {
  const MetricDefinition({
    required this.moduleId,
    required this.measure,
    required this.label,
    required this.aggregations,
    required this.evaluate,
    this.sessions,
    this.describe,
  });

  final String moduleId;
  final String measure;
  final String Function(AppLocalizations l10n) label;
  final Set<Aggregation> aggregations;
  final num Function(Ref ref, MetricQuery query) evaluate;

  /// Scheduled sessions of what the query's filter picks, for
  /// [Aggregation.attendance]. Null for measures without a schedule.
  final SessionCount Function(Ref ref, MetricQuery query)? sessions;

  /// The current name of what [filter] picks, such as a routine's title,
  /// or null once it no longer exists.
  final String? Function(Ref ref, Map<String, Object?> filter)? describe;
}

/// A tool the assistant can call. Write tools ask for confirmation first.
@immutable
class AssistantTool {
  const AssistantTool({
    required this.name,
    required this.description,
    required this.parameters,
    this.writes = false,
  });

  final String name;
  final String description;

  /// JSON schema of the arguments.
  final Map<String, Object?> parameters;
  final bool writes;
}

/// A read-only item another module shows in the Planner.
@immutable
class FeedItem {
  const FeedItem({
    required this.moduleId,
    required this.sourceId,
    required this.title,
    required this.date,
    this.startMinute,
    this.durationMin = 30,
    this.reminderMinutesBefore = const [],
    this.remindMorningOf = false,
    this.done = false,
    this.actionLabel,
  });

  final String moduleId;

  /// The record's id in its own module.
  final String sourceId;
  final String title;
  final LocalDate date;

  /// Null shows the item in the To-do panel; a time puts it on the timeline.
  final int? startMinute;
  final int durationMin;

  /// Reminders go through the same scheduler as the Planner's own.
  final List<int> reminderMinutesBefore;
  final bool remindMorningOf;

  /// Owned by the source module.
  final bool done;

  /// The source module's main action, such as "Mark paid".
  final String Function(AppLocalizations l10n)? actionLabel;

  String get key => '$moduleId/$sourceId@${date.toIso()}';
}

/// A source of [FeedItem]s. [items] watches the module's data through
/// [ref]; [open] shows the item in its own module.
abstract interface class PlannerFeed {
  String get moduleId;
  List<FeedItem> items(Ref ref, LocalDate from, LocalDate to);
  void open(BuildContext context, WidgetRef ref, FeedItem item);
  Future<void> runAction(WidgetRef ref, FeedItem item);
}
