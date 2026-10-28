import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:selfwright/app/reminders.dart';
import 'package:selfwright/core/device/device_settings.dart';
import 'package:selfwright/core/notifications/notice.dart';
import 'package:selfwright/core/notifications/snoozes.dart';
import 'package:selfwright/core/recurrence/repeat_rule.dart';
import 'package:selfwright/l10n/app_localizations.dart';
import 'package:selfwright/modules/planner/domain/event.dart';
import 'package:selfwright/modules/planner/domain/snapshot.dart';
import 'package:selfwright/modules/planner/reminders/planner_notices.dart';

import '../planner/fixtures.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  final now = DateTime(2026, 10, 18, 9);
  final builder = PlannerNoticeBuilder(
    l10n: l10n,
    profile: 'guest',
    morningMinute: 8 * 60,
  );

  test(
    'reminders fire before timed items and on the morning of untimed ones',
    () {
      final dentist = ev(
        'Dentist',
        date: d(2026, 10, 18),
        at: hm(10),
        reminders: const [ReminderOffset.tenMinutes, ReminderOffset.oneHour],
      );
      final groceries = ev(
        'Buy groceries',
        date: d(2026, 10, 19),
        reminders: const [ReminderOffset.morning],
      );
      final notices = builder.reminders(
        PlannerSnapshot(events: [dentist, groceries]),
        now,
      );
      // The one-hour reminder for 10:00 was due at 9:00, which has passed.
      expect(notices.map((n) => (n.title, n.at)), [
        ('Dentist', DateTime(2026, 10, 18, 9, 50)),
        ('Buy groceries', DateTime(2026, 10, 19, 8)),
      ]);
      expect(notices.first.body, '10:00, in 10 min');
      expect(notices.first.payload.eventId, dentist.id);
    },
  );

  test('checked-off occurrences get no reminder', () {
    final gym = ev(
      'Gym',
      date: d(2026, 10, 18),
      at: hm(18),
      repeat: RepeatRule.daily(),
      reminders: const [ReminderOffset.atTime],
    );
    final notices = builder.reminders(
      PlannerSnapshot(events: [gym], completions: [done(gym, d(2026, 10, 18))]),
      now,
    );
    expect(notices.first.at, DateTime(2026, 10, 19, 18));
    expect(notices.first.payload.instance, '2026-10-19');
  });

  test('digests are skipped on empty days and list the day briefly', () {
    final report = ev('Submit report', date: d(2026, 10, 19), at: hm(11));
    final call = ev('Call the bank', date: d(2026, 10, 18));
    final digests = builder.digests(
      PlannerSnapshot(events: [report, call]),
      now,
    );
    // Today's 8:00 digest has passed. Tomorrow has the report and the
    // now-overdue call; the projection assumes nothing changes, so both
    // stay overdue in the five digests after it.
    expect(digests.length, 6);
    expect(digests.first.at, DateTime(2026, 10, 19, 8));
    expect(digests.first.body, 'Submit report 11:00 · Call the bank (overdue)');
    expect(
      digests.last.body,
      'Call the bank (overdue) · Submit report (overdue)',
    );
    final empty = builder.digests(PlannerSnapshot(events: [report]), now);
    expect(empty.first.at, DateTime(2026, 10, 19, 8));
    expect(empty.length, 6);
    expect(builder.digests(PlannerSnapshot.empty, now), isEmpty);
  });

  test('digests name anytime tasks, in to-do order', () {
    final gym = ev(
      'Gym',
      date: d(2026, 10, 18),
      at: hm(18),
      repeat: RepeatRule.daily(),
    );
    final digests = builder.digests(
      PlannerSnapshot(
        events: [
          gym,
          ev('Book a haircut', sortOrder: 'a'),
          ev('Renew ID card', importance: Importance.high, sortOrder: 'b'),
        ],
      ),
      now,
    );
    expect(digests.first.body, 'Gym 18:00 · Renew ID card · Book a haircut');
  });

  test('selection reserves digests first and caps the total', () {
    ScheduledNotice notice(String key, int minutes, NoticeKind kind) =>
        ScheduledNotice(
          key: key,
          at: now.add(Duration(minutes: minutes)),
          title: key,
          body: '',
          kind: kind,
          payload: const NoticePayload(profile: 'guest', type: 'x'),
        );
    final reminders = [
      for (var i = 1; i <= 80; i++) notice('r$i', i, NoticeKind.reminder),
      notice('past', -5, NoticeKind.reminder),
    ];
    final digests = [
      for (var i = 1; i <= 7; i++)
        notice('d$i', i * 24 * 60, NoticeKind.digest),
    ];
    final selected = selectNotices(
      digests: digests,
      reminders: reminders,
      now: now,
    );
    expect(selected.length, maxPendingNotices);
    expect(selected.where((n) => n.kind == NoticeKind.digest).length, 7);
    expect(selected.any((n) => n.key == 'past'), isFalse);
    expect(selected.any((n) => n.key == 'r53'), isTrue);
    expect(selected.any((n) => n.key == 'r54'), isFalse);
  });

  test('reminders off schedules nothing; snoozes come back', () {
    final task = ev(
      'Task',
      date: d(2026, 10, 18),
      at: hm(15),
      reminders: const [ReminderOffset.atTime],
    );
    final snapshot = PlannerSnapshot(events: [task]);
    expect(
      buildNotices(
        snapshot: snapshot,
        snoozes: const [],
        feedItems: const [],
        settings: const DeviceSettings(remindersEnabled: false),
        l10n: l10n,
        profile: 'guest',
        now: now,
      ),
      isEmpty,
    );
    final snooze = Snooze(
      key: 'k',
      title: 'Snoozed task',
      until: now.add(const Duration(hours: 1)),
      payload: const NoticePayload(
        profile: 'guest',
        type: NoticePayload.occurrence,
      ),
    );
    final notices = buildNotices(
      snapshot: snapshot,
      snoozes: [snooze],
      feedItems: const [],
      settings: const DeviceSettings(digestEnabled: false),
      l10n: l10n,
      profile: 'guest',
      now: now,
    );
    expect(notices.map((n) => n.title), ['Snoozed task', 'Task']);
  });

  test('payloads round-trip', () {
    const payload = NoticePayload(
      profile: 'guest',
      type: NoticePayload.occurrence,
      eventId: 'e1',
      instance: '2026-10-18',
      date: '2026-10-18',
    );
    expect(NoticePayload.decode(payload.encode()), payload);
    expect(NoticePayload.decode('garbage'), isNull);
  });
}
