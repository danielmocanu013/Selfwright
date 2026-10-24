import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selfwright/app/app.dart';
import 'package:selfwright/app/modules.dart';
import 'package:selfwright/app/providers.dart';
import 'package:selfwright/core/db/app_database.dart';
import 'package:selfwright/core/device/device_settings.dart';
import 'package:selfwright/core/notifications/gateway.dart';
import 'package:selfwright/core/security/app_lock.dart';
import 'package:selfwright/core/storage/secret_store.dart';
import 'package:selfwright/modules/planner/data/planner_repository.dart';

/// Device settings for someone who already finished the first run.
const onboarded = DeviceSettings(lastProfile: 'guest');

class TestApp {
  TestApp(this.tester, this.db, this.gateway, this.auth, this.secrets);

  final WidgetTester tester;
  final AppDatabase db;
  final RecordingNotificationGateway gateway;
  final FakeAuthenticator auth;
  final MemorySecretStore secrets;

  PlannerRepository get repo => PlannerRepository(db, now: () => testNow);

  ProviderContainer get container =>
      ProviderScope.containerOf(tester.element(find.byType(SelfwrightApp)));

  /// Lets database streams, debounced reminder scheduling and animations
  /// settle.
  Future<void> settle() async {
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 700));
    }
    await tester.pumpAndSettle();
  }
}

/// Sunday 18 October 2026, 08:00.
DateTime testNow = DateTime(2026, 10, 18, 8);

Future<TestApp> pumpApp(
  WidgetTester tester, {
  DeviceSettings settings = onboarded,
  DateTime? now,
  Size size = const Size(412, 915),
  Future<void> Function(AppDatabase db)? seed,
  FakeAuthenticator? authenticator,
}) async {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  testNow = now ?? DateTime(2026, 10, 18, 8);
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final db = AppDatabase(NativeDatabase.memory(), now: () => testNow);
  final gateway = RecordingNotificationGateway();
  final auth = authenticator ?? FakeAuthenticator();
  final secrets = MemorySecretStore();
  if (seed != null) await tester.runAsync(() => seed(db));

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        secretStoreProvider.overrideWithValue(secrets),
        databaseProvider.overrideWithValue(db),
        initialDeviceSettingsProvider.overrideWithValue(settings),
        notificationGatewayProvider.overrideWithValue(gateway),
        authenticatorProvider.overrideWithValue(auth),
        clockProvider.overrideWithValue(() => testNow),
        liveClockProvider.overrideWithValue(false),
        zoneConverterProvider.overrideWithValue(null),
        registeredModulesProvider.overrideWithValue(appModules),
      ],
      child: const SelfwrightApp(),
    ),
  );
  final app = TestApp(tester, db, gateway, auth, secrets);
  await app.settle();
  addTearDown(db.close);
  return app;
}

/// A widget test of the whole app. The app is unmounted inside the test,
/// so database streams close their timers before the test framework checks
/// that none are pending.
void appTest(
  String description,
  Future<void> Function(WidgetTester tester) body, {
  bool skip = false,
}) {
  testWidgets(
    description,
    (tester) async {
      try {
        await body(tester);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 1));
      }
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
