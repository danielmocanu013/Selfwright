import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:selfwright/main.dart' as app;

/// Runs the real app on a device: encrypted database, secure storage and
/// local notifications. Works on a fresh install and on one in use.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  testWidgets('launch, finish the first run, quick add and check off', (
    tester,
  ) async {
    await app.main();
    await settle(tester);

    if (find.byKey(const Key('welcome-skip')).evaluate().isNotEmpty) {
      await tester.tap(find.byKey(const Key('welcome-skip')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('continue-guest')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('modules-next')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('routine-skip')));
      await settle(tester);
    }
    expect(find.byKey(const Key('add-plan')), findsOneWidget);

    // Today's list, in case another day was selected.
    final today = find.byKey(const Key('today-button'));
    if (today.evaluate().isNotEmpty) {
      await tester.tap(today);
      await settle(tester);
    }
    final title = 'Smoke check ${DateTime.now().millisecondsSinceEpoch}';
    await tester.enterText(find.byKey(const Key('quick-add')), title);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);
    // The To-do panel may be short; scroll it to the new item.
    await tester.scrollUntilVisible(
      find.text(title),
      120,
      scrollable: find
          .ancestor(
            of: find.byKey(const Key('quick-add')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text(title), findsOneWidget);

    await tester.drag(find.text(title), const Offset(400, 0));
    await settle(tester);
    expect(find.text('Checked off'), findsOneWidget);
  });
}
