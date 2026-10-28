import 'package:flutter_test/flutter_test.dart';
import 'package:selfwright/core/recurrence/repeat_rule.dart';
import 'package:selfwright/modules/planner/domain/agenda.dart';
import 'package:selfwright/modules/planner/domain/digest.dart';
import 'package:selfwright/modules/planner/domain/event.dart';
import 'package:selfwright/modules/planner/domain/occurrence.dart';
import 'package:selfwright/modules/planner/domain/snapshot.dart';
import 'package:selfwright/modules/planner/domain/streaks.dart';
import 'package:selfwright/modules/planner/domain/timeline.dart';

import 'fixtures.dart';

void main() {
  final mon = d(2026, 10, 12);

  group('decision rules', () {
    test('follow the spec table', () {
      final anytime = ev('Book a haircut');
      expect(anytime, isA<Plan>());
      expect(anytime.checkable, isTrue);

      final dated = ev('Buy groceries', date: mon);
      expect(dated, isA<Plan>());
      expect(dated.checkable, isTrue);

      final datedRepeating = ev(
        'Pay rent',
        date: mon,
        repeat: RepeatRule.monthly(mon),
      );
      expect(datedRepeating, isA<Plan>());
      expect(datedRepeating.checkable, isTrue);

      final attend = ev(
        'Dentist',
        date: mon,
        at: hm(10),
        intent: EventIntent.attend,
      );
      expect(attend, isA<Plan>());
      expect(attend.checkable, isFalse);

      final getDone = ev('Submit report', date: mon, at: hm(11));
      expect(getDone, isA<Plan>());
      expect(getDone.checkable, isTrue);

      final routine = ev(
        'Lunch',
        date: mon,
        at: hm(13),
        repeat: RepeatRule.daily(),
        intent: EventIntent.attend,
      );
      expect(routine, isA<Routine>());
      expect(routine.checkable, isFalse);

      final gym = ev(
        'Gym',
        date: mon,
        at: hm(8),
        repeat: RepeatRule.weekdays(),
      );
      expect(gym, isA<Routine>());
      expect(gym.checkable, isTrue);
    });

    test('kind changes stay within the rule', () {
      final gym = ev('Gym', date: mon, at: hm(8), repeat: RepeatRule.daily());
      final asPlan = gym.update((f) => f.copyWith(userKind: EventKind.plan));
      expect(asPlan, isA<Plan>());
      expect(kindReason(asPlan.fields), KindReason.chosenByYou);

      final untimed = gym.update((f) => f.copyWith(startMinute: null));
      expect(untimed, isA<Plan>());
      expect(kindReason(untimed.fields), KindReason.noTime);

      // Asking for a Routine without a repeat cannot produce one.
      final once = ev(
        'Once',
        date: mon,
        at: hm(8),
        userKind: EventKind.routine,
      );
      expect(once, isA<Plan>());
    });

    test('a hand-set checkable survives recomputing', () {
      final dentist = ev(
        'Dentist',
        date: mon,
        at: hm(10),
        intent: EventIntent.attend,
      );
      final checked = dentist.update((f) => f.copyWith(userCheckable: true));
      final moved = checked.update((f) => f.copyWith(startMinute: hm(15)));
      expect(moved.checkable, isTrue);
      expect(checkableReason(moved.fields), CheckableReason.chosenByYou);
    });

    test('repeat-after-done is always a checkable plan', () {
      final water = ev(
        'Water plants',
        date: mon,
        at: hm(18),
        afterDoneDays: 3,
        userCheckable: false,
      );
      expect(water, isA<Plan>());
      expect(water.checkable, isTrue);
    });

    test('validation', () {
      final f = ev('  ', date: null, at: hm(9), duration: 0).fields;
      expect(
        validateEvent(f),
        containsAll([
          ValidationIssue.titleRequired,
          ValidationIssue.timeNeedsDate,
          ValidationIssue.durationOutOfRange,
        ]),
      );
      final overnight = ev('Sleep', date: mon, at: hm(23), duration: 8 * 60);
      expect(validateEvent(overnight.fields), isEmpty);
    });
  });

  group('expansion', () {
    test('exceptions cancel, move and edit single occurrences', () {
      final gym = ev('Gym', date: mon, at: hm(8), repeat: RepeatRule.daily());
      final snapshot = PlannerSnapshot(
        events: [gym],
        exceptions: [
          EventException(
            id: 'x1',
            eventId: gym.id,
            occurrenceDate: d(2026, 10, 13),
            action: ExceptionAction.cancelled,
          ),
          EventException(
            id: 'x2',
            eventId: gym.id,
            occurrenceDate: d(2026, 10, 14),
            action: ExceptionAction.moved,
            override: OccurrenceOverride(
              date: d(2026, 11, 2),
              startMinute: hm(9),
            ),
          ),
          EventException(
            id: 'x3',
            eventId: gym.id,
            occurrenceDate: d(2026, 10, 15),
            action: ExceptionAction.edited,
            override: const OccurrenceOverride(title: 'Leg day'),
          ),
        ],
      );
      final week = snapshot.between(mon, mon.addDays(3));
      expect(week.map((o) => o.date), [mon, d(2026, 10, 15)]);
      expect(week.last.title, 'Leg day');
      final moved = snapshot
          .on(d(2026, 11, 2))
          .where((o) => o.startMinute == hm(9));
      expect(moved.single.instanceDate, d(2026, 10, 14));
      expect(snapshot.find(gym.id, d(2026, 10, 13)), isNull);
    });

    test('repeat-after-done counts from the last check-off', () {
      final water = ev('Water plants', date: mon, afterDoneDays: 3);
      var snapshot = PlannerSnapshot(events: [water]);
      expect(snapshot.nextDue(water), mon);
      snapshot = PlannerSnapshot(
        events: [water],
        completions: [done(water, mon, at: d(2026, 10, 14).atMinute(hm(9)))],
      );
      expect(snapshot.nextDue(water), d(2026, 10, 17));
      expect(snapshot.on(mon).single.isDone, isTrue);
      expect(snapshot.on(d(2026, 10, 17)).single.isResolved, isFalse);
    });

    test('fixed-zone times are converted to this phone', () {
      final call = ev(
        'Call New York',
        date: mon,
        at: hm(23, 30),
      ).update((f) => f.copyWith(timeMode: TimeMode.fixed, timeZone: 'X'));
      final snapshot = PlannerSnapshot(
        events: [call],
        convertZone: (date, minute, zone) =>
            (date: date.addDays(1), minute: minute - 23 * 60),
      );
      final o = snapshot.between(mon, mon.addDays(2)).single;
      expect(o.date, mon.addDays(1));
      expect(o.startMinute, 30);
    });
  });

  group('overdue', () {
    final now = d(2026, 10, 18).atMinute(hm(14));

    test('one-time items once their day or time has passed', () {
      final yesterday = ev('Call the bank', date: d(2026, 10, 17));
      final earlier = ev('Submit report', date: d(2026, 10, 18), at: hm(11));
      final later = ev('Evening task', date: d(2026, 10, 18), at: hm(20));
      final attend = ev(
        'Dentist',
        date: d(2026, 10, 18),
        at: hm(10),
        intent: EventIntent.attend,
      );
      final finished = ev('Done already', date: d(2026, 10, 10));
      final snapshot = PlannerSnapshot(
        events: [yesterday, earlier, later, attend, finished],
        completions: [done(finished, null)],
      );
      expect(overdueAt(snapshot, now).map((e) => e.occurrence.title), [
        'Call the bank',
        'Submit report',
      ]);
    });

    test('a repeating plan carries only its latest miss, with a count', () {
      final vitamins = ev(
        'Take vitamins',
        date: d(2026, 10, 10),
        repeat: RepeatRule.daily(),
      );
      final snapshot = PlannerSnapshot(
        events: [vitamins],
        completions: [done(vitamins, d(2026, 10, 14))],
      );
      final entry = overdueAt(snapshot, now).single;
      expect(entry.occurrence.instanceDate, d(2026, 10, 17));
      expect(entry.missedCount, 3);
    });

    test('a missed rent payment stays overdue until done', () {
      final rent = ev(
        'Pay rent',
        date: d(2026, 10, 1),
        repeat: RepeatRule.monthly(d(2026, 10, 1)),
      );
      final snapshot = PlannerSnapshot(events: [rent]);
      expect(
        overdueAt(snapshot, now).single.occurrence.instanceDate,
        d(2026, 10, 1),
      );
      final paid = PlannerSnapshot(
        events: [rent],
        completions: [done(rent, d(2026, 10, 1))],
      );
      expect(overdueAt(paid, now), isEmpty);
    });

    test('routines never pile up', () {
      final gym = ev(
        'Gym',
        date: d(2026, 10, 1),
        at: hm(8),
        repeat: RepeatRule.daily(),
      );
      expect(overdueAt(PlannerSnapshot(events: [gym]), now), isEmpty);
    });

    test('repeat-after-done items past due', () {
      final water = ev('Water plants', date: d(2026, 10, 15), afterDoneDays: 3);
      final entry = overdueAt(PlannerSnapshot(events: [water]), now).single;
      expect(entry.occurrence.date, d(2026, 10, 15));
    });
  });

  group('day agenda', () {
    final today = d(2026, 10, 18);
    final now = today.atMinute(hm(14));

    test('sections for today', () {
      final overdue = ev('Call the bank', date: d(2026, 10, 16));
      final groceries = ev('Buy groceries', date: today);
      final urgent = ev('Renew ID', date: today, importance: Importance.high);
      final haircut = ev('Book a haircut');
      final doneEarlier = ev('Old task', date: d(2026, 10, 15));
      final timed = ev('Submit report', date: today, at: hm(16));
      final snapshot = PlannerSnapshot(
        events: [overdue, groceries, urgent, haircut, doneEarlier, timed],
        completions: [done(doneEarlier, null, at: today.atMinute(hm(9)))],
      );
      final agenda = dayAgenda(snapshot, today, now);
      expect(agenda.tense, DayTense.today);
      expect(agenda.overdue.map((e) => e.occurrence.title), ['Call the bank']);
      expect(agenda.due.map((o) => o.title), ['Renew ID', 'Buy groceries']);
      expect(agenda.anytime.map((o) => o.title), ['Book a haircut']);
      expect(agenda.done.map((o) => o.title), ['Old task']);
    });

    test('past days show missed and done; future days only their items', () {
      final past = ev('Past task', date: d(2026, 10, 16));
      final pastDone = ev('Past done', date: d(2026, 10, 16));
      final future = ev('Future task', date: d(2026, 10, 20));
      final snapshot = PlannerSnapshot(
        events: [past, pastDone, future, ev('Anytime')],
        completions: [
          done(pastDone, null, at: d(2026, 10, 16).atMinute(hm(8))),
        ],
      );
      final before = dayAgenda(snapshot, d(2026, 10, 16), now);
      expect(before.tense, DayTense.past);
      expect(before.due.single.title, 'Past task');
      expect(before.done.single.title, 'Past done');
      expect(before.anytime, isEmpty);
      final after = dayAgenda(snapshot, d(2026, 10, 20), now);
      expect(after.due.single.title, 'Future task');
      expect(after.overdue, isEmpty);
    });

    test('manual order breaks ties after importance', () {
      final a = ev('A', date: today, sortOrder: 'b');
      final b = ev('B', date: today, sortOrder: 'a');
      final c = ev('C', date: today);
      final agenda = dayAgenda(PlannerSnapshot(events: [a, b, c]), today, now);
      expect(agenda.due.map((o) => o.title), ['B', 'A', 'C']);
    });

    test('markers and the all-done check', () {
      final gym = ev('Gym', date: mon, at: hm(8), repeat: RepeatRule.daily());
      final task = ev('Task', date: d(2026, 10, 13));
      final snapshot = PlannerSnapshot(
        events: [gym, task],
        completions: [done(gym, mon), done(gym, d(2026, 10, 13))],
      );
      final markers = markersBetween(snapshot, mon, d(2026, 10, 13));
      expect(markers[mon]!.allDone, isTrue);
      expect(markers[d(2026, 10, 13)]!.allDone, isFalse);
      expect(markers[d(2026, 10, 13)]!.hasPlan, isTrue);
      expect(markers[mon]!.hasRoutine, isTrue);
    });

    test('month to-do list', () {
      final a = ev('Later this month', date: d(2026, 10, 28));
      final b = ev('Earlier', date: d(2026, 10, 2));
      final c = ev('Next month', date: d(2026, 11, 2));
      final snapshot = PlannerSnapshot(events: [a, b, c]);
      final list = monthTodos(snapshot, today, now);
      expect(list.overdue.single.occurrence.title, 'Earlier');
      expect(list.groups.single.day, d(2026, 10, 28));
    });
  });

  group('timeline', () {
    test('overnight events show on both days', () {
      final sleep = ev(
        'Sleep',
        date: mon,
        at: hm(23),
        duration: 8 * 60,
        repeat: RepeatRule.daily(),
        intent: EventIntent.attend,
      );
      final snapshot = PlannerSnapshot(events: [sleep]);
      final day = timelineFor(snapshot, d(2026, 10, 13));
      expect(day.length, 2);
      expect(day.first.fromPreviousDay, isTrue);
      expect(day.first.endMinute, hm(7));
      expect(day.first.occurrence.date, mon);
      expect(day.last.intoNextDay, isTrue);
      expect(timelineFor(snapshot, mon).single.startMinute, hm(23));
      expect(timelineFor(snapshot, mon, includeRoutines: false), isEmpty);
    });

    test('overlaps sit side by side', () {
      final a = ev('A', date: mon, at: hm(10), duration: 60);
      final b = ev('B', date: mon, at: hm(10, 30), duration: 60);
      final c = ev('C', date: mon, at: hm(12), duration: 30);
      final placed = layoutLanes(
        timelineFor(PlannerSnapshot(events: [a, b, c]), mon),
      );
      final byTitle = {for (final p in placed) p.entry.occurrence.title: p};
      expect(byTitle['A']!.lanes, 2);
      expect(byTitle['B']!.lane, 1);
      expect(byTitle['C']!.lanes, 1);
    });
  });

  group('streaks', () {
    final gym = ev(
      'Gym',
      id: 'gym',
      date: mon,
      at: hm(8),
      repeat: RepeatRule.weekly(mon, days: {1, 3, 5}),
    );

    test('rest days never break it and skips pause it', () {
      final snapshot = PlannerSnapshot(
        events: [gym],
        completions: [
          done(gym, d(2026, 10, 12)),
          done(gym, d(2026, 10, 14), status: CompletionStatus.skipped),
          done(gym, d(2026, 10, 16)),
          done(gym, d(2026, 10, 19)),
        ],
      );
      final streak = seriesStreak(
        snapshot,
        'gym',
        d(2026, 10, 21).atMinute(7),
      )!;
      // Wednesday the 21st is today and still open.
      expect(streak.current, 3);
      expect(streak.best, 3);
    });

    test('a miss ends it and the best is kept', () {
      final snapshot = PlannerSnapshot(
        events: [gym],
        completions: [done(gym, d(2026, 10, 12)), done(gym, d(2026, 10, 14))],
      );
      final streak = seriesStreak(
        snapshot,
        'gym',
        d(2026, 10, 19).atMinute(7),
      )!;
      expect(streak.current, 0);
      expect(streak.best, 2);
    });

    test('split series keep one history', () {
      final second = ev(
        'Gym (new time)',
        id: 'gym2',
        seriesId: 'gym',
        date: d(2026, 10, 19),
        at: hm(18),
        repeat: RepeatRule.weekly(d(2026, 10, 19), days: {1, 3, 5}),
      );
      final first = gym.update(
        (f) => f.copyWith(repeat: f.repeat!.endingBefore(d(2026, 10, 19))),
      );
      final snapshot = PlannerSnapshot(
        events: [first, second],
        completions: [
          done(first, d(2026, 10, 14)),
          done(first, d(2026, 10, 16)),
          done(second, d(2026, 10, 19)),
        ],
      );
      final streak = seriesStreak(
        snapshot,
        'gym',
        d(2026, 10, 20).atMinute(7),
      )!;
      expect(streak.current, 3);
    });
  });

  test('the digest projects a future morning', () {
    final report = ev('Submit report', date: d(2026, 10, 20), at: hm(11));
    final lunch = ev(
      'Lunch',
      date: mon,
      at: hm(13),
      repeat: RepeatRule.daily(),
      intent: EventIntent.attend,
    );
    final todo = ev('Call the bank', date: d(2026, 10, 19));
    final snapshot = PlannerSnapshot(
      events: [report, lunch, todo, ev('Haircut')],
    );
    final digest = digestFor(snapshot, d(2026, 10, 20));
    expect(digest.timed.map((o) => o.title), ['Submit report']);
    expect(digest.overdue.single.occurrence.title, 'Call the bank');
    expect(digest.anytime.map((o) => o.title), ['Haircut']);
    expect(digestFor(PlannerSnapshot.empty, mon).isEmpty, isTrue);
  });
}
