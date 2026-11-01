import 'dart:ui';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selfwright/core/db/app_database.dart';
import 'package:selfwright/core/notifications/notice.dart';
import 'package:selfwright/core/time/local_date.dart';
import 'package:selfwright/l10n/app_localizations.dart';
import 'package:selfwright/modules/planner/data/planner_repository.dart';
import 'package:selfwright/modules/planner/domain/agenda.dart';
import 'package:selfwright/modules/planner/domain/digest.dart';
import 'package:selfwright/modules/planner/domain/event.dart';
import 'package:selfwright/modules/planner/domain/occurrence.dart';
import 'package:selfwright/modules/planner/domain/snapshot.dart';
import 'package:selfwright/modules/planner/reminders/planner_notices.dart';
import 'package:selfwright/modules/planner/ui/creation/draft.dart';

import 'fixtures.dart';

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  final l10n = lookupAppLocalizations(const Locale('en'));
  final builder = PlannerNoticeBuilder(
    l10n: l10n,
    profile: 'guest',
    morningMinute: 8 * 60,
  );
  const daily = ReminderOffset.daily(at: 18 * 60);

  // Sunday 18 October 2026; the deadline is Tuesday the 20th.
  final tuesday = d(2026, 10, 20);
  final task = ev('Renew ID card', deadline: tuesday, reminders: const [daily]);

  group('in the To-do panel', () {
    test('stays in Anytime up to its day, then goes to Overdue', () {
      final snapshot = PlannerSnapshot(events: [task]);
      for (final day in [d(2026, 10, 18), tuesday]) {
        final agenda = dayAgenda(snapshot, day, day.atMinute(23 * 60));
        expect(agenda.anytime.single.title, 'Renew ID card', reason: '$day');
        expect(agenda.overdue, isEmpty, reason: '$day');
      }
      final wednesday = d(2026, 10, 21);
      final late = dayAgenda(snapshot, wednesday, wednesday.atMinute(0));
      expect(late.anytime, isEmpty);
      expect(late.overdue.single.occurrence.title, 'Renew ID card');
    });

    test('is no longer overdue once done', () {
      final snapshot = PlannerSnapshot(
        events: [task],
        completions: [done(task, null, at: DateTime.utc(2026, 10, 21, 9))],
      );
      expect(overdueAt(snapshot, d(2026, 10, 22).atMinute(9 * 60)), isEmpty);
    });

    test('an overdue deadline sorts among dated items by its day', () {
      final call = ev('Call the bank', date: d(2026, 10, 19));
      final dentist = ev('Book the dentist', date: d(2026, 10, 21));
      final snapshot = PlannerSnapshot(events: [dentist, task, call]);
      final overdue = overdueAt(snapshot, d(2026, 10, 22).atMinute(9 * 60));
      expect(overdue.map((e) => e.occurrence.title), [
        'Call the bank',
        'Renew ID card',
        'Book the dentist',
      ]);
    });

    test('an item without a deadline never becomes overdue', () {
      final snapshot = PlannerSnapshot(events: [ev('Book a haircut')]);
      expect(overdueAt(snapshot, d(2027, 1, 1).atMinute(0)), isEmpty);
    });
  });

  group('in the digest', () {
    test('says when it is due, then that it is overdue', () {
      final snapshot = PlannerSnapshot(events: [task, ev('Book a haircut')]);
      String body(LocalDate day) =>
          builder.digestBody(digestFor(snapshot, day));
      expect(body(d(2026, 10, 18)), contains('Renew ID card (by Tue 20 Oct)'));
      expect(body(d(2026, 10, 19)), contains('Renew ID card (by tomorrow)'));
      expect(body(tuesday), contains('Renew ID card (due today)'));
      expect(body(d(2026, 10, 21)), contains('Renew ID card (overdue)'));
      expect(body(d(2026, 10, 21)), contains('Book a haircut'));
      // Listed once, not also as an anytime task.
      expect(digestFor(snapshot, d(2026, 10, 21)).anytime, hasLength(1));
    });
  });

  group('reminders', () {
    test('come every day up to and including the deadline', () {
      final notices = builder.reminders(
        PlannerSnapshot(events: [task]),
        d(2026, 10, 18).atMinute(9 * 60),
      );
      expect(notices.map((n) => (n.at, n.body)), [
        (DateTime(2026, 10, 18, 18), 'Due Tue 20 Oct'),
        (DateTime(2026, 10, 19, 18), 'Due tomorrow'),
        (DateTime(2026, 10, 20, 18), 'Due today'),
      ]);
      expect(notices.map((n) => n.key).toSet(), hasLength(3));
      expect(notices.first.kind, NoticeKind.reminder);
      expect(notices.first.title, 'Renew ID card');
      expect(notices.first.actionable, isTrue);
      expect(notices.first.payload.eventId, task.id);
    });

    test('skip what has passed and stop after the deadline', () {
      final snapshot = PlannerSnapshot(events: [task]);
      expect(
        builder
            .reminders(snapshot, d(2026, 10, 18).atMinute(19 * 60))
            .map((n) => n.at),
        [DateTime(2026, 10, 19, 18), DateTime(2026, 10, 20, 18)],
      );
      expect(builder.reminders(snapshot, tuesday.atMinute(19 * 60)), isEmpty);
    });

    test('stop once done, and need a deadline', () {
      final now = d(2026, 10, 18).atMinute(9 * 60);
      final finished = PlannerSnapshot(
        events: [task],
        completions: [done(task, null)],
      );
      expect(builder.reminders(finished, now), isEmpty);
      final open = ev('Book a haircut', reminders: const [daily]);
      expect(builder.reminders(PlannerSnapshot(events: [open]), now), isEmpty);
    });

    test('a far-off deadline only schedules the nearest days', () {
      final far = ev('Passport', deadline: d(2027, 6, 1), reminders: [daily]);
      final notices = builder.reminders(
        PlannerSnapshot(events: [far]),
        d(2026, 10, 18).atMinute(9 * 60),
      );
      expect(notices, hasLength(reminderHorizonDays + 1));
    });
  });

  group('editing', () {
    final base = ev('Renew ID card').fields;

    test('a deadline gets a daily reminder by default', () {
      final withDeadline = base.copyWith(deadline: tuesday);
      expect(withDefaultReminders(withDeadline, '10').reminders, [
        const ReminderOffset.daily(at: defaultDeadlineReminderMinute),
      ]);
      expect(withDefaultReminders(withDeadline, 'none').reminders, isEmpty);
      expect(withDefaultReminders(base, '10').reminders, isEmpty);
    });

    test('a day replaces the deadline and its reminder', () {
      final tidied = tidy(
        base.copyWith(
          deadline: tuesday,
          reminders: const [daily],
          date: d(2026, 10, 19),
        ),
      );
      expect(tidied.deadline, isNull);
      expect(tidied.reminders, isEmpty);
    });

    test('removing the deadline removes its reminder; keeping it keeps it', () {
      final kept = tidy(
        base.copyWith(deadline: tuesday, reminders: const [daily]),
      );
      expect(kept.deadline, tuesday);
      expect(kept.reminders, const [daily]);
      expect(tidy(kept.copyWith(deadline: null)).reminders, isEmpty);
    });
  });

  group('storing', () {
    late AppDatabase db;
    late PlannerRepository repo;
    final now = DateTime(2026, 10, 18, 9);

    setUp(() {
      db = AppDatabase(NativeDatabase.memory(), now: () => now);
      repo = PlannerRepository(db, now: () => now);
    });
    tearDown(() => db.close());

    test('a deadline and its reminder survive saving', () async {
      await repo.create(task.fields.copyWith(sortOrder: null));
      final loaded = (await repo.load()).events.single;
      expect(loaded.isAnytime, isTrue);
      expect(loaded.fields.deadline, tuesday);
      expect(loaded.fields.reminders, const [daily]);
    });

    test('moving changes the deadline and it stays as soon as I can', () async {
      await repo.create(task.fields.copyWith(sortOrder: null));
      var data = await repo.load();
      final o = PlannerSnapshot(events: data.events).anytime().single;
      final undo = await repo.moveOccurrence(o, d(2026, 10, 25));
      data = await repo.load();
      expect(data.events.single.isAnytime, isTrue);
      expect(data.events.single.fields.deadline, d(2026, 10, 25));
      await undo();
      expect((await repo.load()).events.single.fields.deadline, tuesday);
    });

    test('a dated item stores no deadline', () async {
      await repo.create(
        ev('Dentist', date: d(2026, 10, 19), deadline: tuesday).fields,
      );
      expect((await repo.load()).events.single.fields.deadline, isNull);
    });

    test('done from a reminder checks it off', () async {
      await repo.create(task.fields.copyWith(sortOrder: null));
      final data = await repo.load();
      final snapshot = PlannerSnapshot(events: data.events);
      await repo.setStatus(
        snapshot.find(task.id, null)!,
        CompletionStatus.done,
      );
      final after = await repo.load();
      final checked = PlannerSnapshot(
        events: after.events,
        completions: after.completions,
      );
      expect(checked.find(task.id, null)!.isDone, isTrue);
      expect(builder.reminders(checked, now), isEmpty);
    });
  });
}
