import 'dart:async';
import 'dart:ui';

import 'package:collection/collection.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/db/app_database.dart';
import '../core/db/database_opener.dart';
import '../core/device/device_settings.dart';
import '../core/format/formats.dart';
import '../core/modules/app_module.dart';
import '../core/notifications/gateway.dart';
import '../core/notifications/notice.dart';
import '../core/notifications/snoozes.dart';
import '../core/storage/secret_store.dart';
import '../core/time/local_date.dart';
import '../core/time/time_zones.dart';
import '../l10n/app_localizations.dart';
import '../modules/planner/data/planner_repository.dart';
import '../modules/planner/domain/occurrence.dart';
import '../modules/planner/domain/snapshot.dart';
import '../modules/planner/planner_providers.dart';
import '../modules/planner/reminders/planner_notices.dart';
import 'providers.dart';

/// Everything that should be scheduled right now. The app and the
/// background action handler both call this, so they agree exactly.
List<ScheduledNotice> buildNotices({
  required PlannerSnapshot snapshot,
  required List<Snooze> snoozes,
  required List<FeedItem> feedItems,
  required DeviceSettings settings,
  required AppLocalizations l10n,
  required String profile,
  required DateTime now,
}) {
  if (!settings.remindersEnabled) return const [];
  final builder = PlannerNoticeBuilder(
    l10n: l10n,
    profile: profile,
    morningMinute: settings.morningMinute,
    formats: Formats(use24h: settings.use24h),
  );
  return selectNotices(
    digests: settings.digestEnabled ? builder.digests(snapshot, now) : const [],
    reminders: [
      ...builder.reminders(snapshot, now),
      for (final s in snoozes)
        if (s.until.isAfter(now)) builder.snoozed(s),
      ...builder.feedReminders(feedItems, now),
    ],
    now: now,
  );
}

/// Keeps the scheduled notifications in step with the data. Rebuilds a
/// moment after any change, on resume, and when the day turns.
class ReminderCoordinator {
  ReminderCoordinator(this._ref);

  final Ref _ref;
  Timer? _timer;
  List<ScheduledNotice>? _last;
  bool _running = false;
  bool _again = false;
  static const _equality = ListEquality<ScheduledNotice>();

  void schedule({Duration delay = const Duration(milliseconds: 500)}) {
    _timer?.cancel();
    _timer = Timer(delay, _run);
  }

  /// Rebuilds even if nothing seems to have changed, for example after the
  /// app was away and the system may have dropped notifications.
  void refresh() {
    _last = null;
    schedule();
  }

  Future<void> _run() async {
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      if (!_ref.read(plannerLoadedProvider)) return;
      final now = _ref.read(clockProvider)();
      final today = LocalDate.of(now);
      final notices = buildNotices(
        snapshot: _ref.read(plannerSnapshotProvider),
        snoozes: await SnoozeStore(_ref.read(databaseProvider)).load(),
        feedItems: _ref.read(
          feedItemsProvider((today, today.addDays(reminderHorizonDays))),
        ),
        settings: _ref.read(deviceSettingsProvider),
        l10n: _ref.read(appLocalizationsProvider),
        profile: _ref.read(profileIdProvider),
        now: now,
      );
      if (_last != null && _equality.equals(_last, notices)) return;
      final gateway = _ref.read(notificationGatewayProvider);
      if (notices.isEmpty) {
        await gateway.cancelAll();
      } else {
        await gateway.replaceAll(notices, _ref.read(appLocalizationsProvider));
      }
      _last = notices;
    } on Object catch (error, stack) {
      // Data is never at risk here; the next change retries.
      debugPrint('Reminder scheduling failed: $error\n$stack');
    } finally {
      _running = false;
      if (_again) {
        _again = false;
        schedule();
      }
    }
  }

  void dispose() => _timer?.cancel();
}

final _snoozesProvider = StreamProvider<List<Snooze>>(
  (ref) => SnoozeStore(ref.watch(databaseProvider)).watch(),
);

final reminderCoordinatorProvider = Provider<ReminderCoordinator>((ref) {
  final coordinator = ReminderCoordinator(ref);
  void again(Object? _, Object? _) => coordinator.schedule();
  ref.listen(plannerSnapshotProvider, again);
  ref.listen(todayProvider, again);
  ref.listen(_snoozesProvider, again);
  ref.listen(
    deviceSettingsProvider.select(
      (s) => (s.remindersEnabled, s.digestEnabled, s.morningMinute, s.use24h),
    ),
    again,
  );
  ref.onDispose(coordinator.dispose);
  coordinator.schedule();
  return coordinator;
});

/// Applies Done or Snooze from a reminder. Returns true if anything changed.
Future<bool> applyNoticeAction({
  required AppDatabase db,
  required NoticeResponse response,
  required DeviceSettings settings,
  required DateTime now,
  ZoneConverter? convertZone,
}) async {
  final payload = NoticePayload.decode(response.payload);
  final eventId = payload?.eventId;
  if (payload == null ||
      payload.type != NoticePayload.occurrence ||
      eventId == null) {
    return false;
  }
  final repo = PlannerRepository(db, now: () => now);
  final data = await repo.load();
  final snapshot = PlannerSnapshot(
    events: data.events,
    exceptions: data.exceptions,
    completions: data.completions,
    convertZone: convertZone,
  );
  final occurrence = snapshot.find(
    eventId,
    LocalDate.tryParse(payload.instance),
  );
  if (occurrence == null) return false;
  final snoozes = SnoozeStore(db);
  switch (response.actionId) {
    case NoticeActions.done:
      await repo.setStatus(occurrence, CompletionStatus.done);
      await snoozes.removeWhere((s) => s.key == occurrence.key);
      return true;
    case NoticeActions.snoozeHour:
    case NoticeActions.snoozeMorning:
      final until = response.actionId == NoticeActions.snoozeHour
          ? now.add(const Duration(hours: 1))
          : LocalDate.of(now).addDays(1).atMinute(settings.morningMinute);
      await snoozes.add(
        Snooze(
          key: occurrence.key,
          title: occurrence.title,
          until: until,
          payload: payload,
        ),
        now,
      );
      return true;
  }
  return false;
}

/// Runs Done and Snooze when the app is not in the foreground. It opens
/// the profile database itself, applies the action and reschedules.
@pragma('vm:entry-point')
Future<void> notificationBackgroundHandler(
  NotificationResponse response,
) async {
  if (response.actionId == null) return;
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  const secrets = SecureSecretStore();
  final settings = await DeviceSettings.load(secrets);
  final profile =
      NoticePayload.decode(response.payload)?.profile ?? settings.lastProfile;
  if (profile == null) return;
  final db = await openProfileDatabase(
    profile,
    secrets: secrets,
    inBackground: false,
  );
  try {
    await TimeZones.initialize();
    final now = DateTime.now();
    final converter = TimeZones.converter();
    await applyNoticeAction(
      db: db,
      response: NoticeResponse(
        actionId: response.actionId,
        payload: response.payload,
      ),
      settings: settings,
      now: now,
      convertZone: converter,
    );
    final data = await PlannerRepository(db, now: () => now).load();
    final l10n = lookupAppLocalizations(const Locale('en'));
    // Other modules' feed reminders return when the app next opens.
    final notices = buildNotices(
      snapshot: PlannerSnapshot(
        events: data.events,
        exceptions: data.exceptions,
        completions: data.completions,
        convertZone: converter,
      ),
      snoozes: await SnoozeStore(db).load(),
      feedItems: const [],
      settings: settings,
      l10n: l10n,
      profile: profile,
      now: now,
    );
    final gateway = LocalNotificationGateway();
    await gateway.initialize(l10n);
    await gateway.replaceAll(notices, l10n);
  } finally {
    await db.close();
  }
}
