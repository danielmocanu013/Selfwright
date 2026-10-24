import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/context.dart';
import '../../app/providers.dart';
import '../../core/time/local_date.dart';
import '../../modules/planner/domain/event.dart';
import '../../modules/planner/planner_providers.dart';

final _trashProvider = StreamProvider<List<(PlannerEvent, DateTime)>>(
  (ref) => ref.watch(plannerRepositoryProvider).watchTrash(),
);

class TrashPage extends ConsumerWidget {
  const TrashPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = ref.watch(formatsProvider);
    final items = ref.watch(_trashProvider).value ?? const [];
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.trashTitle)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Text(
              l.trashBody,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Center(child: Text(l.trashEmpty)),
            ),
          for (final (event, deletedAt) in items)
            ListTile(
              title: Text(event.title),
              subtitle: Text(
                l.trashDeletedOn(
                  f.shortDate(LocalDate.of(deletedAt.toLocal())),
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: l.trashDeleteForever,
                    icon: const Icon(Icons.delete_forever_outlined),
                    onPressed: () => ref
                        .read(plannerRepositoryProvider)
                        .deleteForever(event.id),
                  ),
                  TextButton(
                    onPressed: () async {
                      await ref
                          .read(plannerRepositoryProvider)
                          .restore(event.id);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l.trashRestored)),
                        );
                      }
                    },
                    child: Text(l.trashRestore),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
