import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/context.dart';
import '../../../app/providers.dart';
import '../goals_module.dart';
import '../goals_providers.dart';
import 'goal_widgets.dart';

/// A module's related goals, shown inline at the top of the module. Hidden
/// when Goals is off or there are none.
class InlineGoals extends ConsumerWidget {
  const InlineGoals({super.key, required this.moduleId});

  final String moduleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref
        .watch(enabledModulesProvider)
        .any((m) => m.id == GoalsModule.moduleId);
    if (!enabled) return const SizedBox.shrink();
    final goals = ref
        .watch(activeGoalsProvider)
        .where((g) => g.module == moduleId)
        .toList();
    if (goals.isEmpty) return const SizedBox.shrink();
    final l = context.l10n;
    final f = ref.watch(formatsProvider);
    final theme = Theme.of(context);
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          for (final goal in goals)
            Builder(
              builder: (context) {
                final view = ref.watch(goalViewProvider(goal.id));
                if (view == null) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(right: 8, bottom: 4),
                  child: ActionChip(
                    key: Key('inline-goal-${goal.id}'),
                    avatar: GoalRing(
                      progress: view.progress.progress,
                      status: view.progress.status,
                      size: 20,
                      stroke: 3,
                    ),
                    label: Text(
                      '${goal.title} · ${goalStatusText(l, f, view.progress, goal)}',
                      style: theme.textTheme.labelMedium,
                    ),
                    onPressed: () => context.go('/goals'),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
