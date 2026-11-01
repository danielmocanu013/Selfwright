import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selfwright/core/db/app_database.dart';
import 'package:selfwright/core/device/device_settings.dart';
import 'package:selfwright/core/notifications/notice.dart';
import 'package:selfwright/core/recurrence/repeat_rule.dart';
import 'package:selfwright/core/security/app_lock.dart';
import 'package:selfwright/core/settings/profile_settings.dart';
import 'package:selfwright/core/time/local_date.dart';
import 'package:selfwright/modules/planner/data/planner_repository.dart';
import 'package:selfwright/modules/planner/domain/event.dart';
import 'package:selfwright/modules/planner/domain/occurrence.dart';
import 'package:selfwright/modules/planner/domain/snapshot.dart';

import '../helpers/harness.dart';
import '../planner/fixtures.dart';

Future<void> seedRoutine(
  AppDatabase db, {
  required String id,
  required String title,
  required int at,
  LocalDate? start,
  EventIntent intent = EventIntent.accomplish,
  List<LocalDateLike> done = const [],
  List<LocalDateLike> skipped = const [],
}) async {
  final repo = PlannerRepository(db);
  final event = await repo.create(
    ev(
      title,
      id: id,
      date: start ?? d(2026, 10, 12),
      at: at,
      duration: 60,
      repeat: RepeatRule.daily(),
      intent: intent,
    ).fields,
  );
  final snapshot = PlannerSnapshot(events: [event]);
  for (final day in done) {
    await repo.setStatus(
      snapshot.on(d(day.$1, day.$2, day.$3)).single,
      CompletionStatus.done,
    );
  }
  for (final day in skipped) {
    await repo.setStatus(
      snapshot.on(d(day.$1, day.$2, day.$3)).single,
      CompletionStatus.skipped,
    );
  }
}

typedef LocalDateLike = (int, int, int);

void main() {
  appTest('guided creation of a timed task schedules its reminder', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    await tester.tap(find.byKey(const Key('add-plan')));
    await tester.pumpAndSettle();

    expect(find.text('What should we call it?'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('guided-title')),
      'Submit report',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('guided-next')));
    await tester.pumpAndSettle();
    expect(find.text('Any details?'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('when-day')));
    await tester.pumpAndSettle();
    expect(find.text('Which day?'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Today'));
    await tester.pumpAndSettle();
    expect(find.text('At what time?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('time-pick')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('How long?'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, '1 h'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('repeat-once')));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Is this something you attend, or something you must get done?',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('decide-accomplish')));
    await tester.pumpAndSettle();
    expect(find.text('Remind you?'), findsOneWidget);
    await tester.tap(find.text('10 min before'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('importance-high')));
    await tester.pumpAndSettle();

    // The review card explains the derived fields.
    expect(find.text('Review'), findsOneWidget);
    expect(find.text('Plan'), findsWidgets);
    expect(find.text('It happens once'), findsOneWidget);
    expect(find.text('You must get it done'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await app.settle();

    final event = (await tester.runAsync(app.repo.load))!.events.single;
    expect(event, isA<Plan>());
    expect(event.checkable, isTrue);
    expect(event.importance, Importance.high);
    expect(event.startMinute, hm(9));
    expect(event.fields.durationMin, 60);
    expect(event.fields.reminders, [ReminderOffset.tenMinutes]);

    final reminder = app.gateway.scheduled.firstWhere(
      (n) => n.kind == NoticeKind.reminder,
    );
    expect(reminder.title, 'Submit report');
    expect(reminder.at, DateTime(2026, 10, 18, 8, 50));
    expect(find.byKey(Key('block-${event.id}@')), findsOneWidget);
  });

  appTest('as soon as I can asks for a deadline, then a daily reminder', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    await tester.tap(find.byKey(const Key('add-plan')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('guided-title')),
      'Renew ID card',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('guided-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('when-asap')));
    await tester.pumpAndSettle();

    expect(find.text('Is there a deadline?'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Tomorrow'));
    await tester.pumpAndSettle();

    expect(find.text('Remind you every day until then?'), findsOneWidget);
    expect(find.text('Every day at 6:00 PM'), findsOneWidget);
    await tester.tap(find.byKey(const Key('remind-daily')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('importance-normal')));
    await tester.pumpAndSettle();

    expect(find.text('Deadline'), findsOneWidget);
    expect(find.text('Every day at 6:00 PM'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await app.settle();

    final event = (await tester.runAsync(app.repo.load))!.events.single;
    expect(event.isAnytime, isTrue);
    expect(event.fields.deadline, d(2026, 10, 19));
    expect(event.fields.reminders, const [ReminderOffset.daily(at: 18 * 60)]);

    // In Anytime, with when it is due.
    expect(find.text('Anytime'), findsOneWidget);
    expect(find.text('by tomorrow'), findsOneWidget);
    // Today and tomorrow at 18:00, and in the digest as well.
    final reminders = app.gateway.scheduled.where(
      (n) => n.kind == NoticeKind.reminder,
    );
    expect(reminders.map((n) => n.at), [
      DateTime(2026, 10, 18, 18),
      DateTime(2026, 10, 19, 18),
    ]);
    final digest = app.gateway.scheduled.firstWhere(
      (n) => n.kind == NoticeKind.digest,
    );
    expect(digest.body, 'Renew ID card (due today)');
  });

  appTest('a deadline and its reminder can be turned down', (tester) async {
    final app = await pumpApp(tester);
    await tester.tap(find.byKey(const Key('add-plan')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('guided-title')), 'Haircut');
    await tester.pump();
    await tester.tap(find.byKey(const Key('guided-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('when-asap')));
    await tester.pumpAndSettle();

    // No deadline goes straight on to importance.
    await tester.tap(find.byKey(const Key('deadline-none')));
    await tester.pumpAndSettle();
    expect(find.text('How important is it?'), findsOneWidget);

    // Back again: with a deadline, "No reminder" is a choice.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Next week'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('remind-none')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('importance-normal')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await app.settle();

    final event = (await tester.runAsync(app.repo.load))!.events.single;
    expect(event.fields.deadline, d(2026, 10, 19));
    expect(event.fields.reminders, isEmpty);
    expect(
      app.gateway.scheduled.where((n) => n.kind == NoticeKind.reminder),
      isEmpty,
    );
  });

  appTest('the deadline can be picked and cleared on the review card', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    await tester.enterText(find.byKey(const Key('quick-add')), 'Renew ID card');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await app.settle();
    await tester.tap(find.text('Renew ID card'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sheet-edit')));
    await tester.pumpAndSettle();

    expect(find.text('No deadline'), findsOneWidget);
    await tester.tap(find.text('Deadline'));
    await tester.pumpAndSettle();
    // The date picker opens on tomorrow, one tap from accepting.
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('No deadline'), findsNothing);
    expect(find.text('Tomorrow'), findsOneWidget);
    expect(find.text('Every day at 6:00 PM'), findsOneWidget);

    await tester.tap(find.byTooltip('No deadline'));
    await tester.pumpAndSettle();
    expect(find.text('No deadline'), findsOneWidget);
    expect(find.text('Every day at 6:00 PM'), findsNothing);
  });

  appTest('repeat-after-done items skip the deciding question', (tester) async {
    final app = await pumpApp(tester);
    await tester.tap(find.byKey(const Key('add-plan')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('guided-title')),
      'Water the plants',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('guided-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('when-day')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Today'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('time-pick')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, '30 min'));
    await tester.pumpAndSettle();

    // Three days after each time it's done.
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('After I finish it'));
    await tester.pumpAndSettle();
    final confirm = find.widgetWithText(FilledButton, 'Done');
    await tester.ensureVisible(confirm);
    await tester.tap(confirm);
    await tester.pumpAndSettle();

    // Always checked off, so there is nothing to decide.
    expect(find.byKey(const Key('decide-attend')), findsNothing);
    expect(find.text('Remind you?'), findsOneWidget);
    await tester.tap(find.text('10 min before'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('importance-high')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await app.settle();

    final event = (await tester.runAsync(app.repo.load))!.events.single;
    expect(event, isA<Plan>());
    expect(event.repeatsAfterDone, isTrue);
    expect(event.fields.repeatAfterDoneDays, 3);
    expect(event.checkable, isTrue);
  });

  appTest('editing one occurrence of a routine leaves the rest alone', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      seed: (db) => seedRoutine(db, id: 'gym', title: 'Gym', at: hm(9)),
    );
    final block = find.byKey(const Key('block-gym@2026-10-18'));
    await tester.ensureVisible(block);
    await tester.tap(block);
    await tester.pumpAndSettle();
    expect(find.text('Every day'), findsOneWidget);
    await tester.tap(find.byKey(const Key('sheet-edit')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('review-title')), 'Leg day');
    await tester.pump();
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.text('Change which events?'), findsOneWidget);
    await tester.tap(find.text('This event'));
    await app.settle();

    final data = (await tester.runAsync(app.repo.load))!;
    final snapshot = PlannerSnapshot(
      events: data.events,
      exceptions: data.exceptions,
      completions: data.completions,
    );
    expect(snapshot.on(d(2026, 10, 18)).single.title, 'Leg day');
    expect(snapshot.on(d(2026, 10, 19)).single.title, 'Gym');
    expect(find.text('Leg day'), findsOneWidget);
  });

  appTest('goals: one free goal tracks attendance of a routine', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      seed: (db) async {
        await seedRoutine(
          db,
          id: 'run',
          title: 'Run',
          at: hm(7),
          done: const [(2026, 10, 12), (2026, 10, 13)],
        );
        await ProfileSettingsRepository(db)
            .set(ProfileSettings.keys.enabledModules, ['goals']);
      },
    );
    await tester.tap(find.byKey(const Key('nav-goals')));
    await app.settle();
    expect(find.text('See your progress'), findsOneWidget);
    await tester.tap(find.byKey(const Key('new-goal')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('goal-series-Run')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('goal-series-next')));
    await tester.pumpAndSettle();
    expect(find.text('Set your aim'), findsOneWidget);
    // The aim is a number of sessions, out of all 31 this month, though Run
    // only started on the 12th.
    expect(find.text('25 of 31'), findsOneWidget);
    expect(find.text('sessions a month · 81%'), findsOneWidget);
    await tester.tap(find.byKey(const Key('goal-aim-plus')));
    await tester.pumpAndSettle();
    expect(find.text('26 of 31'), findsOneWidget);
    expect(find.text('sessions a month · 84%'), findsOneWidget);
    // Another period keeps the share, rounded up: 84% of 7 sessions.
    await tester.tap(find.byKey(const Key('goal-show-weekly')));
    await tester.pumpAndSettle();
    expect(find.text('6 of 7'), findsOneWidget);
    expect(find.text('sessions a week · 86%'), findsOneWidget);
    await tester.tap(find.byKey(const Key('goal-show-monthly')));
    await tester.pumpAndSettle();
    expect(find.text('26 of 31'), findsOneWidget);
    await tester.tap(find.byKey(const Key('goal-aim-minus')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('goal-next')));
    await tester.pumpAndSettle();
    final name = tester.widget<TextField>(find.byKey(const Key('goal-name')));
    expect(name.controller!.text, 'Run: 81% attendance');
    await tester.tap(find.byKey(const Key('goal-save')));
    await app.settle();

    // The aim is 25 of October's 31 sessions. On Sunday the 18th, 2 were done
    // and 4 missed, which it has room for; today's is still to come.
    expect(find.text('Run: 81% attendance'), findsOneWidget);
    expect(find.text('2 of 31 this month'), findsOneWidget);
    expect(find.text('Aim 25 of 31'), findsOneWidget);
    expect(find.text('8%'), findsOneWidget);
    expect(find.text('On track'), findsOneWidget);
    // One task: the total is the whole story, with no rows under it.
    expect(find.text('2 of 31'), findsNothing);

    await tester.tap(find.byKey(const Key('new-goal')));
    await tester.pumpAndSettle();
    expect(find.text('One active goal is free'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    // The Planner shows the goal inline.
    await tester.tap(find.byKey(const Key('nav-planner')));
    await app.settle();
    expect(find.textContaining('Run: 81% attendance'), findsOneWidget);
  });

  appTest('goals: progress is toward the aim, out of the whole period', (
    tester,
  ) async {
    // Gym every day from Friday 30 October, with today's session done: only
    // 3 sessions are left in this week and 2 in this month.
    final app = await pumpApp(
      tester,
      now: DateTime(2026, 10, 30, 18),
      seed: (db) async {
        await seedRoutine(
          db,
          id: 'gym',
          title: 'Gym',
          at: hm(12),
          start: d(2026, 10, 30),
          done: const [(2026, 10, 30)],
        );
        await ProfileSettingsRepository(db)
            .set(ProfileSettings.keys.enabledModules, ['goals']);
      },
    );
    await tester.tap(find.byKey(const Key('nav-goals')));
    await app.settle();
    await tester.tap(find.byKey(const Key('new-goal')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('goal-series-Gym')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('goal-series-next')));
    await tester.pumpAndSettle();

    expect(find.text('25 of 31'), findsOneWidget);
    expect(find.text('sessions a month · 81%'), findsOneWidget);
    await tester.tap(find.byKey(const Key('goal-show-yearly')));
    await tester.pumpAndSettle();
    expect(find.text('293 of 366'), findsOneWidget);
    expect(find.text('sessions a year · 80%'), findsOneWidget);
    // A year of sessions is too many to step through one at a time.
    await tester.tap(find.byKey(const Key('goal-aim-plus')));
    await tester.pumpAndSettle();
    expect(find.text('298 of 366'), findsOneWidget);

    await tester.tap(find.byKey(const Key('goal-show-weekly')));
    await tester.pumpAndSettle();
    expect(find.text('6 of 7'), findsOneWidget);
    expect(find.text('sessions a week · 86%'), findsOneWidget);
    await tester.tap(find.byKey(const Key('goal-aim-minus')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('goal-aim-minus')));
    await tester.pumpAndSettle();
    expect(find.text('4 of 7'), findsOneWidget);
    expect(find.text('sessions a week · 57%'), findsOneWidget);
    await tester.tap(find.byKey(const Key('goal-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('goal-save')));
    await app.settle();

    // One session of the week's 7, a quarter of the way to the 4 aimed for.
    expect(find.text('1 of 7 this week'), findsOneWidget);
    expect(find.text('Aim 4 of 7'), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);
    expect(find.text('On track'), findsOneWidget);
  });

  appTest('goals: the aim goes up to the most a period can hold', (
    tester,
  ) async {
    // Gym every day from Monday 26 October, with two sessions skipped and two
    // made: the limit and the totals stay the same, whatever happened.
    final app = await pumpApp(
      tester,
      now: DateTime(2026, 10, 30, 18),
      seed: (db) async {
        await seedRoutine(
          db,
          id: 'gym',
          title: 'Gym',
          at: hm(12),
          start: d(2026, 10, 26),
          done: const [(2026, 10, 28), (2026, 10, 29)],
          skipped: const [(2026, 10, 26), (2026, 10, 27)],
        );
        await ProfileSettingsRepository(db)
            .set(ProfileSettings.keys.enabledModules, ['goals']);
      },
    );
    await tester.tap(find.byKey(const Key('nav-goals')));
    await app.settle();
    await tester.tap(find.byKey(const Key('new-goal')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('goal-series-Gym')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('goal-series-next')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('goal-show-weekly')));
    await tester.pumpAndSettle();
    expect(find.text('6 of 7'), findsOneWidget);
    await tester.tap(find.byKey(const Key('goal-aim-plus')));
    await tester.pumpAndSettle();
    expect(find.text('7 of 7'), findsOneWidget);
    expect(find.text('sessions a week · 100%'), findsOneWidget);
    final plus = find.byKey(const Key('goal-aim-plus'));
    expect(tester.widget<IconButton>(plus).onPressed, isNull);
    await tester.tap(find.byKey(const Key('goal-show-yearly')));
    await tester.pumpAndSettle();
    expect(find.text('366 of 366'), findsOneWidget);
    expect(find.text('sessions a year · 100%'), findsOneWidget);
    await tester.tap(find.byKey(const Key('goal-show-monthly')));
    await tester.pumpAndSettle();
    expect(find.text('31 of 31'), findsOneWidget);
    expect(find.text('sessions a month · 100%'), findsOneWidget);
    await tester.tap(find.byKey(const Key('goal-show-weekly')));
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const Key('goal-aim-minus')));
      await tester.pumpAndSettle();
    }
    expect(find.text('4 of 7'), findsOneWidget);
    await tester.tap(find.byKey(const Key('goal-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('goal-save')));
    await app.settle();

    // Out of all 7, with the skipped ones among those not made. Two sessions
    // are halfway to the 4 aimed for, with three days left to make the rest.
    expect(find.text('2 of 7 this week'), findsOneWidget);
    expect(find.text('Aim 4 of 7'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('On track'), findsOneWidget);

    await tester.tap(find.text('2 of 7 this week'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Month'));
    await tester.pumpAndSettle();
    expect(find.text('2 of 31 this month'), findsOneWidget);
    expect(find.text('Aim 18 of 31'), findsOneWidget);
    await tester.tap(find.text('Year'));
    await tester.pumpAndSettle();
    expect(find.text('2 of 365 this year'), findsOneWidget);
    expect(find.text('Aim 209 of 365'), findsOneWidget);
  });

  appTest('goals: a shorter month or a longer year changes what is shown', (
    tester,
  ) async {
    // February 2028 has 29 days, and 2028 is a leap year.
    final app = await pumpApp(
      tester,
      now: DateTime(2028, 2, 10, 18),
      seed: (db) async {
        await seedRoutine(
          db,
          id: 'gym',
          title: 'Gym',
          at: hm(12),
          start: d(2028, 2, 1),
          done: const [(2028, 2, 1)],
        );
        await ProfileSettingsRepository(db)
            .set(ProfileSettings.keys.enabledModules, ['goals']);
      },
    );
    await tester.tap(find.byKey(const Key('nav-goals')));
    await app.settle();
    await tester.tap(find.byKey(const Key('new-goal')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('goal-series-Gym')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('goal-series-next')));
    await tester.pumpAndSettle();

    // The aim is set against a 31-day month, even in February.
    expect(find.text('25 of 31'), findsOneWidget);
    for (var i = 0; i < 6; i++) {
      await tester.tap(find.byKey(const Key('goal-aim-plus')));
      await tester.pumpAndSettle();
    }
    expect(find.text('31 of 31'), findsOneWidget);
    await tester.tap(find.byKey(const Key('goal-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('goal-save')));
    await app.settle();

    // 31 times a month is every session of the month it is shown for.
    expect(find.text('1 of 29 this month'), findsOneWidget);
    expect(find.text('Aim 29 of 29'), findsOneWidget);
    await tester.tap(find.text('1 of 29 this month'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Year'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 366 this year'), findsOneWidget);
    expect(find.text('Aim 366 of 366'), findsOneWidget);
  });

  appTest('goals: several tasks, a total, and week, month and year', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      seed: (db) async {
        await seedRoutine(
          db,
          id: 'run',
          title: 'Run',
          at: hm(7),
          done: const [(2026, 10, 12), (2026, 10, 13)],
        );
        await seedRoutine(
          db,
          id: 'swim',
          title: 'Swim',
          at: hm(18),
          done: const [
            (2026, 10, 12),
            (2026, 10, 13),
            (2026, 10, 14),
            (2026, 10, 15),
            (2026, 10, 16),
            (2026, 10, 17),
          ],
        );
        await ProfileSettingsRepository(db)
            .set(ProfileSettings.keys.enabledModules, ['goals']);
      },
    );
    await tester.tap(find.byKey(const Key('nav-goals')));
    await app.settle();
    await tester.tap(find.byKey(const Key('new-goal')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('goal-series-Run')));
    await tester.tap(find.byKey(const Key('goal-series-Swim')));
    await tester.pumpAndSettle();
    expect(find.text('Continue with 2 tasks'), findsOneWidget);
    await tester.tap(find.byKey(const Key('goal-series-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('goal-show-weekly')));
    await tester.tap(find.byKey(const Key('goal-next')));
    await tester.pumpAndSettle();
    final name = tester.widget<TextField>(find.byKey(const Key('goal-name')));
    expect(name.controller!.text, 'Run, Swim: 86% attendance');
    await tester.tap(find.byKey(const Key('goal-save')));
    await app.settle();

    // This week: 8 sessions done out of 14, aiming for 12. Run has missed 4,
    // and the aim only has room for 2.
    expect(find.text('8 of 14 this week'), findsOneWidget);
    expect(find.text('Aim 12 of 14'), findsOneWidget);
    expect(find.text('Behind'), findsOneWidget);
    expect(find.text('Run'), findsOneWidget);
    expect(find.text('2 of 7'), findsOneWidget);
    expect(find.text('33.33%'), findsOneWidget);
    expect(find.text('Swim'), findsOneWidget);
    expect(find.text('6 of 7'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);

    await tester.tap(find.text('Run, Swim: 86% attendance'));
    await tester.pumpAndSettle();
    // The detail opens on the card's period, then switches.
    expect(find.text('8 of 14 this week'), findsNWidgets(2));
    await tester.tap(find.text('Month'));
    await tester.pumpAndSettle();
    expect(find.text('8 of 62 this month'), findsOneWidget);
    // The same share in another period: 12 of 14 becomes 54 of 62.
    expect(find.text('Aim 54 of 62'), findsOneWidget);
    expect(find.text('2 of 31'), findsOneWidget);
    await tester.tap(find.text('Year'));
    await tester.pumpAndSettle();
    // The whole year: 365 sessions of each.
    expect(find.text('8 of 730 this year'), findsOneWidget);
    expect(find.text('6 of 365'), findsOneWidget);
  });

  appTest('app lock covers the planner until unlocked', (tester) async {
    final auth = FakeAuthenticator(succeeds: false);
    final app = await pumpApp(
      tester,
      settings: const DeviceSettings(lastProfile: 'guest', appLock: true),
      authenticator: auth,
    );
    expect(find.text('Selfwright is locked'), findsOneWidget);
    expect(find.text("Couldn't unlock. Try again."), findsOneWidget);
    auth.succeeds = true;
    await tester.tap(find.byKey(const Key('unlock')));
    await app.settle();
    expect(find.text('Selfwright is locked'), findsNothing);
    expect(find.byKey(const Key('quick-add')), findsOneWidget);
    expect(auth.attempts, 2);
  });

  appTest('the Undo message sits above the + button, then goes away', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    await tester.enterText(find.byKey(const Key('quick-add')), 'Old idea');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await app.settle();
    await tester.tap(find.text('Old idea'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sheet-delete')));
    await tester.pumpAndSettle();

    final message = find.widgetWithText(
      SnackBar,
      'Deleted. It stays in Trash for 30 days.',
    );
    expect(message, findsOneWidget);
    expect(
      tester.getRect(message).bottom,
      lessThanOrEqualTo(tester.getRect(find.byKey(const Key('add-plan'))).top),
    );
    // Like any message, it times out.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(message, findsNothing);
  });

  appTest('deleted items wait in Trash and can be restored', (tester) async {
    final app = await pumpApp(tester);
    await tester.enterText(find.byKey(const Key('quick-add')), 'Old idea');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await app.settle();
    await tester.tap(find.text('Old idea'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sheet-delete')));
    await app.settle();
    expect(
      find.text('Deleted. It stays in Trash for 30 days.'),
      findsOneWidget,
    );
    expect(find.text('Old idea'), findsNothing);

    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();
    final trash = find.byKey(const Key('open-trash'));
    await tester.scrollUntilVisible(trash, 200);
    await tester.ensureVisible(trash);
    await tester.pumpAndSettle();
    await tester.tap(trash);
    await app.settle();
    expect(find.text('Old idea'), findsOneWidget);
    await tester.tap(find.text('Restore'));
    await app.settle();
    expect(find.text('Trash is empty.'), findsOneWidget);
    expect(
      (await tester.runAsync(app.repo.load))!.events.single.title,
      'Old idea',
    );
  });

  appTest('month range and the month to-do list', (tester) async {
    final app = await pumpApp(
      tester,
      seed: (db) async {
        final repo = PlannerRepository(db);
        await repo.create(ev('Pay rent', date: d(2026, 10, 28)).fields);
        await repo.create(ev('Next month', date: d(2026, 11, 3)).fields);
      },
    );
    await tester.tap(find.text('Month').first);
    await app.settle();
    // The grid shows the whole month.
    expect(find.byKey(const Key('day-2026-10-01')), findsOneWidget);
    expect(find.byKey(const Key('day-2026-10-31')), findsOneWidget);
    await tester.tap(find.widgetWithText(SegmentedButton<TodoScope>, 'Month'));
    await app.settle();
    expect(find.text('Pay rent'), findsOneWidget);
    expect(find.text('Next month'), findsNothing);
  });

  appTest('turning Goals on and off shows and hides the module bar', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    expect(find.byKey(const Key('nav-goals')), findsNothing);
    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('module-goals')));
    await app.settle();
    await tester.pageBack();
    await app.settle();
    expect(find.byKey(const Key('nav-goals')), findsOneWidget);
  });
}
