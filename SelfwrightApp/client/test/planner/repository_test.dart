import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selfwright/core/db/app_database.dart';
import 'package:selfwright/core/recurrence/repeat_rule.dart';
import 'package:selfwright/core/time/local_date.dart';
import 'package:selfwright/modules/planner/data/planner_repository.dart';
import 'package:selfwright/modules/planner/domain/event.dart';
import 'package:selfwright/modules/planner/domain/occurrence.dart';
import 'package:selfwright/modules/planner/domain/snapshot.dart';

import 'fixtures.dart';

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  late AppDatabase db;
  late PlannerRepository repo;
  var now = DateTime(2026, 10, 18, 9);

  setUp(() {
    now = DateTime(2026, 10, 18, 9);
    db = AppDatabase(NativeDatabase.memory(), now: () => now);
    repo = PlannerRepository(db, now: () => now);
  });
  tearDown(() => db.close());

  Future<PlannerSnapshot> snapshot() async {
    final data = await repo.load();
    return PlannerSnapshot(
      events: data.events,
      exceptions: data.exceptions,
      completions: data.completions,
    );
  }

  EventFields fields(
    String title, {
    LocalDate? date,
    int? at,
    RepeatRule? repeat,
  }) => ev(
    title,
    date: date,
    at: at,
    repeat: repeat,
  ).fields.copyWith(sortOrder: null);

  test(
    'writes are stamped with increasing clocks and queued for sync',
    () async {
      final created = await repo.create(fields('Read'));
      final first = (await db.select(db.events).getSingle()).updatedAt;
      now = now.add(const Duration(milliseconds: 1));
      await repo.save(created.update((f) => f.copyWith(title: 'Read more')));
      final second = (await db.select(db.events).getSingle()).updatedAt;
      expect(second.compareTo(first), greaterThan(0));
      final outbox = await db.select(db.outbox).get();
      expect(outbox.single.clock, second);
      expect(created.fields.sortOrder, isNotNull);
    },
  );

  test(
    'writes from another connection to the file move the clock on',
    () async {
      // The reminder action handler opens the same file from a background
      // isolate while the app keeps its own connection open.
      final dir = await Directory.systemTemp.createTemp('selfwright');
      final file = File('${dir.path}/profile.db');
      final app = AppDatabase(NativeDatabase(file), now: () => now);
      final handler = AppDatabase(NativeDatabase(file), now: () => now);
      addTearDown(() async {
        await app.close();
        await handler.close();
        await dir.delete(recursive: true);
      });
      final appRepo = PlannerRepository(app, now: () => now);
      final event = await appRepo.create(fields('Read'));
      // Done from the notification, then an edit in the app, all within one
      // millisecond, so only the counter keeps the stamps apart.
      await PlannerRepository(handler, now: () => now).setStatusFor(
        eventId: event.id,
        seriesId: event.seriesId,
        instance: null,
        status: CompletionStatus.done,
      );
      await appRepo.save(event.update((f) => f.copyWith(title: 'Read more')));
      final checked =
          (await app.select(app.eventCompletions).getSingle()).updatedAt;
      final edited = (await app.select(app.events).getSingle()).updatedAt;
      expect(edited.compareTo(checked), greaterThan(0));
    },
  );

  test('new items go to the end of the manual order', () async {
    final a = await repo.create(fields('A'));
    final b = await repo.create(fields('B'));
    expect(a.fields.sortOrder!.compareTo(b.fields.sortOrder!), lessThan(0));
  });

  test('invalid events are rejected', () async {
    expect(() => repo.create(fields('  ')), throwsA(isA<ValidationFailure>()));
  });

  test('check-offs are per occurrence and undoable', () async {
    await repo.create(
      fields('Run', date: d(2026, 10, 12), repeat: RepeatRule.daily()),
    );
    var s = await snapshot();
    final monday = s.on(d(2026, 10, 12)).single;
    final undo = await repo.setStatus(monday, CompletionStatus.done);
    s = await snapshot();
    expect(s.on(d(2026, 10, 12)).single.isDone, isTrue);
    expect(s.on(d(2026, 10, 13)).single.isResolved, isFalse);
    await undo();
    s = await snapshot();
    expect(s.on(d(2026, 10, 12)).single.isResolved, isFalse);
    // Checking again revives the same record instead of adding another.
    await repo.setStatus(s.on(d(2026, 10, 12)).single, CompletionStatus.done);
    expect((await db.select(db.eventCompletions).get()).length, 1);
  });

  group('edit scopes', () {
    late PlannerEvent gym;
    setUp(() async {
      gym = await repo.create(
        fields(
          'Gym',
          date: d(2026, 10, 12),
          at: hm(8),
          repeat: RepeatRule.daily().endingAfter(10),
        ),
      );
    });

    test('this event writes an exception', () async {
      var s = await snapshot();
      final wed = s.on(d(2026, 10, 14)).single;
      final edited = wed.event.fields.copyWith(
        date: d(2026, 10, 14),
        startMinute: hm(18),
      );
      expect(PlannerRepository.canEditSingle(wed, edited), isTrue);
      final undo = await repo.editOccurrence(wed, edited, EditScope.thisEvent);
      s = await snapshot();
      expect(s.on(d(2026, 10, 14)).single.startMinute, hm(18));
      expect(s.on(d(2026, 10, 15)).single.startMinute, hm(8));
      await undo();
      s = await snapshot();
      expect(s.on(d(2026, 10, 14)).single.startMinute, hm(8));
    });

    test(
      'this and following splits the series and keeps the series id',
      () async {
        var s = await snapshot();
        // An early check-off and a single-day change after the split point.
        await repo.setStatus(
          s.on(d(2026, 10, 17)).single,
          CompletionStatus.done,
        );
        await repo.moveOccurrence(
          s.on(d(2026, 10, 18)).single,
          d(2026, 10, 25),
        );
        s = await snapshot();
        final thu = s.on(d(2026, 10, 15)).single;
        final undo = await repo.editOccurrence(
          thu,
          thu.event.fields.copyWith(
            date: d(2026, 10, 15),
            title: 'Gym (new plan)',
          ),
          EditScope.thisAndFollowing,
        );
        s = await snapshot();
        expect(s.events.length, 2);
        expect(s.events.map((e) => e.seriesId).toSet(), {gym.seriesId});
        final all = s.between(d(2026, 10, 12), d(2026, 10, 31));
        // Ten in total: three before the split, seven after, one moved.
        expect(all.length, 10);
        expect(all.where((o) => o.title == 'Gym').length, 3);
        expect(s.on(d(2026, 10, 17)).single.isDone, isTrue);
        expect(s.on(d(2026, 10, 25)).single.title, 'Gym (new plan)');
        await undo();
        s = await snapshot();
        expect(s.events.single.title, 'Gym');
        expect(s.on(d(2026, 10, 17)).single.isDone, isTrue);
        expect(s.on(d(2026, 10, 25)).single.instanceDate, d(2026, 10, 18));
      },
    );

    test('all events edits the series and can shift it', () async {
      var s = await snapshot();
      final wed = s.on(d(2026, 10, 14)).single;
      await repo.editOccurrence(
        wed,
        wed.event.fields.copyWith(date: d(2026, 10, 15), title: 'Gym+'),
        EditScope.allEvents,
      );
      s = await snapshot();
      expect(s.events.single.date, d(2026, 10, 13));
      expect(s.events.single.title, 'Gym+');
    });

    test('deleting one, the rest, or all', () async {
      var s = await snapshot();
      var undo = await repo.deleteOccurrence(
        s.on(d(2026, 10, 13)).single,
        EditScope.thisEvent,
      );
      s = await snapshot();
      expect(s.on(d(2026, 10, 13)), isEmpty);
      await undo();
      s = await snapshot();
      expect(s.on(d(2026, 10, 13)), hasLength(1));

      await repo.deleteOccurrence(
        s.on(d(2026, 10, 16)).single,
        EditScope.thisAndFollowing,
      );
      s = await snapshot();
      expect(s.between(d(2026, 10, 12), d(2026, 10, 31)).length, 4);

      undo = await repo.deleteOccurrence(
        s.on(d(2026, 10, 12)).single,
        EditScope.allEvents,
      );
      s = await snapshot();
      expect(s.events, isEmpty);
      await undo();
      expect((await snapshot()).events, hasLength(1));
    });

    test('all events deletes every part of a split series', () async {
      var s = await snapshot();
      final thu = s.on(d(2026, 10, 15)).single;
      await repo.editOccurrence(
        thu,
        thu.event.fields.copyWith(date: d(2026, 10, 15), startMinute: hm(18)),
        EditScope.thisAndFollowing,
      );
      s = await snapshot();
      expect(s.events, hasLength(2));
      final undo = await repo.deleteOccurrence(
        s.on(d(2026, 10, 18)).single,
        EditScope.allEvents,
      );
      s = await snapshot();
      expect(s.events, isEmpty);
      expect(s.between(d(2026, 10, 12), d(2026, 10, 31)), isEmpty);
      await undo();
      s = await snapshot();
      expect(s.events, hasLength(2));
      expect(s.between(d(2026, 10, 12), d(2026, 10, 31)), hasLength(10));
    });

    test('all events edits carry what changed to every part', () async {
      var s = await snapshot();
      final thu = s.on(d(2026, 10, 15)).single;
      await repo.editOccurrence(
        thu,
        thu.event.fields.copyWith(date: d(2026, 10, 15), startMinute: hm(18)),
        EditScope.thisAndFollowing,
      );
      s = await snapshot();

      // A new name from the 18:00 part reaches the 08:00 part, and each
      // part keeps its own time, which the edit did not change.
      var sat = s.on(d(2026, 10, 17)).single;
      final undo = await repo.editOccurrence(
        sat,
        fieldsForOccurrence(sat).copyWith(title: 'Gym+'),
        EditScope.allEvents,
      );
      s = await snapshot();
      var all = s.between(d(2026, 10, 12), d(2026, 10, 31));
      expect(all, hasLength(10));
      expect(all.map((o) => o.title).toSet(), {'Gym+'});
      expect(s.on(d(2026, 10, 12)).single.startMinute, hm(8));
      expect(s.on(d(2026, 10, 17)).single.startMinute, hm(18));
      await undo();
      s = await snapshot();
      all = s.between(d(2026, 10, 12), d(2026, 10, 31));
      expect(all.map((o) => o.title).toSet(), {'Gym'});

      // A new time goes to every part, which keep their own days.
      sat = s.on(d(2026, 10, 17)).single;
      await repo.editOccurrence(
        sat,
        fieldsForOccurrence(sat).copyWith(startMinute: hm(19)),
        EditScope.allEvents,
      );
      s = await snapshot();
      all = s.between(d(2026, 10, 12), d(2026, 10, 31));
      expect(all, hasLength(10));
      expect(all.map((o) => o.startMinute).toSet(), {hm(19)});
      expect(s.events, hasLength(2));
    });

    test('this and following also removes later parts of the series', () async {
      var s = await snapshot();
      // 08:00 until the 14th, 18:00 from the 15th, 07:00 from the 18th.
      for (final (day, time) in [
        (d(2026, 10, 15), hm(18)),
        (d(2026, 10, 18), hm(7)),
      ]) {
        final o = s.on(day).single;
        await repo.editOccurrence(
          o,
          o.event.fields.copyWith(date: day, startMinute: time),
          EditScope.thisAndFollowing,
        );
        s = await snapshot();
      }
      expect(s.events, hasLength(3));
      final undo = await repo.deleteOccurrence(
        s.on(d(2026, 10, 16)).single,
        EditScope.thisAndFollowing,
      );
      s = await snapshot();
      expect(s.between(d(2026, 10, 12), d(2026, 10, 31)).map((o) => o.date), [
        d(2026, 10, 12),
        d(2026, 10, 13),
        d(2026, 10, 14),
        d(2026, 10, 15),
      ]);
      // The part that had already ended is not stretched to the new end.
      expect(s.on(d(2026, 10, 15)).single.startMinute, hm(18));
      await undo();
      s = await snapshot();
      expect(s.between(d(2026, 10, 12), d(2026, 10, 31)), hasLength(10));
    });
  });

  test('trash restores and forgets', () async {
    final a = await repo.create(fields('Keep me'));
    final b = await repo.create(fields('Forget me'));
    var s = await snapshot();
    await repo.deleteOccurrence(s.anytime().first, EditScope.allEvents);
    await repo.deleteOccurrence(s.anytime().last, EditScope.allEvents);
    var trash = await repo.watchTrash().first;
    expect(trash.length, 2);
    await repo.restore(a.id);
    await repo.deleteForever(b.id);
    trash = await repo.watchTrash().first;
    expect(trash, isEmpty);
    s = await snapshot();
    expect(s.anytime().single.title, 'Keep me');
    final forgotten = await db.rowJson(Entities.events, b.id);
    expect(forgotten!['title'], '');
    expect(forgotten['deleted'], isTrue);
  });

  test(
    'deleting forever also forgets check-offs and single-day changes',
    () async {
      final event = await repo.create(
        fields('Dentist', date: d(2026, 10, 12), repeat: RepeatRule.daily()),
      );
      var s = await snapshot();
      final tuesday = s.on(d(2026, 10, 13)).single;
      await repo.editOccurrence(
        tuesday,
        tuesday.event.fields.copyWith(
          date: d(2026, 10, 13),
          title: 'Dentist: bring the X-rays',
        ),
        EditScope.thisEvent,
      );
      await repo.setStatus(s.on(d(2026, 10, 12)).single, CompletionStatus.done);
      await repo.deleteOccurrence(tuesday, EditScope.allEvents);
      await repo.deleteForever(event.id);

      final exception = await db.select(db.eventExceptions).getSingle();
      expect(exception.deleted, isTrue);
      expect(exception.overrides, '{}');
      expect(
        (await db.select(db.eventCompletions).getSingle()).deleted,
        isTrue,
      );
      // Nothing of it is left once its tombstones are old enough to purge.
      await db.purgeTombstones(now);
      expect(await db.select(db.events).get(), isEmpty);
      expect(await db.select(db.eventExceptions).get(), isEmpty);
      expect(await db.select(db.eventCompletions).get(), isEmpty);
      expect(await db.select(db.outbox).get(), isEmpty);
    },
  );

  test('trash forgets what has been there for 30 days', () async {
    final old = await repo.create(fields('Old plan', date: d(2026, 10, 18)));
    var s = await snapshot();
    await repo.setStatus(s.on(d(2026, 10, 18)).single, CompletionStatus.done);
    await repo.deleteOccurrence(
      s.on(d(2026, 10, 18)).single,
      EditScope.allEvents,
    );
    now = now.add(const Duration(days: 20));
    final recent = await repo.create(fields('Recent plan'));
    s = await snapshot();
    await repo.deleteOccurrence(s.anytime().single, EditScope.allEvents);
    now = now.add(const Duration(days: 11));

    await repo.forgetExpiredTrash();
    expect((await db.rowJson(Entities.events, old.id))!['title'], '');
    expect((await db.select(db.eventCompletions).getSingle()).deleted, isTrue);
    final trash = await repo.watchTrash().first;
    expect(trash.single.$1.id, recent.id);
    expect(trash.single.$1.title, 'Recent plan');
  });

  test('reorder writes one key between neighbours', () async {
    await repo.create(fields('A', date: d(2026, 10, 18)));
    await repo.create(fields('B', date: d(2026, 10, 18)));
    await repo.create(fields('C', date: d(2026, 10, 18)));
    var s = await snapshot();
    final list = s.on(d(2026, 10, 18))
      ..sort(
        (x, y) =>
            x.event.fields.sortOrder!.compareTo(y.event.fields.sortOrder!),
      );
    // Drag C to the top.
    final reordered = [list[2], list[0], list[1]];
    await repo.reorder(reordered, 0);
    s = await snapshot();
    final titles =
        (s.on(d(2026, 10, 18))..sort(
              (x, y) => x.event.fields.sortOrder!.compareTo(
                y.event.fields.sortOrder!,
              ),
            ))
            .map((o) => o.title);
    expect(titles, ['C', 'A', 'B']);
  });

  test('merge keeps the newer clock and respects tombstones', () async {
    final other = AppDatabase(NativeDatabase.memory(), now: () => now);
    addTearDown(other.close);
    final otherRepo = PlannerRepository(other, now: () => now);
    final shared = await repo.create(fields('Shared'));
    // The other phone gets the record, then edits it later.
    await other.mergeRows(
      Entities.events,
      (await db.exportRows())[Entities.events]!,
    );
    now = now.add(const Duration(minutes: 1));
    await otherRepo.save(
      shared.update((f) => f.copyWith(title: 'Edited elsewhere')),
    );
    // An older local edit loses.
    final rows = (await other.exportRows())[Entities.events]!;
    expect(await db.mergeRows(Entities.events, rows), 1);
    expect((await snapshot()).events.single.title, 'Edited elsewhere');
    // Merging the same rows again changes nothing.
    expect(await db.mergeRows(Entities.events, rows), 0);
    // A newer delete wins over the older edit.
    now = now.add(const Duration(minutes: 1));
    await other.tombstone(Entities.events, shared.id);
    await db.mergeRows(
      Entities.events,
      (await other.exportRows())[Entities.events]!,
    );
    expect((await snapshot()).events, isEmpty);
  });
}
