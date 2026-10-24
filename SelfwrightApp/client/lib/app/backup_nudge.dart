import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/db/database_opener.dart';
import '../features/settings/backup_flows.dart';
import '../modules/planner/planner_providers.dart';
import '../modules/planner/ui/actions.dart';
import 'context.dart';
import 'providers.dart';

const backupNudgeInterval = Duration(days: 30);

/// Whether to remind a guest that their data lives only on this phone:
/// every 30 days without a backup, once there is something to lose.
final backupNudgeDueProvider = Provider<bool>((ref) {
  if (ref.watch(profileIdProvider) != guestProfile) return false;
  final settings = ref.watch(deviceSettingsProvider);
  final now = ref.watch(nowProvider);
  final snooze = settings.backupNudgeAfter;
  if (snooze != null && now.isBefore(snooze)) return false;
  final since = settings.lastBackupAt ?? settings.installedAt;
  if (since == null || now.difference(since) < backupNudgeInterval) {
    return false;
  }
  return ref.watch(plannerSnapshotProvider).events.isNotEmpty;
});

class BackupNudge extends ConsumerWidget {
  const BackupNudge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(backupNudgeDueProvider)) return const SizedBox.shrink();
    final l = context.l10n;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Card.filled(
        margin: EdgeInsets.zero,
        color: theme.colorScheme.secondaryContainer,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.backupNudgeTitle, style: theme.textTheme.titleSmall),
              const SizedBox(height: 2),
              Text(l.backupNudgeBody, style: theme.textTheme.bodySmall),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => ref
                        .read(deviceSettingsProvider.notifier)
                        .change(
                          (s) => s.copyWith(
                            backupNudgeAfter: ref
                                .read(clockProvider)()
                                .add(backupNudgeInterval),
                          ),
                        ),
                    child: Text(l.backupNudgeLater),
                  ),
                  FilledButton.tonal(
                    onPressed: () =>
                        exportBackup(context, containerOf(context)),
                    child: Text(l.backupNudgeAction),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
