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

    test('is met at the aim, and behind once it misses too many', () {
      // 16 sessions, aiming for 80%: 13 of them, with room to miss 3.
      expect(
        attendanceStatus(const SessionCount(attended: 13, upcoming: 3), 0.8),
        GoalStatus.met,
      );
      expect(
        attendanceStatus(
          const SessionCount(attended: 2, missed: 3, upcoming: 11),
          0.8,
        ),
        GoalStatus.onTrack,
      );
      expect(
        attendanceStatus(
          const SessionCount(attended: 2, missed: 4, upcoming: 10),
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
      // 80% of the 16 sessions.
      expect(month.target, 13);
      expect(month.progress, closeTo(11 / 13, 1e-9));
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

    test('runs toward the aim, out of the whole period', () {
      // Gym every day from Friday 30 October, aiming for 4 of 7 a week, with
      // today's session done. Monday to Thursday came before it started.
      final p = evaluateAttendance(
        attendance(
          aim: 4 / 7 * 100,
          period: GoalPeriod.weekly,
          start: d(2026, 10, 30),
        ),
        sessions: (_, _) =>
            const SessionCount(attended: 1, upcoming: 2, whole: 7),
        now: DateTime(2026, 10, 30, 18),
        weekStart: 1,
      );
      expect(p.sessions!.whole, 7);
      expect(p.value, 1);
      expect(p.target, 4);
      expect(p.progress, 0.25);
      expect(p.remaining, 3);
      expect(p.status, GoalStatus.onTrack);
      expect(const Formats().percent(p.progress), '25%');
    });

    test('going past the aim counts, and no session means no progress', () {
      final over = evaluateAttendance(
        attendance(aim: 4 / 7 * 100, period: GoalPeriod.weekly),
        sessions: (_, _) => const SessionCount(attended: 6, missed: 1),
        now: now,
        weekStart: 1,
      );
      expect(over.progress, 1.5);
      expect(over.status, GoalStatus.met);
      final none = evaluateAttendance(
        attendance(),
        sessions: (_, _) => SessionCount.none,
        now: now,
        weekStart: 1,
      );
      expect(none.target, 0);
      expect(none.progress, 0);
      expect(none.status, GoalStatus.onTrack);
      expect(aimProgress(SessionCount.none, 0.8), isNull);
      expect(aimProgress(const SessionCount(attended: 1, missed: 3), 0.5), 0.5);
    });

    test('sessions from before a task started are not missed', () {
      // Aiming for 4 of 7, with room to miss 3 of those it really has.
      const aim = 4 / 7;
      expect(
        attendanceStatus(
          const SessionCount(missed: 3, upcoming: 1, whole: 7),
          aim,
        ),
        GoalStatus.onTrack,
      );
      expect(
        attendanceStatus(const SessionCount(missed: 4, whole: 7), aim),
        GoalStatus.behind,
      );
    });

    test('a first period cut short by the start is judged in full', () {
      // From Wednesday 30 September: 5 sessions that week, 3 of them made.
      final past = pastAttendance(
        attendance(
          aim: 4 / 7 * 100,
          period: GoalPeriod.weekly,
          start: d(2026, 9, 30),
        ),
        sessions: (_, _) =>
            const SessionCount(attended: 3, missed: 2, whole: 7),
        now: now,
        weekStart: 1,
      );
      expect(past.single.window.from, d(2026, 9, 28));
      expect(past.single.met, isFalse);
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

    test('an aim in sessions rounds up, and reaching it meets the goal', () {
      final aim = attendance(aim: 12 / 13 * 100).aim;
      expect(sessionsForAim(aim, 13), 12);
      expect(sessionsForAim(aim, 14), 13);
      expect(sessionsForAim(aim, 3), 3);
      expect(sessionsForAim(aim, 0), 0);
      // An exact share stays exact.
      expect(sessionsForAim(0.9, 20), 18);
      expect(sessionsForAim(0.8, 20), 16);
      expect(
        attendanceStatus(const SessionCount(attended: 12, upcoming: 1), aim),
        GoalStatus.met,
      );
      expect(
        attendanceStatus(const SessionCount(attended: 11, upcoming: 2), aim),
        GoalStatus.onTrack,
      );
    });

    test('an aim is out of the most sessions a period can hold', () {
      final everyDay = [
        for (var i = 0; i < 3000; i++) d(2026, 10, 30).addDays(i),
      ];
      int most(GoalPeriod period, [List<LocalDate>? days]) =>
          mostSessionsInPeriod(attendance(period: period), days ?? everyDay, 1);
      expect(most(GoalPeriod.weekly), 7);
      expect(most(GoalPeriod.monthly), 31);
      expect(most(GoalPeriod.yearly), 366);
      // Two tasks add up, on the same days.
      expect(most(GoalPeriod.weekly, [...everyDay, ...everyDay]), 14);
      expect(most(GoalPeriod.monthly, const []), 0);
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
