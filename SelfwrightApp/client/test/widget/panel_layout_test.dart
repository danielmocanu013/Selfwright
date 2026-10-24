import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selfwright/app/providers.dart';
import 'package:selfwright/core/device/device_settings.dart';
import 'package:selfwright/modules/planner/ui/timeline_panel.dart';
import 'package:selfwright/modules/planner/ui/todo_panel.dart';

import '../helpers/harness.dart';

DeviceSettings arranged(PanelArrangement arrangement) => DeviceSettings(
  lastProfile: 'guest',
  planner: PlannerLayout(arrangement: arrangement),
);

void main() {
  appTest('side by side fits a narrow phone and keeps its own divider', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      size: const Size(360, 780),
      settings: arranged(PanelArrangement.sideBySide),
    );
    final todo = tester.getRect(find.byType(TodoPanel));
    final timeline = tester.getRect(find.byType(TimelinePanel));
    expect(todo.right, lessThanOrEqualTo(timeline.left));
    expect(todo.top, timeline.top);
    expect(find.byKey(const Key('panel-divider')), findsNothing);

    // The narrow panels use their compact forms.
    Finder inTodo(Finder f) =>
        find.descendant(of: find.byType(TodoPanel), matching: f);
    expect(inTodo(find.text('To-do')), findsNothing);
    expect(find.text('Add a to-do'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is IconButton && w.key == const Key('routines-chip'),
      ),
      findsOneWidget,
    );
    // Widget tests run with a 12-hour clock.
    expect(find.text('9 PM'), findsOneWidget);
    expect(find.text('9:00 PM'), findsNothing);

    await tester.drag(
      find.byKey(const Key('panel-divider-side')),
      const Offset(54, 0),
      touchSlopX: 0,
    );
    await app.settle();
    final layout = app.container.read(deviceSettingsProvider).planner;
    expect(layout.sideDividerFraction, closeTo(0.65, 0.02));
    expect(layout.dividerFraction, const PlannerLayout().dividerFraction);
    expect(
      tester.getRect(find.byType(TodoPanel)).width,
      greaterThan(todo.width),
    );
  });

  appTest('stacked stays stacked in landscape', (tester) async {
    await pumpApp(
      tester,
      size: const Size(915, 412),
      settings: arranged(PanelArrangement.stacked),
    );
    final todo = tester.getRect(find.byType(TodoPanel));
    final timeline = tester.getRect(find.byType(TimelinePanel));
    expect(todo.bottom, lessThanOrEqualTo(timeline.top));
    expect(find.byKey(const Key('panel-divider')), findsOneWidget);
    expect(find.byKey(const Key('panel-divider-side')), findsNothing);
    // Full-width panels keep the full header.
    expect(
      find.descendant(of: find.byType(TodoPanel), matching: find.text('To-do')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(TimelinePanel),
        matching: find.byType(FilterChip),
      ),
      findsOneWidget,
    );
  });

  appTest('the layout is chosen in Settings', (tester) async {
    final app = await pumpApp(tester);
    expect(find.byKey(const Key('panel-divider')), findsOneWidget);

    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();
    final dropdown = find.byKey(const Key('panel-layout'));
    await tester.scrollUntilVisible(dropdown, 200);
    await tester.tap(dropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Side by side').last);
    await app.settle();
    expect(
      app.container.read(deviceSettingsProvider).planner.arrangement,
      PanelArrangement.sideBySide,
    );

    await tester.pageBack();
    await app.settle();
    expect(find.byKey(const Key('panel-divider-side')), findsOneWidget);
    expect(find.byKey(const Key('panel-divider')), findsNothing);
  });
}
