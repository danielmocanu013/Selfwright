import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selfwright/modules/planner/data/planner_repository.dart';
import 'package:selfwright/modules/planner/domain/event.dart';

import '../helpers/harness.dart';
import '../planner/fixtures.dart';

void main() {
  appTest('reminder chips on the review card toggle and save', (tester) async {
    final app = await pumpApp(
      tester,
      seed: (db) => PlannerRepository(db).create(
        ev(
          'Call the dentist',
          id: 'dentist',
          date: d(2026, 10, 18),
          at: hm(9),
          duration: 30,
        ).fields,
      ),
    );
    final block = find.byKey(const Key('block-dentist@'));
    await tester.ensureVisible(block);
    await tester.tap(block);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sheet-edit')));
    await tester.pumpAndSettle();

    final chip = find.widgetWithText(FilterChip, 'At the time');
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(chip).selected, isFalse);
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(chip).selected, isTrue);

    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await app.settle();
    final saved = (await tester.runAsync(app.repo.load))!.events.single;
    expect(saved.fields.reminders, [ReminderOffset.atTime]);
  });

  appTest('custom reminders are added from the picker and saved', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      seed: (db) => PlannerRepository(db).create(
        ev(
          'Flight',
          id: 'flight',
          date: d(2026, 10, 18),
          at: hm(15),
          duration: 120,
        ).fields,
      ),
    );
    final block = find.byKey(const Key('block-flight@'));
    await tester.ensureVisible(block);
    await tester.tap(block);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sheet-edit')));
    await tester.pumpAndSettle();

    Future<void> openPicker() async {
      final custom = find.byKey(const Key('reminder-custom'));
      await tester.ensureVisible(custom);
      await tester.pumpAndSettle();
      await tester.tap(custom);
      await tester.pumpAndSettle();
    }

    // A span before the start.
    await openPicker();
    await tester.enterText(find.byKey(const Key('custom-amount')), '25');
    await tester.pump();
    expect(find.text('25 min before'), findsOneWidget);
    await tester.tap(find.text('hours'));
    await tester.pump();
    expect(
      tester.widget<Text>(find.byKey(const Key('custom-preview'))).data,
      '25 h before',
    );
    await tester.tap(find.text('minutes'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('custom-reminder-add')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reminder-25')), findsOneWidget);

    // A day and time: three days before at the default 8 PM.
    await openPicker();
    await tester.tap(find.text('At a time'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('custom-days-before')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('custom-days-plus')));
    await tester.pumpAndSettle();
    // Widget tests run with a 12-hour clock.
    expect(find.text('3 days before at 8:00 PM'), findsOneWidget);
    await tester.tap(find.byKey(const Key('custom-reminder-add')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reminder-d3@1200')), findsOneWidget);

    // Too far ahead cannot be added.
    await openPicker();
    await tester.enterText(find.byKey(const Key('custom-amount')), '31');
    await tester.pump();
    await tester.tap(find.text('days'));
    await tester.pump();
    expect(find.text('Choose up to 30 days ahead.'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('custom-reminder-add')))
          .onPressed,
      isNull,
    );
    await tester.tapAt(const Offset(200, 40));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await app.settle();
    final saved = (await tester.runAsync(app.repo.load))!.events.single;
    expect(saved.fields.reminders, const [
      ReminderOffset.before(25),
      ReminderOffset.dayAt(daysBefore: 3, at: 20 * 60),
    ]);
    // The 25-minute one fires today at 14:35; three days before has
    // already passed.
    expect(
      app.gateway.scheduled.where((n) => n.title == 'Flight').map((n) => n.at),
      [DateTime(2026, 10, 18, 14, 35)],
    );
  });
}
