// Opens the main screens under every style. An overflow or a missing theme
// fails the test.
//
// To get pictures of them, set STYLE_PREVIEWS to a folder:
//   STYLE_PREVIEWS=tmp/styles flutter test test/styles/styles_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selfwright/app/style.dart';
import 'package:selfwright/core/db/app_database.dart';
import 'package:selfwright/core/device/device_settings.dart';
import 'package:selfwright/core/recurrence/repeat_rule.dart';
import 'package:selfwright/core/settings/profile_settings.dart';
import 'package:selfwright/modules/planner/data/planner_repository.dart';
import 'package:selfwright/modules/planner/domain/event.dart';
import 'package:selfwright/modules/planner/domain/occurrence.dart';
import 'package:selfwright/modules/planner/domain/snapshot.dart';
import 'package:selfwright/modules/planner/ui/creation/guided_flow.dart';
import 'package:selfwright/modules/planner/ui/creation/review_card.dart';
import 'package:selfwright/modules/planner/ui/widgets.dart';

import '../../styles/amber/fonts.g.dart' as amber;
import '../../styles/amber/style.dart';
import '../../styles/aurora/fonts.g.dart' as aurora;
import '../../styles/aurora/style.dart';
import '../../styles/ink/fonts.g.dart' as ink;
import '../../styles/ink/style.dart';
import '../../styles/pop/fonts.g.dart' as pop;
import '../../styles/pop/style.dart';
import '../../styles/shared/kit.dart';
import '../helpers/harness.dart';
import '../planner/fixtures.dart';

/// Wednesday 4 November 2026, mid-morning.
final _now = DateTime(2026, 11, 4, 10, 30);

/// A phone like the one this is used on, the narrowest the styles must fit.
const _phone = Size(360, 780);

/// The harness's usual screen.
const _large = Size(412, 915);

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.sublistView(bytes)));
  await loader.load();
}

/// Tests draw text in a placeholder font unless given the real ones.
Future<void> _loadAppFonts() async {
  await _loadFont('Manrope', 'assets/fonts/Manrope.ttf');
  final flutter = Platform.environment['FLUTTER_ROOT']!;
  await _loadFont(
    'MaterialIcons',
    '$flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
}

Future<void> _seed(AppDatabase db) async {
  final repo = PlannerRepository(db);
  final today = d(2026, 11, 4);
  final monday = d(2026, 11, 2);
  await repo.create(
    ev(
      'Sleep',
      id: 'sleep',
      date: d(2026, 10, 26),
      at: hm(23),
      duration: 8 * 60,
      repeat: RepeatRule.daily(),
      intent: EventIntent.attend,
    ).fields,
  );
  await repo.create(
    ev(
      'Work',
      id: 'work',
      date: d(2026, 10, 26),
      at: hm(13),
      duration: 4 * 60,
      repeat: RepeatRule.weekdays(),
      intent: EventIntent.attend,
    ).fields,
  );
  final gym = await repo.create(
    ev(
      'Gym',
      id: 'gym',
      date: d(2026, 10, 26),
      at: hm(18),
      duration: 90,
      repeat: RepeatRule.daily(),
    ).fields,
  );
  await repo.create(
    ev(
      'Dentist',
      date: today,
      at: hm(11),
      duration: 60,
      importance: Importance.high,
      intent: EventIntent.attend,
    ).fields,
  );
  await repo.create(ev('Call the bank', date: d(2026, 11, 2)).fields);
  await repo.create(ev('Buy groceries', date: today).fields);
  await repo.create(
    ev(
      'Renew ID card',
      deadline: d(2026, 11, 6),
      importance: Importance.high,
    ).fields,
  );
  await repo.create(ev('Reparație mașină').fields);
  final snapshot = PlannerSnapshot(events: [gym]);
  for (final day in [monday, monday.addDays(1)]) {
    await repo.setStatus(snapshot.on(day).single, CompletionStatus.done);
  }
  await ProfileSettingsRepository(db)
      .set(ProfileSettings.keys.enabledModules, ['goals']);
}

/// Side by side, as on a phone set up that way.
final _settings = onboarded.copyWith(
  planner: const PlannerLayout(arrangement: PanelArrangement.sideBySide),
);

/// The calendar grows through in-between heights that briefly don't fit. Only
/// the height it settles on matters.
Future<void> _toggleCalendar(
  WidgetTester tester,
  String label, {
  Duration? stopAt,
  Future<void> Function()? atStop,
}) async {
  final report = FlutterError.onError;
  FlutterError.onError = (details) {
    if (!details.exceptionAsString().contains('overflowed')) report!(details);
  };
  // A style's own buttons are keyed; the default's are found by their words.
  final styled = find.byKey(Key('range-${label.toLowerCase()}'));
  await tester.tap(
    styled.evaluate().isNotEmpty ? styled : find.text(label).first,
  );
  if (stopAt != null) {
    await tester.pump();
    await tester.pump(stopAt);
    await atStop!();
  }
  await tester.pumpAndSettle();
  FlutterError.onError = report;
}

/// Pops the page on top, for pages that show no back button we can rely on.
void _closePage(WidgetTester tester, Finder page) =>
    Navigator.of(tester.element(page), rootNavigator: true).pop();

Future<void> _capture(WidgetTester tester, String style, String name) async {
  final folder = Platform.environment['STYLE_PREVIEWS'];
  if (folder == null) return;
  var render = tester.renderObject(find.byType(MaterialApp).first);
  while (!render.isRepaintBoundary) {
    render = render.parent!;
  }
  final layer = render.debugLayer! as OffsetLayer;
  await tester.runAsync(() async {
    final image = await layer.toImage(render.paintBounds);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$folder/$style/$name.png')..createSync(recursive: true);
    file.writeAsBytesSync(png!.buffer.asUint8List());
    image.dispose();
  });
}

/// Walks the main screens, keeping pictures of each.
Future<void> _walk(WidgetTester tester, String style, Size size) async {
  final app = await pumpApp(
    tester,
    now: _now,
    seed: _seed,
    settings: _settings,
    size: size,
  );
  Future<void> shot(String name) => _capture(tester, style, name);

  await shot('01-planner');

  await _toggleCalendar(tester, 'Month');
  await shot('02-month');
  await _toggleCalendar(tester, 'Week');

  await tester.ensureVisible(find.text('Renew ID card'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Renew ID card'));
  await tester.pumpAndSettle();
  await shot('03-sheet');
  await tester.tap(find.byKey(const Key('sheet-edit')));
  await tester.pumpAndSettle();
  await shot('04-review');
  _closePage(tester, find.byType(ReviewCardPage));
  await tester.pumpAndSettle();

  await tester.tap(find.byKey(const Key('add-plan')));
  await tester.pumpAndSettle();
  await shot('05-guided');
  _closePage(tester, find.byType(GuidedCreationPage));
  await tester.pumpAndSettle();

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
  await tester.tap(find.byKey(const Key('goal-aim-minus')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('goal-aim-minus')));
  await tester.pumpAndSettle();
  await shot('06-aim');
  await tester.tap(find.byKey(const Key('goal-next')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('goal-save')));
  await app.settle();
  await shot('07-goals');
  await tester.tap(find.text('2 of 7 this week'));
  await tester.pumpAndSettle();
  await shot('08-goal-detail');
  await tester.tap(find.text('Month'));
  await tester.pumpAndSettle();
  Navigator.of(tester.element(find.text('Month')), rootNavigator: true).pop();
  await tester.pumpAndSettle();

  await tester.tap(find.byKey(const Key('nav-planner')));
  await app.settle();
  await shot('09-planner-with-goal');

  await tester.ensureVisible(find.byType(CheckToggle).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byType(CheckToggle).first);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await shot('10-undo');
  await tester.pump(const Duration(seconds: 6));
  await app.settle();

  await tester.tap(find.byKey(const Key('open-settings')));
  await tester.pumpAndSettle();
  await shot('11-settings');
  Navigator.of(
    tester.element(find.byType(Scaffold).last),
    rootNavigator: true,
  ).pop();
  await tester.pumpAndSettle();

  await tester.ensureVisible(find.text('Renew ID card'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Renew ID card'));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('sheet-edit')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Deadline'));
  await tester.pumpAndSettle();
  await shot('12-date-picker');
  await tester.tap(find.text('Cancel'));
  await tester.pumpAndSettle();

  final page = tester.element(find.byType(ReviewCardPage));
  final picking = showTimePicker(
    context: page,
    initialTime: const TimeOfDay(hour: 18, minute: 0),
  );
  await tester.pumpAndSettle();
  await shot('13-time-picker');
  await tester.tap(find.text('Cancel'));
  await tester.pumpAndSettle();
  await tester.runAsync(() => picking);
  _closePage(tester, find.byType(ReviewCardPage));
  await tester.pumpAndSettle();
}

/// Stops partway through each transition, to see it in motion, and checks
/// that the range and panel buttons do their job in every style.
Future<void> _motion(WidgetTester tester, String style, Size size) async {
  final app = await pumpApp(
    tester,
    now: _now,
    seed: _seed,
    settings: _settings,
    size: size,
  );
  Future<void> partway(String name, Finder target, int ms) async {
    await tester.tap(target);
    await tester.pump();
    await tester.pump(Duration(milliseconds: ms));
    await _capture(tester, style, name);
    await tester.pumpAndSettle();
  }

  await partway('20-page', find.byKey(const Key('open-settings')), 130);
  Navigator.of(
    tester.element(find.byType(Scaffold).last),
    rootNavigator: true,
  ).pop();
  await tester.pumpAndSettle();

  await partway('21-sheet', find.text('Buy groceries'), 130);
  Navigator.of(
    tester.element(find.byKey(const Key('sheet-edit'))),
    rootNavigator: true,
  ).pop();
  await tester.pumpAndSettle();

  await partway('22-tab', find.byKey(const Key('nav-goals')), 90);
  await tester.tap(find.byKey(const Key('nav-planner')));
  await app.settle();

  await _toggleCalendar(
    tester,
    'Month',
    stopAt: const Duration(milliseconds: 90),
    atStop: () => _capture(tester, style, '23-calendar'),
  );
  expect(find.byKey(const Key('day-2026-11-30')), findsOneWidget);
  await _toggleCalendar(tester, 'Week');
  expect(find.byKey(const Key('day-2026-11-30')), findsNothing);

  await partway('24-day', find.byKey(const Key('day-2026-11-05')), 70);
  await tester.tap(find.byKey(const Key('day-2026-11-04')));
  await tester.pumpAndSettle();

  // Each panel can be hidden, but not both.
  await tester.tap(find.byKey(const Key('toggle-todo')));
  await tester.pumpAndSettle();
  expect(find.text('Buy groceries'), findsNothing);
  await _capture(tester, style, '25-timeline-only');
  await tester.tap(find.byKey(const Key('toggle-timeline')));
  await tester.pumpAndSettle();
  expect(find.text('Keep at least one panel open.'), findsOneWidget);
  await tester.tap(find.byKey(const Key('toggle-todo')));
  await tester.tap(find.byKey(const Key('toggle-timeline')));
  await tester.pump(const Duration(seconds: 6));
  await tester.pumpAndSettle();
  expect(find.text('Buy groceries'), findsOneWidget);
  expect(find.byKey(const Key('timeline-grid')), findsNothing);
  await _capture(tester, style, '26-todo-only');
  await tester.tap(find.byKey(const Key('toggle-timeline')));
  await tester.pumpAndSettle();
}

/// The first run, which everyone sees once.
Future<void> _firstRun(WidgetTester tester, String style, Size size) async {
  await pumpApp(
    tester,
    now: _now,
    settings: const DeviceSettings(),
    size: size,
  );
  await _capture(tester, style, '14-welcome');
}

void main() {
  setUpAll(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    await _loadAppFonts();
    for (final fonts in [amber.fonts, aurora.fonts, ink.fonts, pop.fonts]) {
      await loadStyleFonts(fonts);
    }
  });

  final styles = {
    'default': defaultStyle,
    'amber': amberStyle,
    'aurora': auroraStyle,
    'ink': inkStyle,
    'pop': popStyle,
  };
  for (final MapEntry(key: name, value: style) in styles.entries) {
    final size = name == 'default' ? _large : _phone;
    appTest('$name opens every main screen', (tester) async {
      activeStyle = style;
      addTearDown(() => activeStyle = defaultStyle);
      await _walk(tester, name, size);
    });
    appTest('$name opens the first run', (tester) async {
      activeStyle = style;
      addTearDown(() => activeStyle = defaultStyle);
      await _firstRun(tester, name, size);
    });
    appTest('$name moves, and its buttons work', (tester) async {
      activeStyle = style;
      addTearDown(() => activeStyle = defaultStyle);
      await _motion(tester, name, size);
    });
  }
}
