import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/launch/startup_failed.dart';
import 'app/modules.dart';
import 'app/providers.dart';
import 'core/db/database_opener.dart';
import 'core/device/device_settings.dart';
import 'core/notifications/gateway.dart';
import 'core/storage/secret_store.dart';
import 'core/time/time_zones.dart';
import 'modules/planner/data/planner_repository.dart';

/// Tombstones outlive the 30-day Trash by far, so a phone that was offline
/// for months cannot bring deleted records back.
const tombstoneRetention = Duration(days: 365);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'Manrope',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });

  const secrets = SecureSecretStore();
  try {
    var settings = await DeviceSettings.load(secrets);
    if (settings.installedAt == null) {
      settings = settings.copyWith(installedAt: DateTime.now());
      await settings.save(secrets);
    }
    final profile = settings.lastProfile ?? guestProfile;
    final db = await openProfileDatabase(profile, secrets: secrets);
    // Opening is lazy; this read proves the key and cipher work before any
    // screen relies on them.
    await db.customSelect('SELECT count(*) FROM sqlite_master').get();
    unawaited(
      PlannerRepository(db).forgetExpiredTrash().then(
        (_) => db.purgeTombstones(DateTime.now().subtract(tombstoneRetention)),
      ),
    );
    await TimeZones.initialize();

    runApp(
      ProviderScope(
        // Local data never needs Riverpod's automatic retries.
        retry: (_, _) => null,
        overrides: [
          secretStoreProvider.overrideWithValue(secrets),
          databaseProvider.overrideWithValue(db),
          profileIdProvider.overrideWithValue(profile),
          initialDeviceSettingsProvider.overrideWithValue(settings),
          notificationGatewayProvider.overrideWithValue(
            LocalNotificationGateway(),
          ),
          registeredModulesProvider.overrideWithValue(appModules),
        ],
        child: const SelfwrightApp(),
      ),
    );
  } on Object catch (error, stack) {
    debugPrint('Startup failed: $error\n$stack');
    runApp(const StartupFailedApp());
  }
}
