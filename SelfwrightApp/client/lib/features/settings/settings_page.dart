import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/context.dart';
import '../../app/providers.dart';
import '../../core/device/device_settings.dart';
import '../../core/settings/profile_settings.dart';
import '../../modules/planner/domain/event.dart';
import '../../modules/planner/ui/actions.dart';
import '../../modules/planner/ui/creation/pickers.dart';
import '../../modules/planner/ui/labels.dart';
import 'backup_flows.dart';

/// Whether notifications and exact timing are allowed on this phone.
final reminderHealthProvider = FutureProvider.autoDispose<(bool, bool)>((
  ref,
) async {
  final gateway = ref.watch(notificationGatewayProvider);
  return (
    await gateway.notificationsAllowed(),
    await gateway.canScheduleExact(),
  );
});

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = ref.watch(formatsProvider);
    final device = ref.watch(deviceSettingsProvider);
    final profile = ref.watch(profileSettingsProvider);
    final profileRepo = ref.read(profileSettingsRepositoryProvider);
    final deviceNotifier = ref.read(deviceSettingsProvider.notifier);
    final modules = ref.watch(registeredModulesProvider);
    final health = ref.watch(reminderHealthProvider).value;
    final theme = Theme.of(context);

    Widget header(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 4),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          header(l.sectionModules),
          for (final m in modules)
            SwitchListTile(
              key: Key('module-${m.id}'),
              secondary: Icon(m.icon),
              title: Text(m.label(l)),
              subtitle: m.alwaysEnabled ? Text(l.moduleAlwaysOn) : null,
              value: m.alwaysEnabled || profile.enabledModules.contains(m.id),
              onChanged: m.alwaysEnabled
                  ? null
                  : (on) =>
                        profileRepo.set(ProfileSettings.keys.enabledModules, [
                          for (final id in profile.enabledModules)
                            if (id != m.id) id,
                          if (on) m.id,
                        ]),
            ),
          header(l.sectionPlanner),
          ListTile(
            leading: const Icon(Icons.calendar_view_week_outlined),
            title: Text(l.weekStartsOn),
            trailing: DropdownButton<int>(
              value: profile.weekStart,
              underline: const SizedBox.shrink(),
              items: [
                for (final day in const [
                  DateTime.monday,
                  DateTime.sunday,
                  DateTime.saturday,
                ])
                  DropdownMenuItem(value: day, child: Text(f.weekdayName(day))),
              ],
              onChanged: (v) {
                if (v != null) {
                  profileRepo.set(ProfileSettings.keys.weekStart, v);
                }
              },
            ),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.view_agenda_outlined),
            title: Text(l.startWithFullForm),
            subtitle: Text(l.startWithFullFormBody),
            value: profile.startWithFullForm,
            onChanged: (v) =>
                profileRepo.set(ProfileSettings.keys.startWithFullForm, v),
          ),
          ListTile(
            leading: const Icon(Icons.notifications_active_outlined),
            title: Text(l.defaultReminder),
            trailing: DropdownButton<String>(
              value: profile.defaultReminder,
              underline: const SizedBox.shrink(),
              items: [
                DropdownMenuItem(value: 'none', child: Text(l.remindNone)),
                for (final r in const [
                  ReminderOffset.atTime,
                  ReminderOffset.tenMinutes,
                  ReminderOffset.oneHour,
                ])
                  DropdownMenuItem(
                    value: r.encode(),
                    child: Text(reminderText(l, f, r)),
                  ),
              ],
              onChanged: (v) {
                if (v != null) {
                  profileRepo.set(ProfileSettings.keys.defaultReminder, v);
                }
              },
            ),
          ),
          // Per phone: a tablet and a phone can sensibly differ.
          ListTile(
            leading: const Icon(Icons.splitscreen_outlined),
            title: Text(l.panelLayout),
            subtitle: Text(l.panelLayoutBody),
            trailing: DropdownButton<PanelArrangement>(
              key: const Key('panel-layout'),
              value: device.planner.arrangement,
              underline: const SizedBox.shrink(),
              items: [
                for (final (value, label) in [
                  (PanelArrangement.automatic, l.panelLayoutAutomatic),
                  (PanelArrangement.stacked, l.panelLayoutStacked),
                  (PanelArrangement.sideBySide, l.panelLayoutSideBySide),
                ])
                  DropdownMenuItem(value: value, child: Text(label)),
              ],
              onChanged: (v) {
                if (v != null) {
                  deviceNotifier.change(
                    (s) =>
                        s.copyWith(planner: s.planner.copyWith(arrangement: v)),
                  );
                }
              },
            ),
          ),
          header(l.sectionReminders),
          SwitchListTile(
            key: const Key('reminders-toggle'),
            secondary: const Icon(Icons.notifications_outlined),
            title: Text(l.remindersToggle),
            subtitle: Text(l.remindersToggleBody),
            value: device.remindersEnabled,
            onChanged: (v) =>
                deviceNotifier.change((s) => s.copyWith(remindersEnabled: v)),
          ),
          SwitchListTile(
            key: const Key('digest-toggle'),
            secondary: const Icon(Icons.wb_sunny_outlined),
            title: Text(l.digestToggle),
            subtitle: Text(l.digestToggleBody),
            value: device.digestEnabled,
            onChanged: device.remindersEnabled
                ? (v) =>
                      deviceNotifier.change((s) => s.copyWith(digestEnabled: v))
                : null,
          ),
          ListTile(
            leading: const Icon(Icons.alarm_outlined),
            title: Text(l.morningTime),
            subtitle: Text(l.morningTimeBody),
            trailing: Text(
              f.time(device.morningMinute),
              style: theme.textTheme.titleMedium,
            ),
            onTap: () async {
              final picked = await pickTime(context, device.morningMinute);
              if (picked != null) {
                await deviceNotifier.change(
                  (s) => s.copyWith(morningMinute: picked),
                );
              }
            },
          ),
          if (health != null && device.remindersEnabled) ...[
            if (!health.$1)
              ListTile(
                leading: Icon(
                  Icons.notifications_off_outlined,
                  color: theme.colorScheme.error,
                ),
                title: Text(l.notificationsOff),
                trailing: TextButton(
                  onPressed: () async {
                    await ref
                        .read(notificationGatewayProvider)
                        .requestNotifications();
                    ref.invalidate(reminderHealthProvider);
                  },
                  child: Text(l.notificationsFix),
                ),
              )
            else if (defaultTargetPlatform == TargetPlatform.android)
              ListTile(
                leading: Icon(
                  health.$2 ? Icons.alarm_on_outlined : Icons.schedule_outlined,
                  color: health.$2
                      ? theme.colorScheme.primary
                      : theme.colorScheme.error,
                ),
                title: Text(health.$2 ? l.exactOn : l.exactOff),
                subtitle: health.$2 ? null : Text(l.batteryHint),
                trailing: health.$2
                    ? null
                    : TextButton(
                        onPressed: () async {
                          await ref
                              .read(notificationGatewayProvider)
                              .requestExact();
                          ref.invalidate(reminderHealthProvider);
                        },
                        child: Text(l.exactFix),
                      ),
              ),
          ],
          header(l.sectionAppearance),
          ListTile(
            leading: const Icon(Icons.palette_outlined),
            title: Text(l.themeLabel),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: SegmentedButton<AppTheme>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: AppTheme.system,
                    label: Text(l.themeSystem),
                  ),
                  ButtonSegment(
                    value: AppTheme.light,
                    label: Text(l.themeLight),
                  ),
                  ButtonSegment(value: AppTheme.dark, label: Text(l.themeDark)),
                ],
                selected: {device.theme},
                onSelectionChanged: (s) =>
                    deviceNotifier.change((d) => d.copyWith(theme: s.first)),
              ),
            ),
          ),
          header(l.sectionSecurity),
          SwitchListTile(
            key: const Key('app-lock-toggle'),
            secondary: const Icon(Icons.lock_outline),
            title: Text(l.appLockToggle),
            subtitle: Text(l.appLockBody),
            value: device.appLock,
            onChanged: (on) => _setAppLock(context, ref, on),
          ),
          header(l.sectionData),
          ListTile(
            leading: const Icon(Icons.backup_outlined),
            title: Text(l.backupExport),
            subtitle: Text(l.backupExportBody),
            onTap: () => exportBackup(context, containerOf(context)),
          ),
          ListTile(
            leading: const Icon(Icons.settings_backup_restore),
            title: Text(l.backupImport),
            subtitle: Text(l.backupImportBody),
            onTap: () => importBackup(context, containerOf(context)),
          ),
          ListTile(
            leading: const Icon(Icons.data_object),
            title: Text(l.exportJson),
            subtitle: Text(l.exportBody),
            onTap: () =>
                exportReadable(context, containerOf(context), csv: false),
          ),
          ListTile(
            leading: const Icon(Icons.table_view_outlined),
            title: Text(l.exportCsv),
            onTap: () =>
                exportReadable(context, containerOf(context), csv: true),
          ),
          ListTile(
            key: const Key('open-trash'),
            leading: const Icon(Icons.delete_outline),
            title: Text(l.trash),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/settings/trash'),
          ),
          header(l.sectionAbout),
          ListTile(
            leading: const Icon(Icons.shield_outlined),
            title: Text(l.aboutPrivacy),
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: Text(l.licenses),
            onTap: () =>
                showLicensePage(context: context, applicationName: l.appTitle),
          ),
        ],
      ),
    );
  }

  Future<void> _setAppLock(BuildContext context, WidgetRef ref, bool on) async {
    final l = context.l10n;
    final auth = ref.read(authenticatorProvider);
    final messenger = ScaffoldMessenger.of(context);
    if (on && !await auth.isAvailable()) {
      messenger.showSnackBar(SnackBar(content: Text(l.appLockUnavailable)));
      return;
    }
    // Both turning it on and off need the owner of the phone.
    if (!await auth.authenticate(l.unlockReason)) return;
    await ref
        .read(deviceSettingsProvider.notifier)
        .change((s) => s.copyWith(appLock: on));
  }
}
