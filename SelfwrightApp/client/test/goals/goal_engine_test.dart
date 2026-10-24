import 'package:flutter_test/flutter_test.dart';
import 'package:selfwright/core/format/formats.dart';
import 'package:selfwright/core/modules/app_module.dart';
import 'package:selfwright/core/time/local_date.dart';
import 'package:selfwright/features/goals/domain/goal.dart';

LocalDate d(int y, int m, int day) => LocalDate(y, m, day);

Goal goal({
  GoalComparator comparator = GoalComparator.atLeast,
  double target = 12,
  GoalPeriod period = GoalPeriod.monthly,
  Aggregation aggregation = Aggregation.count,
  TargetMode mode = TargetMode.reach,
  double? baseline,
  LocalDate? start,
  LocalDate? end,
}) => Goal(
  id: 'g',
  title: 'Run',
  module: 'planner',
  measure: 'completions',
  aggregation: aggregation,
  comparator: comparator,
  target: target,
  targetMode: mode,
  baseline: baseline,
  period: period,
  start: start ?? d(2026, 1, 1),
  end: end,
  createdAt: DateTime.utc(2026),
);

void main() {
  // Saturday 10 October 2026: 9 of 31 days in October have passed.
  final now = DateTime(2026, 10, 10, 12);

  test('"at least" keeps up with the share of the period already past', () {
    final g = goal(target: 31);
    final onTrack = evaluateGoal(
      g,
      measure: (_, _) => 9,
      now: now,
      weekStart: 1,
    );
    expect(onTrack.status, GoalStatus.onTrack);
    expect(onTrack.window, PeriodWindow(d(2026, 10, 1), d(2026, 10, 31)));
    final behind = evaluateGoal(
      g,
      measure: (_, _) => 8,
      now: now,
      weekStart: 1,
    );
    expect(behind.status, GoalStatus.behind);
    final met = evaluateGoal(g, measure: (_, _) => 31, now: now, weekStart: 1);
    expect(met.status, GoalStatus.met);
    expect(met.remaining, 0);
  });

  test('"at most" stays within its share of the limit, counting today', () {
    final g = goal(comparator: GoalComparator.atMost, target: 310);
    expect(
      evaluateGoal(g, measure: (_, _) => 100, now: now, weekStart: 1).status,
      GoalStatus.onTrack,
    );
    expect(
      evaluateGoal(g, measure: (_, _) => 101, now: now, weekStart: 1).status,
      GoalStatus.behind,
    );
    expect(
      evaluateGoal(g, measure: (_, _) => 311, now: now, weekStart: 1).status,
      GoalStatus.over,
    );
  });

  test('daily goals show what is left instead of pace', () {
    final kcal = goal(
      comparator: GoalComparator.atMost,
      target: 2200,
      period: GoalPeriod.daily,
      aggregation: Aggregation.sum,
    );
    final p = evaluateGoal(
      kcal,
      measure: (_, _) => 1550,
      now: now,
      weekStart: 1,
    );
    expect(p.status, GoalStatus.within);
    expect(p.remaining, 650);
    final protein = goal(target: 120, period: GoalPeriod.daily);
    expect(
      evaluateGoal(
        protein,
        measure: (_, _) => 40,
        now: now,
        weekStart: 1,
      ).status,
      GoalStatus.inProgress,
    );
  });

  test('latest-value goals count from the baseline', () {
    final reach = goal(
      target: 1000,
      aggregation: Aggregation.latest,
      baseline: 400,
      period: GoalPeriod.untilDate,
      start: d(2026, 10, 1),
      end: d(2026, 10, 31),
    );
    final p = evaluateGoal(
      reach,
      measure: (_, _) => 700,
      now: now,
      weekStart: 1,
    );
    expect(p.progress, closeTo(0.5, 1e-9));
    final gain = goal(
      target: 1000,
      aggregation: Aggregation.latest,
      mode: TargetMode.gain,
      baseline: 400,
      period: GoalPeriod.untilDate,
      start: d(2026, 10, 1),
      end: d(2026, 10, 31),
    );
    final g = evaluateGoal(
      gain,
      measure: (_, _) => 700,
      now: now,
      weekStart: 1,
    );
    expect(g.progress, closeTo(0.3, 1e-9));
    expect(g.remaining, 700);
  });

  test('until-date goals end as met or missed', () {
    final g = goal(
      target: 5,
      period: GoalPeriod.untilDate,
      start: d(2026, 9, 1),
      end: d(2026, 9, 30),
    );
    expect(
      evaluateGoal(g, measure: (_, _) => 3, now: now, weekStart: 1).status,
      GoalStatus.missed,
    );
    expect(
      evaluateGoal(g, measure: (_, _) => 5, now: now, weekStart: 1).status,
      GoalStatus.met,
    );
  });

  test('a goal started mid-period is paced from its start', () {
    // Started on Saturday 10 October, the last-but-one day of the week.
    final g = goal(
      target: 3,
      period: GoalPeriod.weekly,
      start: d(2026, 10, 10),
    );
    expect(
      evaluateGoal(g, measure: (_, _) => 0, now: now, weekStart: 1).status,
      GoalStatus.onTrack,
    );
    final next = DateTime(2026, 10, 11, 12);
    expect(
      evaluateGoal(g, measure: (_, _) => 0, now: next, weekStart: 1).status,
      GoalStatus.behind,
    );
  });

  test('not started before its start day', () {
    final g = goal(start: d(2026, 11, 1));
    expect(
      evaluateGoal(g, measure: (_, _) => 0, now: now, weekStart: 1).status,
      GoalStatus.notStarted,
    );
  });

  test('weekly windows follow the week start setting', () {
    final g = goal(period: GoalPeriod.weekly);
    expect(windowFor(g, d(2026, 10, 10), DateTime.monday).from, d(2026, 10, 5));
    expect(windowFor(g, d(2026, 10, 10), DateTime.sunday).from, d(2026, 10, 4));
  });

  test('past periods and the streak of periods met', () {
    final g = goal(target: 3, period: GoalPeriod.weekly, start: d(2026, 9, 1));
    // Weeks from 7 Sept: 3, 4, 1, 3, then the current week.
    final values = {
      d(2026, 9, 7): 3,
      d(2026, 9, 14): 4,
      d(2026, 9, 21): 1,
      d(2026, 9, 28): 3,
      d(2026, 10, 5): 3,
    };
    num measure(LocalDate from, LocalDate _) => values[from] ?? 0;
    final past = pastPeriods(g, measure: measure, now: now, weekStart: 1);
    expect(past.last.window.from, d(2026, 9, 28));
    expect(past.map((p) => p.met), [false, true, true, false, true]);
    final current = evaluateGoal(g, measure: measure, now: now, weekStart: 1);
    expect(goalStreak(past, current, g), 2);
  });

  test('yearly windows run from January to December', () {
    final g = goal(period: GoalPeriod.yearly);
    expect(
      windowFor(g, d(2026, 10, 10), 1),
      PeriodWindow(d(2026, 1, 1), d(2026, 12, 31)),
    );
  });

  group('attendance', () {
    Goal attendance({
      double aim = 80,
      GoalPeriod period = GoalPeriod.monthly,
      LocalDate? start,
      Map<String, Object?> filter = const {},
    }) => Goal(
      id: 'a',
      title: 'Hitting the gym',
      module: 'planner',
      measure: 'completions',
      filter: filter,
      aggregation: Aggregation.attendance,
      comparator: GoalComparator.atLeast,
      target: aim,
      period: period,
      start: start ?? d(2026, 1, 1),
      createdAt: DateTime.utc(2026),
    );

    test('is met once secure, otherwise judged on the sessions due', () {
      // Four sessions a week in October: 16 in all, aiming for 80%.
      expect(
        attendanceStatus(const SessionCount(attended: 13, upcoming: 3), 0.8),
        GoalStatus.met,
      );
      expect(
        attendanceStatus(
          const SessionCount(attended: 11, missed: 1, upcoming: 4),
          0.8,
        ),
        GoalStatus.onTrack,
      );
      expect(
        attendanceStatus(
          const SessionCount(attended: 2, missed: 2, upcoming: 12),
          0.8,
        ),
        GoalStatus.behind,
      );
      expect(
        attendanceStatus(const SessionCount(upcoming: 16), 0.8),
        GoalStatus.onTrack,
      );
      expect(attendanceStatus(SessionCount.none, 0.8), GoalStatus.onTrack);
    });

    test('counts the period containing now, by week, month or year', () {
      final g = attendance();
      SessionCount sessions(LocalDate _, LocalDate _) =>
          const SessionCount(attended: 11, missed: 1, upcoming: 4);
      final month = evaluateAttendance(
        g,
        sessions: sessions,
        now: now,
        weekStart: 1,
      );
      expect(month.window, PeriodWindow(d(2026, 10, 1), d(2026, 10, 31)));
      expect(month.value, 11);
      expect(month.target, 16);
      // 11 of the 12 sessions due so far.
      expect(month.progress, closeTo(11 / 12, 1e-9));
      expect(month.status, GoalStatus.onTrack);
      expect(
        evaluateAttendance(
          g,
          sessions: sessions,
          now: now,
          weekStart: 1,
          period: GoalPeriod.weekly,
        ).window,
        PeriodWindow(d(2026, 10, 5), d(2026, 10, 11)),
      );
      expect(
        evaluateAttendance(
          g,
          sessions: sessions,
          now: now,
          weekStart: 1,
          period: GoalPeriod.yearly,
        ).window,
        PeriodWindow(d(2026, 1, 1), d(2026, 12, 31)),
      );
    });

    test('at the end of the month, 11 of 16 is 68.75%', () {
      final p = evaluateAttendance(
        attendance(),
        sessions: (_, _) => const SessionCount(attended: 11, missed: 5),
        now: DateTime(2026, 10, 31, 23),
        weekStart: 1,
      );
      expect(p.sessions!.rate, 0.6875);
      expect(p.status, GoalStatus.behind);
      expect(const Formats().percent(0.6875, decimals: 2), '68.75%');
      expect(const Formats().percent(0.6875), '69%');
    });

    test('has not started before its first task', () {
      final g = attendance(start: d(2026, 11, 2));
      expect(
        evaluateAttendance(
          g,
          sessions: (_, _) => SessionCount.none,
          now: now,
          weekStart: 1,
        ).status,
        GoalStatus.notStarted,
      );
    });

    test('past periods meet the aim or not, and make a streak', () {
      final g = attendance(period: GoalPeriod.weekly, start: d(2026, 9, 1));
      final weeks = {
        d(2026, 9, 7): const SessionCount(attended: 4),
        d(2026, 9, 14): const SessionCount(attended: 2, missed: 2),
        d(2026, 9, 21): const SessionCount(attended: 4),
        // One skipped: three of three due.
        d(2026, 9, 28): const SessionCount(attended: 3),
        d(2026, 10, 5): const SessionCount(attended: 4),
      };
      SessionCount sessions(LocalDate from, LocalDate _) =>
          weeks[from] ?? SessionCount.none;
      final past = pastAttendance(
        g,
        sessions: sessions,
        now: now,
        weekStart: 1,
      );
      // The week of 31 August had nothing due, so nothing was missed.
      expect(past.first.window.from, d(2026, 8, 31));
      expect(past.map((p) => p.met), [true, true, false, true, true]);
      final current = evaluateAttendance(
        g,
        sessions: sessions,
        now: now,
        weekStart: 1,
      );
      expect(current.status, GoalStatus.met);
      expect(goalStreak(past, current, g), 3);
    });

    test('follows one target or several', () {
      final both = attendance(
        aim: 75,
        filter: {
          'targets': [
            {'seriesId': 'gym'},
            {'seriesId': 'swim'},
          ],
        },
      );
      expect(both.targets, [
        {'seriesId': 'gym'},
        {'seriesId': 'swim'},
      ]);
      expect(both.aim, 0.75);
      expect(goal().targets, [<String, Object?>{}]);
    });
  });
}
