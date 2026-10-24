import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selfwright/app/providers.dart';
import 'package:selfwright/core/device/device_settings.dart';
import 'package:selfwright/modules/planner/domain/event.dart';

import '../helpers/harness.dart';

void main() {
  appTest('first run: welcome, modules and routine land on the Planner', (
    tester,
  ) async {
    final app = await pumpApp(tester, settings: const DeviceSettings());
    expect(find.text('Never forget what matters'), findsOneWidget);

    await tester.tap(find.byKey(const Key('welcome-skip')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('continue-guest')));
    await tester.pumpAndSettle();
    expect(find.text('Choose your modules'), findsOneWidget);
    await tester.tap(find.byKey(const Key('modules-next')));
    await tester.pumpAndSettle();

    expect(find.text('Set up your routine'), findsOneWidget);
    // Sleep and work are suggested; add the gym too.
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('template-gym')),
        matching: find.byType(Switch),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('3 routines'), findsOneWidget);
    await tester.tap(find.byKey(const Key('routine-finish')));
    await app.settle();

    expect(app.container.read(deviceSettingsProvider).lastProfile, 'guest');
    final events = (await tester.runAsync(app.repo.load))!.events;
    expect(events.map((e) => e.title).toSet(), {'Sleep', 'Work', 'Gym'});
    expect(events.every((e) => e is Routine), isTrue);
    expect(events.firstWhere((e) => e.title == 'Gym').checkable, isTrue);
    expect(events.firstWhere((e) => e.title == 'Sleep').checkable, isFalse);
    // Goals was on by default, so the module bar shows.
    expect(find.byKey(const Key('nav-goals')), findsOneWidget);
    // Sunday: no work, but sleep shows on the timeline.
    expect(find.textContaining('Sleep'), findsWidgets);
  });

  appTest('quick add, then swipe right to check it off', (tester) async {
    final app = await pumpApp(tester);
    expect(find.text('Nothing to do. Enjoy the calm.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('quick-add')),
      'Book a haircut',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await app.settle();
    expect(find.text('Anytime'), findsOneWidget);
    expect(find.text('Book a haircut'), findsOneWidget);

    await tester.drag(find.text('Book a haircut'), const Offset(300, 0));
    await app.settle();
    expect(find.text('Checked off'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    final data = (await tester.runAsync(app.repo.load))!;
    expect(data.completions.single.eventId, data.events.single.id);
  });

  appTest('at least one panel always stays on', (tester) async {
    final app = await pumpApp(tester);
    await tester.tap(find.byKey(const Key('toggle-timeline')));
    await app.settle();
    expect(find.byKey(const Key('routines-chip')), findsNothing);
    await tester.tap(find.byKey(const Key('toggle-todo')));
    await app.settle();
    expect(find.text('Keep at least one panel open.'), findsOneWidget);
    expect(find.byKey(const Key('quick-add')), findsOneWidget);
    final layout = app.container.read(deviceSettingsProvider).planner;
    expect(layout.showTimeline, isFalse);
    expect(layout.showTodo, isTrue);
  });
}
