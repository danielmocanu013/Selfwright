import 'package:flutter_test/flutter_test.dart';
import 'package:selfwright/core/recurrence/repeat_rule.dart';
import 'package:selfwright/core/sync/fractional_index.dart';
import 'package:selfwright/core/sync/hlc.dart';
import 'package:selfwright/core/time/local_date.dart';

LocalDate d(int y, int m, int day) => LocalDate(y, m, day);

void main() {
  group('LocalDate', () {
    test('arithmetic ignores daylight saving', () {
      // Europe/Bucharest switches to winter time on 25 October 2026.
      expect(d(2026, 10, 24).addDays(2), d(2026, 10, 26));
      expect(d(2026, 3, 28).addDays(2), d(2026, 3, 30));
      expect(d(2026, 1, 31).addMonths(1), d(2026, 2, 28));
      expect(d(2028, 1, 31).addMonths(1), d(2028, 2, 29));
      expect(d(2026, 12, 31).addDays(1), d(2027, 1, 1));
    });

    test('parsing rejects impossible dates', () {
      expect(LocalDate.parse('2026-10-18'), d(2026, 10, 18));
      expect(() => LocalDate.parse('2026-02-30'), throwsFormatException);
      expect(LocalDate.tryParse('nope'), isNull);
    });

    test('weekday helpers', () {
      final tuesday = d(2026, 10, 13);
      expect(tuesday.weekday, DateTime.tuesday);
      expect(tuesday.weekdayOrdinal, 2);
      expect(d(2026, 10, 30).isLastWeekdayOfMonth, isTrue);
      expect(tuesday.startOfWeek(DateTime.monday), d(2026, 10, 12));
      expect(tuesday.startOfWeek(DateTime.sunday), d(2026, 10, 11));
      expect(d(2026, 10, 12).daysUntil(d(2026, 10, 18)), 6);
    });
  });

  group('Hlc', () {
    test('ticks stay monotonic when the wall clock stalls or runs back', () {
      var clock = Hlc.zero('a');
      clock = clock.tick(1000);
      final first = clock;
      clock = clock.tick(1000);
      expect(clock > first, isTrue);
      final second = clock;
      clock = clock.tick(500);
      expect(clock > second, isTrue);
      expect(clock.millis, 1000);
    });

    test('encoded stamps sort like the clocks they encode', () {
      final stamps = [
        const Hlc(5, 0, 'b'),
        const Hlc(5, 1, 'a'),
        const Hlc(40, 0, 'a'),
        const Hlc(4, 36, 'z'),
      ];
      final byClock = [...stamps]..sort();
      final byText = [...stamps]
        ..sort((x, y) => x.encode().compareTo(y.encode()));
      expect(byText, byClock);
      expect(Hlc.parse(stamps[1].encode()), stamps[1]);
    });

    test('receiving a remote stamp moves the local clock past it', () {
      final local = const Hlc(100, 3, 'a');
      final remote = const Hlc(200, 7, 'b');
      final next = local.receive(remote, 150);
      expect(next > remote, isTrue);
      expect(next.node, 'a');
      expect(
        () => local.receive(const Hlc(10000000, 0, 'b'), 0),
        throwsStateError,
      );
    });
  });

  group('fractional index', () {
    test('keys fall strictly between their neighbours', () {
      final first = keyBetween(null, null);
      final second = keyBetween(first, null);
      final middle = keyBetween(first, second);
      final before = keyBetween(null, first);
      expect(before.compareTo(first) < 0, isTrue);
      expect(first.compareTo(middle) < 0, isTrue);
      expect(middle.compareTo(second) < 0, isTrue);
    });

    test('repeated inserts at one spot keep working', () {
      var low = keyBetween(null, null);
      final high = keyBetween(low, null);
      for (var i = 0; i < 200; i++) {
        final next = keyBetween(low, high);
        expect(next.compareTo(low) > 0 && next.compareTo(high) < 0, isTrue);
        expect(isValidKey(next), isTrue);
        low = next;
      }
      final keys = keysAfter(null, 50);
      expect([...keys]..sort(), keys);
    });
  });

  group('RepeatRule', () {
    test('round-trips every pattern through RRULE text', () {
      final anchor = d(2026, 10, 13); // second Tuesday
      final rules = [
        RepeatRule.daily(interval: 2),
        RepeatRule.weekdays(),
        RepeatRule.weekly(anchor, interval: 2, days: {1, 3, 5}),
        RepeatRule.monthly(anchor),
        RepeatRule.monthly(anchor, pattern: MonthlyPattern.nthWeekday),
        RepeatRule.monthly(
          d(2026, 10, 30),
          pattern: MonthlyPattern.lastWeekday,
        ),
        RepeatRule.monthly(d(2026, 10, 31), pattern: MonthlyPattern.lastDay),
        RepeatRule.yearly(anchor),
        RepeatRule.yearly(anchor, pattern: MonthlyPattern.nthWeekday),
        RepeatRule.daily().endingOn(d(2026, 12, 31)),
        RepeatRule.daily().endingAfter(5),
      ];
      for (final rule in rules) {
        final parsed = RepeatRule.tryParse(rule.toRrule());
        expect(parsed, rule, reason: rule.toRrule());
      }
      expect(RepeatRule.tryParse('RRULE:FREQ=HOURLY'), isNull);
      expect(RepeatRule.tryParse('RRULE:FREQ=DAILY;BYSETPOS=1'), isNull);
    });

    test('weekly rules start at the first matching day after the anchor', () {
      // Anchor on a Tuesday, rule on Monday and Wednesday.
      final rule = RepeatRule.weekly(d(2026, 10, 13), days: {1, 3});
      expect(
        rule.datesBetween(d(2026, 10, 13), d(2026, 10, 13), d(2026, 10, 21)),
        [d(2026, 10, 14), d(2026, 10, 19), d(2026, 10, 21)],
      );
    });

    test('every two weeks keeps its rhythm', () {
      final rule = RepeatRule.weekly(d(2026, 10, 12), interval: 2);
      expect(
        rule.datesBetween(d(2026, 10, 12), d(2026, 10, 1), d(2026, 11, 30)),
        [d(2026, 10, 12), d(2026, 10, 26), d(2026, 11, 9), d(2026, 11, 23)],
      );
    });

    test('monthly patterns', () {
      final second = RepeatRule.monthly(
        d(2026, 10, 13),
        pattern: MonthlyPattern.nthWeekday,
      );
      expect(
        second.datesBetween(d(2026, 10, 13), d(2026, 10, 1), d(2027, 1, 31)),
        [d(2026, 10, 13), d(2026, 11, 10), d(2026, 12, 8), d(2027, 1, 12)],
      );
      final lastFriday = RepeatRule.monthly(
        d(2026, 10, 30),
        pattern: MonthlyPattern.lastWeekday,
      );
      expect(
        lastFriday.datesBetween(
          d(2026, 10, 30),
          d(2026, 10, 1),
          d(2026, 12, 31),
        ),
        [d(2026, 10, 30), d(2026, 11, 27), d(2026, 12, 25)],
      );
      final lastDay = RepeatRule.monthly(
        d(2026, 1, 31),
        pattern: MonthlyPattern.lastDay,
      );
      expect(
        lastDay.datesBetween(d(2026, 1, 31), d(2026, 1, 1), d(2026, 4, 30)),
        [d(2026, 1, 31), d(2026, 2, 28), d(2026, 3, 31), d(2026, 4, 30)],
      );
      final day31 = RepeatRule.monthly(d(2026, 1, 31));
      expect(
        day31.datesBetween(d(2026, 1, 31), d(2026, 1, 1), d(2026, 4, 30)),
        [d(2026, 1, 31), d(2026, 3, 31)],
      );
    });

    test('yearly on the Nth weekday', () {
      // Mother's Day in Romania is the first Sunday of May.
      final rule = RepeatRule.yearly(
        d(2026, 5, 3),
        pattern: MonthlyPattern.nthWeekday,
      );
      expect(rule.datesBetween(d(2026, 5, 3), d(2026, 1, 1), d(2028, 12, 31)), [
        d(2026, 5, 3),
        d(2027, 5, 2),
        d(2028, 5, 7),
      ]);
    });

    test('ends on a date or after a count', () {
      final anchor = d(2026, 10, 12);
      final byDate = RepeatRule.daily().endingOn(d(2026, 10, 14));
      expect(byDate.datesBetween(anchor, anchor, d(2026, 10, 30)).length, 3);
      final byCount = RepeatRule.daily().endingAfter(4);
      expect(byCount.datesBetween(anchor, d(2026, 10, 14), d(2026, 10, 30)), [
        d(2026, 10, 14),
        d(2026, 10, 15),
      ]);
      expect(byCount.lastDate(anchor), d(2026, 10, 15));
      expect(byCount.countBefore(anchor, d(2026, 10, 14)), 2);
    });

    test('follows a moved start date only when derived from it', () {
      final wed = d(2026, 10, 14);
      final thu = d(2026, 10, 15);
      expect(RepeatRule.weekly(wed).followAnchor(wed, thu).weekdays, {4});
      final fixed = RepeatRule.weekly(wed, days: {1, 3});
      expect(fixed.followAnchor(wed, thu), fixed);
      final monthly = RepeatRule.monthly(wed).followAnchor(wed, thu);
      expect(monthly.monthDay, 15);
    });
  });
}
