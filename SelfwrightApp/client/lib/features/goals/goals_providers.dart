import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';

import '../../app/providers.dart';
import '../../core/modules/app_module.dart';
import '../../core/time/local_date.dart';
import 'data/goal_repository.dart';
import 'domain/goal.dart';

/// Free accounts get one active, single-module goal.
const freeActiveGoals = 1;

final goalRepositoryProvider = Provider(
  (ref) => GoalRepository(ref.watch(databaseProvider)),
);

final goalsProvider = StreamProvider<List<Goal>>(
  (ref) => ref.watch(goalRepositoryProvider).watch(),
);

final activeGoalsProvider = Provider<List<Goal>>(
  (ref) => [
    for (final g in ref.watch(goalsProvider).value ?? const <Goal>[])
      if (!g.archived) g,
  ],
);

MetricDefinition? metricFor(List<AppModule> modules, Goal goal) {
  for (final m in modules) {
    if (m.id != goal.module) continue;
    for (final def in m.metrics()) {
      if (def.measure == goal.measure) return def;
    }
  }
  return null;
}

/// One task of an attendance goal in the period shown.
@immutable
class GoalTargetView {
  const GoalTargetView({
    required this.label,
    required this.sessions,
    required this.aimed,
    required this.status,
  });

  final String label;
  final SessionCount sessions;

  /// The task's share of the aim, in sessions.
  final int aimed;
  final GoalStatus status;
}

@immutable
class GoalView {
  const GoalView({
    required this.goal,
    required this.period,
    required this.progress,
    required this.history,
    required this.streak,
    this.targets = const [],
  });

  final Goal goal;

  /// The period shown. Attendance goals can switch it; others keep their
  /// own.
  final GoalPeriod period;
  final GoalProgress progress;
  final List<PeriodResult> history;
  final int streak;

  /// Attendance goals: each task in the period, in the order picked. Tasks
  /// deleted since are left out.
  final List<GoalTargetView> targets;
}

/// Progress, history and streak for one goal in its own period, recomputed
/// as its module's data changes.
final goalViewProvider = Provider.family<GoalView?, String>(
  (ref, id) => ref.watch(goalPeriodViewProvider((id, null))),
);

/// [goalViewProvider] by another period, which attendance goals can show.
/// A null period means the goal's own.
final goalPeriodViewProvider =
    Provider.family<GoalView?, (String, GoalPeriod?)>((ref, key) {
      final (id, period) = key;
      final goal = ref
          .watch(activeGoalsProvider)
          .where((g) => g.id == id)
          .firstOrNull;
      if (goal == null) return null;
      final def = metricFor(ref.watch(registeredModulesProvider), goal);
      if (def == null) return null;
      final now = ref.watch(nowProvider);
      final weekStart = ref.watch(
        profileSettingsProvider.select((s) => s.weekStart),
      );
      if (goal.isAttendance) {
        return _attendanceView(
          ref,
          goal,
          def,
          now: now,
          weekStart: weekStart,
          period: period ?? goal.period,
        );
      }
      num measure(LocalDate from, LocalDate to) => def.evaluate(
        ref,
        MetricQuery(
          measure: goal.measure,
          aggregation: goal.aggregation,
          filter: goal.filter,
          from: from,
          to: to,
        ),
      );
      final progress = evaluateGoal(
        goal,
        measure: measure,
        now: now,
        weekStart: weekStart,
      );
      final history = pastPeriods(
        goal,
        measure: measure,
        now: now,
        weekStart: weekStart,
      );
      return GoalView(
        goal: goal,
        period: goal.period,
        progress: progress,
        history: history,
        streak: goalStreak(history, progress, goal),
      );
    });

/// An attendance goal sums up its tasks' sessions, and keeps each task's
/// own count for the summary under the total.
GoalView? _attendanceView(
  Ref ref,
  Goal goal,
  MetricDefinition def, {
  required DateTime now,
  required int weekStart,
  required GoalPeriod period,
}) {
  final sessionsOf = def.sessions;
  if (sessionsOf == null) return null;
  final targets = [
    for (final filter in goal.targets)
      if (def.describe?.call(ref, filter) case final label?) (filter, label),
  ];
  SessionCount measure(
    Map<String, Object?> filter,
    LocalDate from,
    LocalDate to,
  ) => sessionsOf(
    ref,
    MetricQuery(
      measure: goal.measure,
      aggregation: goal.aggregation,
      filter: filter,
      from: from,
      to: to,
    ),
  );
  SessionCount total(LocalDate from, LocalDate to) => targets.fold(
    SessionCount.none,
    (sum, target) => sum + measure(target.$1, from, to),
  );
  final progress = evaluateAttendance(
    goal,
    sessions: total,
    now: now,
    weekStart: weekStart,
    period: period,
  );
  final history = pastAttendance(
    goal,
    sessions: total,
    now: now,
    weekStart: weekStart,
    period: period,
  );
  final window = progress.window;
  final rows = <GoalTargetView>[];
  for (final (filter, label) in targets) {
    final sessions = measure(filter, window.from, window.to);
    rows.add(
      GoalTargetView(
        label: label,
        sessions: sessions,
        aimed: sessionsForAim(goal.aim, sessions.whole),
        status: attendanceStatus(sessions, goal.aim),
      ),
    );
  }
  return GoalView(
    goal: goal,
    period: period,
    progress: progress,
    history: history,
    streak: goalStreak(history, progress, goal),
    targets: rows,
  );
}
