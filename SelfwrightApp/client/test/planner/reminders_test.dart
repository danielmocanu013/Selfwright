import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:selfwright/core/format/formats.dart';
import 'package:selfwright/l10n/app_localizations.dart';
import 'package:selfwright/modules/planner/domain/event.dart';
import 'package:selfwright/modules/planner/domain/snapshot.dart';
import 'package:selfwright/modules/planner/reminders/planner_notices.dart';
import 'package:selfwright/modules/planner/ui/creation/draft.dart';
import 'package:selfwright/modules/planner/ui/labels.dart';

import 'fixtures.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  const f = Formats();

  group('reminder codes', () {
    test('every kind survives encoding', () {
      for (final r in const [
        ReminderOffset.atTime,
        ReminderOffset.before(25),
        ReminderOffset.before(2 * 24 * 60),
        ReminderOffset.morning,
        ReminderOffset.dayAt(daysBefore: 0, at: 7 * 60 + 30),
        ReminderOffset.dayAt(daysBefore: 1, at: 20 * 60),
        ReminderOffset.dayAt(daysBefore: 30, at: 0),
        ReminderOffset.daily(at: 18 * 60),
      ]) {
        expect(ReminderOffset.decode(r.encode()), r, reason: r.encode());
      }
      expect(
        const ReminderOffset.dayAt(daysBefore: 1, at: 20 * 60).encode(),
        'd1@1200',
      );
    });

    test('codes out of range or malformed are rejected', () {
      for (final code in [
        '',
        '-5',
        'abc',
        'd31@600',
        'd1@1440',
        'd1@',
        'd@600',
        'daily@1440',
        'daily@',
        '${ReminderOffset.maxMinutesBefore + 1}',
      ]) {
        expect(ReminderOffset.decode(code), isNull, reason: code);
      }
    });

    test('lead days count how far ahead of the day a reminder can fire', () {
      expect(ReminderOffset.atTime.leadDays, 0);
      expect(const ReminderOffset.before(25).leadDays, 1);
      expect(const ReminderOffset.before(3 * 24 * 60).leadDays, 3);
      expect(ReminderOffset.morning.leadDays, 0);
      expect(const ReminderOffset.dayAt(daysBefore: 2, at: 600).leadDays, 2);
    });
  });

  test('reminder labels read naturally', () {
    String text(ReminderOffset r) => reminderText(l10n, f, r);
    expect(text(ReminderOffset.atTime), 'At the time');
    expect(text(const ReminderOffset.before(25)), '25 min before');
    expect(text(const ReminderOffset.before(180)), '3 h before');
    expect(text(const ReminderOffset.before(90)), '1 h 30 min before');
    expect(text(const ReminderOffset.before(2 * 24 * 60)), '2 days before');
    expect(text(ReminderOffset.morning), 'The morning of');
    expect(
      text(const ReminderOffset.dayAt(daysBefore: 0, at: 7 * 60 + 30)),
      'On the day at 07:30',
    );
    expect(
      text(const ReminderOffset.dayAt(daysBefore: 1, at: 20 * 60)),
      'The day before at 20:00',
    );
    expect(
      text(const ReminderOffset.dayAt(daysBefore: 3, at: 9 * 60)),
      '3 days before at 09:00',
    );
  });

  test('removing the time keeps only reminders that still fit', () {
    const evening = ReminderOffset.dayAt(daysBefore: 1, at: 20 * 60);
    final timed = ev(
      'Dentist',
      date: d(2026, 10, 20),
      at: hm(10),
      duration: 30,
      reminders: const [ReminderOffset.tenMinutes, evening],
    ).fields;
    expect(tidy(timed.copyWith(startMinute: null)).reminders, [evening]);

    final onlyBefore = timed.copyWith(
      reminders: const [ReminderOffset.tenMinutes],
    );
    expect(tidy(onlyBefore.copyWith(startMinute: null)).reminders, [
      ReminderOffset.morning,
    ]);

    // Getting the time back adds the default and keeps the evening one.
    final untimed = tidy(timed.copyWith(startMinute: null));
    final retimed = withTimeAdded(untimed.copyWith(startMinute: hm(10)), '10');
    expect(retimed.reminders, [ReminderOffset.tenMinutes, evening]);
  });

  group('custom reminder notices', () {
    final now = DateTime(2026, 10, 18, 9);
    final builder = PlannerNoticeBuilder(
      l10n: l10n,
      profile: 'guest',
      morningMinute: 8 * 60,
    );

    test('a day-before reminder works for an untimed to-do', () {
      final bins = ev(
        'Put the bins out',
        date: d(2026, 10, 20),
        reminders: const [ReminderOffset.dayAt(daysBefore: 1, at: 20 * 60)],
      );
      final notice = builder
          .reminders(PlannerSnapshot(events: [bins]), now)
          .single;
      expect(notice.at, DateTime(2026, 10, 19, 20));
      expect(notice.body, 'Tomorrow');
    });

    test('a span of days before a timed item names the day and time', () {
      final flight = ev(
        'Flight',
        date: d(2026, 10, 22),
        at: hm(10),
        reminders: const [ReminderOffset.before(2 * 24 * 60)],
      );
      final notice = builder
          .reminders(PlannerSnapshot(events: [flight]), now)
          .single;
      expect(notice.at, DateTime(2026, 10, 20, 10));
      expect(notice.body, 'Thu 22 Oct at 10:00');
    });

    test('a same-day lead in hours and minutes says how long is left', () {
      final sleep = ev(
        'Sleep',
        date: d(2026, 10, 18),
        at: hm(23),
        reminders: const [ReminderOffset.before(100)],
      );
      final notice = builder
          .reminders(PlannerSnapshot(events: [sleep]), now)
          .single;
      expect(notice.at, DateTime(2026, 10, 18, 21, 20));
      expect(notice.body, '23:00, in 1 h 40 min');
    });

    test('long leads reach occurrences past the usual window', () {
      // 38 days out, so beyond the 30-day window, but the reminder itself
      // fires in 28 days.
      final exam = ev(
        'Exam',
        date: d(2026, 11, 25),
        at: hm(9),
        reminders: const [ReminderOffset.before(10 * 24 * 60)],
      );
      final notice = builder
          .reminders(PlannerSnapshot(events: [exam]), now)
          .single;
      expect(notice.at, DateTime(2026, 11, 15, 9));
    });
  });
}
