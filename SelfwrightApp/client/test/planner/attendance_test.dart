import 'package:flutter_test/flutter_test.dart';
import 'package:selfwright/core/modules/app_module.dart';
import 'package:selfwright/core/recurrence/repeat_rule.dart';
import 'package:selfwright/core/time/local_date.dart';
import 'package:selfwright/features/goals/domain/goal.dart';
import 'package:selfwright/modules/planner/domain/attendance.dart';
import 'package:selfwright/modules/planner/domain/event.dart';
import 'package:selfwright/modules/planner/domain/occurrence.dart';
import 'package:selfwright/modules/planner/domain/snapshot.dart';

import 'fixtures.dart';

void main() {
  // Friday 16 October 2026.
  final today = d(2026, 10, 16);
  final run = ev(
    'Run',
    id: 'run',
    date: d(2026, 10, 12),
    at: hm(7),
    repeat: RepeatRule.daily(),
  );

  test('done is attended, skipped is not, and only past days miss', () {
    final swim = ev(
      'Swim',
      id: 'swim',
      date: d(2026, 10, 12),
      at: hm(18),
      repeat: RepeatRule.daily(),
    );
    final snapshot = PlannerSnapshot(
      events: [run, swim],
      completions: [
        done(run, d(2026, 10, 12)),
        done(run, d(2026, 10, 13)),
        done(run, d(2026, 10, 14), status: CompletionStatus.skipped),
        done(swim, d(2026, 10, 15)),
      ],
    );
    // All 31 days of October, though Run started on the 12th. The 14th was
    // skipped and the 15th missed; today's is still to come. Swims are another
    // series.
    expect(
      seriesSessions(snapshot, 'run', d(2026, 10, 1), d(2026, 10, 31), today),
      const SessionCount(attended: 2, missed: 2, upcoming: 16, whole: 31),
    );
  });

  test('a session checked off early counts as attended', () {
    final snapshot = PlannerSnapshot(
      events: [run],
      completions: [done(run, d(2026, 10, 17))],
    );
    final week = seriesSessions(
      snapshot,
      'run',
      d(2026, 10, 12),
      d(2026, 10, 18),
      today,
    );
    expect(week, const SessionCount(attended: 1, missed: 4, upcoming: 2));
  });

  test('sessions that are never checked off are left out', () {
    final lunch = ev(
      'Lunch',
      id: 'lunch',
      date: d(2026, 10, 12),
      at: hm(13),
      repeat: RepeatRule.daily(),
      intent: EventIntent.attend,
    );
    final snapshot = PlannerSnapshot(events: [lunch]);
    expect(
      seriesSessions(
        snapshot,
        'lunch',
        d(2026, 10, 1),
        d(2026, 10, 31),
        today,
      ),
      SessionCount.none,
    );
  });

  group('the most sessions a period can hold', () {
    final wednesday = d(2026, 10, 28);

    (int, int, int) most(PlannerSnapshot snapshot, String seriesId) {
      final days = seriesSchedule(snapshot, seriesId);
      int inPeriod(GoalPeriod period) => mostSessionsInPeriod(
        Goal(
          id: 'g',
          title: 'Gym',
          module: 'planner',
          measure: 'completions',
          aggregation: Aggregation.attendance,
          comparator: GoalComparator.atLeast,
          target: 80,
          period: period,
          start: wednesday,
          createdAt: DateTime.utc(2026),
        ),
        days,
        1,
      );
      return (
        inPeriod(GoalPeriod.weekly),
        inPeriod(GoalPeriod.monthly),
        inPeriod(GoalPeriod.yearly),
      );
    }

    PlannerSnapshot gym(RepeatRule repeat, {List<Completion>? completions}) =>
        PlannerSnapshot(
          events: [
            ev(
              'Gym',
              id: 'gym',
              date: wednesday,
              at: hm(12),
              repeat: repeat,
            ),
          ],
          completions: completions ?? const [],
        );

    test('follows the schedule', () {
      expect(most(gym(RepeatRule.daily()), 'gym'), (7, 31, 366));
      expect(
        most(gym(RepeatRule.weekly(wednesday, days: {1, 3, 5})), 'gym'),
        (3, 14, 157),
      );
      expect(most(gym(RepeatRule.daily(interval: 2)), 'gym'), (4, 16, 183));
      expect(most(gym(RepeatRule.monthly(wednesday)), 'gym'), (1, 1, 12));
    });

    test('does not depend on what happened to the sessions', () {
      final skipped = ev(
        'Gym',
        id: 'gym',
        date: wednesday,
        at: hm(12),
        repeat: RepeatRule.daily(),
      );
      expect(
        most(
          gym(
            RepeatRule.daily(),
            completions: [
              done(skipped, wednesday, status: CompletionStatus.skipped),
              done(
                skipped,
                d(2026, 10, 29),
                status: CompletionStatus.skipped,
              ),
            ],
          ),
          'gym',
        ),
        (7, 31, 366),
      );
    });

    test('does not depend on when the rule ends', () {
      expect(most(gym(RepeatRule.daily().endingAfter(3)), 'gym'), (
        7,
        31,
        366,
      ));
    });

    test('follows the newest part of a split series', () {
      final snapshot = PlannerSnapshot(
        events: [
          ev(
            'Gym',
            id: 'gym',
            date: wednesday,
            at: hm(12),
            repeat: RepeatRule.daily().endingOn(d(2026, 11, 1)),
          ),
          ev(
            'Gym',
            seriesId: 'gym',
            date: d(2026, 11, 2),
            at: hm(12),
            repeat: RepeatRule.weekly(wednesday, days: {1, 3, 5}),
          ),
        ],
      );
      expect(most(snapshot, 'gym').$1, 3);
    });

    test('counts sessions not checked off yet', () {
      // Picking a task for a goal turns that on.
      final lunch = ev(
        'Lunch',
        id: 'lunch',
        date: wednesday,
        at: hm(13),
        repeat: RepeatRule.daily(),
        intent: EventIntent.attend,
      );
      expect(most(PlannerSnapshot(events: [lunch]), 'lunch').$1, 7);
    });

    test('has nothing to count without a schedule', () {
      final haircut = ev(
        'Haircut',
        id: 'haircut',
        date: wednesday,
        afterDoneDays: 30,
      );
      final snapshot = PlannerSnapshot(events: [haircut]);
      expect(seriesSchedule(snapshot, 'haircut'), isEmpty);
      expect(seriesSchedule(snapshot, 'gone'), isEmpty);
    });
  });

  group('a whole period holds the sessions from before the first day', () {
    // Friday 30 October 2026, in the week of Monday the 26th.
    final friday = d(2026, 10, 30);
    final monday = d(2026, 10, 26);
    final sunday = d(2026, 11, 1);

    SessionCount count(PlannerEvent e, LocalDate from, LocalDate to) =>
        seriesSessions(PlannerSnapshot(events: [e]), e.id, from, to, friday);

    PlannerEvent gym(RepeatRule repeat, [LocalDate? date]) =>
        ev('Gym', id: 'gym', date: date ?? friday, at: hm(12), repeat: repeat);

    test('every day: 7 a week, and the days the month or year has', () {
      final daily = gym(RepeatRule.daily());
      expect(
        count(daily, monday, sunday),
        const SessionCount(upcoming: 3, whole: 7),
      );
      expect(count(daily, d(2026, 10, 1), d(2026, 10, 31)).whole, 31);
      expect(count(daily, d(2026, 11, 1), d(2026, 11, 30)).whole, 30);
      expect(count(daily, d(2026, 1, 1), d(2026, 12, 31)).whole, 365);
    });

    test('follows the length of the month and year it is shown for', () {
      final daily = gym(RepeatRule.daily());
      expect(count(daily, d(2027, 2, 1), d(2027, 2, 28)).whole, 28);
      expect(count(daily, d(2028, 2, 1), d(2028, 2, 29)).whole, 29);
      expect(count(daily, d(2028, 1, 1), d(2028, 12, 31)).whole, 366);
    });

    test('keeps to the days of its rule', () {
      final wednesday = d(2026, 10, 28);
      // Monday, Wednesday and Friday.
      final days = gym(
        RepeatRule.weekly(wednesday, days: {1, 3, 5}),
        wednesday,
      );
      expect(count(days, monday, sunday).whole, 3);
      // Every other day: the 26th, then 28 and 30 October and 1 November.
      final other = gym(RepeatRule.daily(interval: 2), wednesday);
      expect(count(other, monday, sunday).whole, 4);
      // Every other Wednesday: the week before has none, and the one before
      // that has the 14th.
      final fortnight = gym(
        RepeatRule.weekly(wednesday, interval: 2),
        wednesday,
      );
      expect(count(fortnight, d(2026, 10, 19), d(2026, 10, 25)).whole, 0);
      expect(count(fortnight, d(2026, 10, 12), d(2026, 10, 18)).whole, 1);
      // The 28th of each month.
      final monthly = gym(RepeatRule.monthly(wednesday), wednesday);
      expect(count(monthly, d(2026, 10, 1), d(2026, 10, 31)).whole, 1);
      expect(count(monthly, d(2026, 1, 1), d(2026, 12, 31)).whole, 12);
      // Every other October: 2024 has one, 2025 none.
      final yearly = gym(RepeatRule.yearly(wednesday, interval: 2), wednesday);
      expect(count(yearly, d(2024, 1, 1), d(2024, 12, 31)).whole, 1);
      expect(count(yearly, d(2025, 1, 1), d(2025, 12, 31)).whole, 0);
    });

    test('a rule with an end still counts the days before it starts', () {
      final three = gym(RepeatRule.daily().endingAfter(3));
      expect(count(three, monday, sunday).whole, 7);
      // After the third session, nothing is left to count.
      expect(count(three, d(2026, 11, 2), d(2026, 11, 8)).whole, 0);
    });

    test('a task that has not started yet still has a whole period', () {
      final later = gym(RepeatRule.daily(), d(2026, 11, 2));
      expect(count(later, monday, sunday).whole, 7);
    });

    test('skipped and removed sessions stay in the whole', () {
      final daily = gym(RepeatRule.daily(), monday);
      final snapshot = PlannerSnapshot(
        events: [daily],
        completions: [
          done(daily, monday, status: CompletionStatus.skipped),
          done(daily, d(2026, 10, 28)),
          done(daily, d(2026, 10, 29)),
        ],
        exceptions: [
          EventException(
            id: 'x1',
            eventId: daily.id,
            occurrenceDate: d(2026, 10, 27),
            action: ExceptionAction.cancelled,
          ),
        ],
      );
      // Two made, two gone, and Friday to Sunday still to come.
      expect(
        seriesSessions(snapshot, 'gym', monday, sunday, friday),
        const SessionCount(attended: 2, missed: 2, upcoming: 3, whole: 7),
      );
    });

    test('a moved session leaves each week at 7', () {
      final daily = gym(RepeatRule.daily(), d(2026, 10, 19));
      final snapshot = PlannerSnapshot(
        events: [daily],
        exceptions: [
          EventException(
            id: 'x1',
            eventId: daily.id,
            occurrenceDate: d(2026, 10, 20),
            action: ExceptionAction.moved,
            override: OccurrenceOverride(date: d(2026, 10, 28)),
          ),
        ],
      );
      final before = seriesSessions(
        snapshot,
        'gym',
        d(2026, 10, 19),
        d(2026, 10, 25),
        friday,
      );
      expect(before, const SessionCount(missed: 7, whole: 7));
      final after = seriesSessions(snapshot, 'gym', monday, sunday, friday);
      expect(after.whole, 7);
      expect(after.upcoming, 3);
    });

    test('only the first part of a split series reaches back', () {
      final first = gym(RepeatRule.daily());
      final second = ev(
        'Gym',
        seriesId: 'gym',
        date: d(2026, 10, 31),
        at: hm(12),
        repeat: RepeatRule.daily(),
      );
      final split = PlannerSnapshot(
        events: [
          first.update(
            (f) => f.copyWith(repeat: RepeatRule.daily().endingOn(friday)),
          ),
          second,
        ],
      );
      expect(
        seriesSessions(split, 'gym', monday, sunday, friday),
        const SessionCount(upcoming: 3, whole: 7),
      );
    });

    test('without a schedule or check-ins there is nothing to add', () {
      final haircut = ev(
        'Haircut',
        id: 'haircut',
        date: friday,
        afterDoneDays: 30,
      );
      expect(count(haircut, monday, sunday).whole, 1);
      final lunch = ev(
        'Lunch',
        id: 'lunch',
        date: friday,
        at: hm(13),
        repeat: RepeatRule.daily(),
        intent: EventIntent.attend,
      );
      expect(count(lunch, monday, sunday), SessionCount.none);
    });
  });

  test('a series is named by its newest part and starts with its first', () {
    final longer = ev(
      'Long run',
      seriesId: 'run',
      date: d(2026, 10, 20),
      at: hm(7),
      repeat: RepeatRule.daily(),
    );
    final snapshot = PlannerSnapshot(events: [run, longer]);
    expect(latestInSeries(snapshot, 'run')?.title, 'Long run');
    expect(seriesStart(snapshot, 'run'), d(2026, 10, 12));
    expect(latestInSeries(snapshot, 'gone'), isNull);
    expect(
      seriesSessions(snapshot, 'gone', d(2026, 10, 1), d(2026, 10, 31), today),
      SessionCount.none,
    );
  });
}
