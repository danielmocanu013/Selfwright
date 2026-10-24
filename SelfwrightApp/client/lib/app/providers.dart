import 'dart:async';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/db/app_database.dart';
import '../core/db/database_opener.dart';
import '../core/device/device_settings.dart';
import '../core/format/formats.dart';
import '../core/modules/app_module.dart';
import '../core/notifications/gateway.dart';
import '../core/security/app_lock.dart';
import '../core/settings/profile_settings.dart';
import '../core/storage/secret_store.dart';
import '../core/time/local_date.dart';
import '../core/time/time_zones.dart';
import '../core/time/zone_converter.dart';
import '../l10n/app_localizations.dart';

// ---------------------------------------------------------------------------
// Overridden at startup and in tests.
// ---------------------------------------------------------------------------

final secretStoreProvider = Provider<SecretStore>(
  (ref) => throw UnimplementedError('Provide a SecretStore at startup.'),
);

/// The open, encrypted database of the active profile.
final databaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError('Open the database before runApp.'),
);

final profileIdProvider = Provider<String>((ref) => guestProfile);

final initialDeviceSettingsProvider = Provider<DeviceSettings>(
  (ref) => const DeviceSettings(),
);

final notificationGatewayProvider = Provider<NotificationGateway>(
  (ref) => RecordingNotificationGateway(),
);

final authenticatorProvider = Provider<AppLockAuthenticator>(
  (ref) => DeviceAuthenticator(),
);

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// False in tests, which advance time by hand.
final liveClockProvider = Provider<bool>((ref) => true);

final zoneConverterProvider = Provider<ZoneConverter?>(
  (ref) => TimeZones.converter(),
);

/// The registered modules, in module-bar order.
final registeredModulesProvider = Provider<List<AppModule>>(
  (ref) => throw UnimplementedError('Register modules at startup.'),
);

// ---------------------------------------------------------------------------
// Time
// ---------------------------------------------------------------------------

/// The current time, refreshed every minute and on resume.
class NowNotifier extends Notifier<DateTime> {
  Timer? _timer;

  @override
  DateTime build() {
    final clock = ref.watch(clockProvider);
    if (ref.watch(liveClockProvider)) {
      _schedule(clock);
      ref.onDispose(() => _timer?.cancel());
    }
    return clock();
  }

  void _schedule(DateTime Function() clock) {
    _timer?.cancel();
    final now = clock();
    final next = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute + 1,
    );
    _timer = Timer(next.difference(now), () {
      state = clock();
      _schedule(clock);
    });
  }

  void refresh() => state = ref.read(clockProvider)();
}

final nowProvider = NotifierProvider<NowNotifier, DateTime>(NowNotifier.new);

/// Changes once a day, so day-level views rebuild only when the date does.
final todayProvider = Provider<LocalDate>(
  (ref) => LocalDate.of(ref.watch(nowProvider)),
);

// ---------------------------------------------------------------------------
// Settings
// ---------------------------------------------------------------------------

class DeviceSettingsController extends Notifier<DeviceSettings> {
  @override
  DeviceSettings build() => ref.read(initialDeviceSettingsProvider);

  Future<void> change(DeviceSettings Function(DeviceSettings) update) async {
    final next = update(state);
    if (next == state) return;
    state = next;
    await next.save(ref.read(secretStoreProvider));
  }
}

final deviceSettingsProvider =
    NotifierProvider<DeviceSettingsController, DeviceSettings>(
      DeviceSettingsController.new,
    );

final profileSettingsRepositoryProvider = Provider(
  (ref) => ProfileSettingsRepository(ref.watch(databaseProvider)),
);

final _profileSettingsStream = StreamProvider<ProfileSettings>(
  (ref) => ref.watch(profileSettingsRepositoryProvider).watch(),
);

final profileSettingsProvider = Provider<ProfileSettings>(
  (ref) => ref.watch(_profileSettingsStream).value ?? const ProfileSettings(),
);

final profileSettingsLoadedProvider = Provider<bool>(
  (ref) => ref.watch(_profileSettingsStream).hasValue,
);

final formatsProvider = Provider<Formats>(
  (ref) => Formats(
    use24h: ref.watch(deviceSettingsProvider.select((s) => s.use24h)),
  ),
);

/// Strings for code that runs without a widget, such as notifications.
final appLocalizationsProvider = Provider<AppLocalizations>(
  (ref) => lookupAppLocalizations(const Locale('en')),
);

// ---------------------------------------------------------------------------
// Modules
// ---------------------------------------------------------------------------

final enabledModulesProvider = Provider<List<AppModule>>((ref) {
  final enabled = ref.watch(
    profileSettingsProvider.select((s) => s.enabledModules),
  );
  return [
    for (final m in ref.watch(registeredModulesProvider))
      if (m.alwaysEnabled || enabled.contains(m.id)) m,
  ];
});

/// Feed items every enabled module publishes into the Planner.
final feedItemsProvider =
    Provider.family<List<FeedItem>, (LocalDate, LocalDate)>((ref, range) {
      return [
        for (final module in ref.watch(enabledModulesProvider))
          for (final feed in module.plannerFeeds())
            ...feed.items(ref, range.$1, range.$2),
      ];
    });

PlannerFeed? feedFor(List<AppModule> modules, String moduleId) {
  for (final m in modules) {
    for (final f in m.plannerFeeds()) {
      if (f.moduleId == moduleId) return f;
    }
  }
  return null;
}
