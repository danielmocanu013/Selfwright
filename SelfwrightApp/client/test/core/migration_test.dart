import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selfwright/core/db/app_database.dart';
import 'package:selfwright/modules/planner/data/planner_repository.dart';
import 'package:sqlite3/sqlite3.dart';

import '../planner/fixtures.dart';

void main() {
  final now = DateTime(2026, 10, 18, 9);

  test(
    'a database from before deadlines upgrades and keeps its data',
    () async {
      final dir = await Directory.systemTemp.createTemp('selfwright');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/guest.db');

      // A version 1 file: today's schema without the column, with one event.
      final first = AppDatabase(NativeDatabase(file), now: () => now);
      await PlannerRepository(
        first,
        now: () => now,
      ).create(ev('Old plan').fields);
      await first.close();
      sqlite3.open(file.path)
        ..execute('ALTER TABLE events DROP COLUMN deadline')
        ..execute('PRAGMA user_version = 1')
        ..close();

      final db = AppDatabase(NativeDatabase(file), now: () => now);
      addTearDown(db.close);
      final repo = PlannerRepository(db, now: () => now);
      final loaded = (await repo.load()).events.single;
      expect(loaded.title, 'Old plan');
      expect(loaded.fields.deadline, isNull);
      await repo.save(
        loaded.update((f) => f.copyWith(deadline: d(2026, 10, 30))),
      );
      expect(
        (await repo.load()).events.single.fields.deadline,
        d(2026, 10, 30),
      );
    },
  );

  test('a backup from before deadlines still restores', () async {
    final source = AppDatabase(NativeDatabase.memory(), now: () => now);
    addTearDown(source.close);
    await PlannerRepository(
      source,
      now: () => now,
    ).create(ev('Old plan').fields);
    final rows = (await source.exportRows())[Entities.events]!;
    for (final row in rows) {
      row.remove('deadline');
    }

    final target = AppDatabase(NativeDatabase.memory(), now: () => now);
    addTearDown(target.close);
    expect(await target.mergeRows(Entities.events, rows), 1);
    final event = (await PlannerRepository(target).load()).events.single;
    expect(event.title, 'Old plan');
    expect(event.fields.deadline, isNull);
  });
}
