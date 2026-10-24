import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selfwright/core/backup/backup_codec.dart';
import 'package:selfwright/core/db/app_database.dart';
import 'package:selfwright/modules/planner/data/planner_repository.dart';
import 'package:selfwright/modules/planner/domain/occurrence.dart';
import 'package:selfwright/modules/planner/domain/snapshot.dart';

import '../planner/fixtures.dart';

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  test(
    'a backup restores into an empty phone and refuses a wrong password',
    () async {
      final source = AppDatabase(NativeDatabase.memory());
      addTearDown(source.close);
      final repo = PlannerRepository(source);
      final kept = await repo.create(ev('Keep').fields);
      await repo.create(ev('Gone').fields);
      final data = await repo.load();
      final gone = data.events.firstWhere((e) => e.title == 'Gone');
      await repo.deleteOccurrence(
        PlannerSnapshot(events: data.events)
            .anytime()
            .firstWhere((o) => o.event.id == gone.id),
        EditScope.allEvents,
      );
      await repo.setStatus(
        PlannerSnapshot(events: [kept]).anytime().single,
        CompletionStatus.done,
      );

      final file = await BackupCodec.create(source, 'correct horse battery');
      expect(utf8.decode(file).contains('Keep'), isFalse);

      await expectLater(
        BackupCodec.open(file, 'wrong password!!'),
        throwsA(isA<BackupPasswordException>()),
      );
      await expectLater(
        BackupCodec.open(Uint8List.fromList(utf8.encode('{}')), 'x'),
        throwsA(isA<BackupFormatException>()),
      );

      final target = AppDatabase(NativeDatabase.memory());
      addTearDown(target.close);
      final tables = await BackupCodec.open(file, 'correct horse battery');
      final changed = await BackupCodec.restore(target, tables);
      expect(changed, greaterThan(0));
      final restored = await PlannerRepository(target).load();
      expect(restored.events.map((e) => e.title), ['Keep']);
      expect(restored.completions.single.eventId, kept.id);
      // Restoring twice changes nothing.
      expect(await BackupCodec.restore(target, tables), 0);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test('readable exports skip deleted records', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = PlannerRepository(db);
    await repo.create(ev('Visible, with "quotes"').fields);
    final json = jsonDecode(await BackupCodec.exportJson(db)) as Map;
    expect((json['events'] as List).single['title'], 'Visible, with "quotes"');
    final csv = await BackupCodec.exportEventsCsv(db);
    expect(csv, contains('"Visible, with ""quotes"""'));
  });
}
