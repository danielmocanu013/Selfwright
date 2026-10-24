import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'context.dart';
import 'providers.dart';
import 'reminders.dart';

/// Asks for notification permission the first time a reminder is created,
/// when the reason is obvious, then offers exact timing on Android.
Future<void> ensureReminderPermissions(
  BuildContext context,
  ProviderContainer ref,
) async {
  final gateway = ref.read(notificationGatewayProvider);
  final settings = ref.read(deviceSettingsProvider.notifier);
  final messenger = ScaffoldMessenger.maybeOf(context);
  final l = context.l10n;
  var allowed = await gateway.notificationsAllowed();
  if (!allowed && !ref.read(deviceSettingsProvider).notificationsAsked) {
    allowed = await gateway.requestNotifications();
    await settings.change((s) => s.copyWith(notificationsAsked: true));
  }
  if (!allowed) {
    messenger?.showSnackBar(
      SnackBar(content: Text(l.notificationsDeniedSnack)),
    );
    return;
  }
  if (defaultTargetPlatform == TargetPlatform.android &&
      !ref.read(deviceSettingsProvider).exactAlarmAsked &&
      !await gateway.canScheduleExact() &&
      context.mounted) {
    await settings.change((s) => s.copyWith(exactAlarmAsked: true));
    if (!context.mounted) return;
    final allow = await showExactAlarmExplainer(context);
    if (allow) await gateway.requestExact();
  }
  ref.read(reminderCoordinatorProvider).refresh();
}

Future<bool> showExactAlarmExplainer(BuildContext context) async {
  final l = context.l10n;
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.alarm_on_outlined),
      title: Text(l.exactExplainTitle),
      content: Text(l.exactExplainBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l.exactExplainLater),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l.exactExplainAllow),
        ),
      ],
    ),
  );
  return result ?? false;
}
