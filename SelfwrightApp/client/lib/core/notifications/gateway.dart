import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../l10n/app_localizations.dart';
import '../time/time_zones.dart';
import 'notice.dart';

/// Action ids on reminder notifications.
abstract final class NoticeActions {
  static const done = 'done';
  static const snoozeHour = 'snooze_hour';
  static const snoozeMorning = 'snooze_morning';
}

/// A tap on a notification or one of its buttons.
class NoticeResponse {
  const NoticeResponse({this.actionId, this.payload});

  /// Null for a tap on the notification itself.
  final String? actionId;
  final String? payload;
}

/// The system's local notifications, behind an interface so tests and the
/// background action handler can share the scheduling code.
abstract interface class NotificationGateway {
  Future<void> initialize(
    AppLocalizations l10n, {
    void Function(NoticeResponse)? onResponse,
    DidReceiveBackgroundNotificationResponseCallback? onBackgroundResponse,
  });

  /// The notification that launched the app, if any.
  Future<NoticeResponse?> launchResponse();

  Future<bool> notificationsAllowed();
  Future<bool> requestNotifications();

  /// Android only; true elsewhere.
  Future<bool> canScheduleExact();
  Future<void> requestExact();

  /// Replaces every pending notification with [notices].
  Future<void> replaceAll(List<ScheduledNotice> notices, AppLocalizations l10n);
  Future<void> cancelAll();
}

class LocalNotificationGateway implements NotificationGateway {
  LocalNotificationGateway();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _reminderChannel = 'reminders';
  static const _digestChannel = 'digest';
  static const _reminderCategory = 'reminder';

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  @override
  Future<void> initialize(
    AppLocalizations l10n, {
    void Function(NoticeResponse)? onResponse,
    DidReceiveBackgroundNotificationResponseCallback? onBackgroundResponse,
  }) async {
    if (_ready) return;
    await TimeZones.initialize();
    await _plugin.initialize(
      settings: InitializationSettings(
        android: const AndroidInitializationSettings('ic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
          notificationCategories: [
            DarwinNotificationCategory(
              _reminderCategory,
              actions: [
                DarwinNotificationAction.plain(
                  NoticeActions.done,
                  l10n.notifActionDone,
                ),
                DarwinNotificationAction.plain(
                  NoticeActions.snoozeHour,
                  l10n.notifActionSnoozeHour,
                ),
                DarwinNotificationAction.plain(
                  NoticeActions.snoozeMorning,
                  l10n.notifActionSnoozeMorning,
                ),
              ],
            ),
          ],
        ),
      ),
      onDidReceiveNotificationResponse: onResponse == null
          ? null
          : (r) => onResponse(
              NoticeResponse(actionId: r.actionId, payload: r.payload),
            ),
      onDidReceiveBackgroundNotificationResponse: onBackgroundResponse,
    );
    final android = _android;
    if (android != null) {
      await android.createNotificationChannel(
        AndroidNotificationChannel(
          _reminderChannel,
          l10n.notifChannelReminders,
          description: l10n.notifChannelRemindersBody,
          importance: Importance.high,
        ),
      );
      await android.createNotificationChannel(
        AndroidNotificationChannel(
          _digestChannel,
          l10n.notifChannelDigest,
          description: l10n.notifChannelDigestBody,
        ),
      );
    }
    _ready = true;
  }

  @override
  Future<NoticeResponse?> launchResponse() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    final response = details?.notificationResponse;
    if (details?.didNotificationLaunchApp != true || response == null) {
      return null;
    }
    return NoticeResponse(
      actionId: response.actionId,
      payload: response.payload,
    );
  }

  @override
  Future<bool> notificationsAllowed() async {
    if (Platform.isAndroid) {
      return await _android?.areNotificationsEnabled() ?? false;
    }
    if (Platform.isIOS) {
      final options = await _ios?.checkPermissions();
      return options?.isEnabled ?? false;
    }
    return false;
  }

  @override
  Future<bool> requestNotifications() async {
    if (Platform.isAndroid) {
      return await _android?.requestNotificationsPermission() ?? false;
    }
    if (Platform.isIOS) {
      return await _ios?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    return false;
  }

  @override
  Future<bool> canScheduleExact() async {
    if (!Platform.isAndroid) return true;
    return await _android?.canScheduleExactNotifications() ?? false;
  }

  @override
  Future<void> requestExact() async {
    if (Platform.isAndroid) await _android?.requestExactAlarmsPermission();
  }

  @override
  Future<void> cancelAll() => _plugin.cancelAllPendingNotifications();

  @override
  Future<void> replaceAll(
    List<ScheduledNotice> notices,
    AppLocalizations l10n,
  ) async {
    await _plugin.cancelAllPendingNotifications();
    final mode = await canScheduleExact()
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    final reminderActions = [
      AndroidNotificationAction(NoticeActions.done, l10n.notifActionDone),
      AndroidNotificationAction(
        NoticeActions.snoozeHour,
        l10n.notifActionSnoozeHour,
      ),
      AndroidNotificationAction(
        NoticeActions.snoozeMorning,
        l10n.notifActionSnoozeMorning,
      ),
    ];
    for (var i = 0; i < notices.length; i++) {
      final notice = notices[i];
      final details = notice.actionable
          ? NotificationDetails(
              android: AndroidNotificationDetails(
                _reminderChannel,
                l10n.notifChannelReminders,
                channelDescription: l10n.notifChannelRemindersBody,
                importance: Importance.high,
                priority: Priority.high,
                category: AndroidNotificationCategory.reminder,
                actions: reminderActions,
              ),
              iOS: const DarwinNotificationDetails(
                categoryIdentifier: _reminderCategory,
              ),
            )
          : NotificationDetails(
              android: AndroidNotificationDetails(
                _digestChannel,
                l10n.notifChannelDigest,
                channelDescription: l10n.notifChannelDigestBody,
                styleInformation: BigTextStyleInformation(notice.body),
              ),
              iOS: const DarwinNotificationDetails(),
            );
      await _plugin.zonedSchedule(
        id: i + 1,
        title: notice.title,
        body: notice.body,
        scheduledDate: TimeZones.toLocalZoned(notice.at),
        notificationDetails: details,
        androidScheduleMode: mode,
        payload: notice.payload.encode(),
      );
    }
  }
}

/// Records what would be scheduled. Used in tests and on platforms without
/// local notifications.
class RecordingNotificationGateway implements NotificationGateway {
  RecordingNotificationGateway({this.allowed = true, this.exact = true});

  bool allowed;
  bool exact;
  bool exactRequested = false;
  List<ScheduledNotice> scheduled = const [];
  int replaceCalls = 0;

  @override
  Future<void> initialize(
    AppLocalizations l10n, {
    void Function(NoticeResponse)? onResponse,
    DidReceiveBackgroundNotificationResponseCallback? onBackgroundResponse,
  }) async {}

  @override
  Future<NoticeResponse?> launchResponse() async => null;

  @override
  Future<bool> notificationsAllowed() async => allowed;

  @override
  Future<bool> requestNotifications() async => allowed;

  @override
  Future<bool> canScheduleExact() async => exact;

  @override
  Future<void> requestExact() async => exactRequested = true;

  @override
  Future<void> replaceAll(
    List<ScheduledNotice> notices,
    AppLocalizations l10n,
  ) async {
    replaceCalls++;
    scheduled = List.unmodifiable(notices);
  }

  @override
  Future<void> cancelAll() async => scheduled = const [];
}
