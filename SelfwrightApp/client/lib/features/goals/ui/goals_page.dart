import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/context.dart';
import '../../../app/providers.dart';
import '../../../app/style.dart';
import '../../../app/theme.dart';
import '../../../core/modules/app_module.dart';
import '../domain/goal.dart';
import '../goals_providers.dart';
import 'goal_editor.dart';
import 'goal_widgets.dart';

class GoalsPage extends ConsumerWidget {
  const GoalsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final goals = ref.watch(activeGoalsProvider);
    final theme = Theme.of(context);
    return Scaffold(
      body: goals.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.track_changes,
                      size: 48,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l.goalsEmptyTitle,
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l.goalsEmptyBody,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              children: [for (final g in goals) GoalCard(goalId: g.id)],
            ),
    );
  }
}

/// The Goals tab's "+", hosted by the app shell.
class NewGoalButton extends ConsumerWidget {
  const NewGoalButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      FloatingActionButton.extended(
        key: const Key('new-goal'),
        heroTag: 'goals-add',
        onPressed: () => startGoalCreation(context, ref),
        icon: const Icon(Icons.add),
        label: Text(context.l10n.newGoal),
      );
}

/// Opens the goal editor, or explains the free limit.
Future<void> startGoalCreation(BuildContext context, WidgetRef ref) async {
  final l = context.l10n;
  if (ref.read(activeGoalsProvider).length >= freeActiveGoals) {
    await showAppSheet<void>(
      context: context,
      useRootNavigator: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.goalFreeLimitTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(l.goalFreeLimitBody),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l.ok),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return;
  }
  await Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => const GoalEditorPage(),
    ),
  );
}

class GoalCard extends ConsumerWidget {
  const GoalCard({super.key, required this.goalId});

  final String goalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = ref.watch(formatsProvider);
    final view = ref.watch(goalViewProvider(goalId));
    if (view == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final p = view.progress;
    final sessions = p.sessions;
    return Card.outlined(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(
          PlannerShapes.of(context).blockRadius,
        ),
        onTap: () => _showDetail(context, goalId),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  GoalRing(
                    progress: p.progress,
                    status: p.status,
                    size: 64,
                    child: Text(
                      goalRingText(f, p, view.goal),
                      style: theme.textTheme.labelLarge,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          view.goal.title,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(goalValueText(l, f, p, view.goal)),
                        if (sessions != null)
                          Text(
                            goalAimText(l, f, sessions, view.goal),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            _StatusChip(
                              status: p.status,
                              text: goalStatusText(l, f, p, view.goal),
                            ),
                            const SizedBox(width: 8),
                            if (view.streak > 0)
                              Flexible(
                                child: Text(
                                  l.goalStreak(view.streak),
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              // With several tasks the ring is the total; each task follows.
              if (view.targets.length > 1) ...[
                const SizedBox(height: 8),
                for (final t in view.targets)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: GoalTargetRow(target: t, formats: f),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status, required this.text});

  final GoalStatus status;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final planner = PlannerColors.of(context);
    final color = switch (status) {
      GoalStatus.behind => planner.high,
      GoalStatus.over || GoalStatus.missed => planner.overdue,
      _ => colors.primary,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(
          PlannerShapes.of(context).chipRadius,
        ),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: color),
      ),
    );
  }
}

Future<void> _showDetail(BuildContext context, String goalId) =>
    showAppSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (_) => _GoalDetail(goalId: goalId),
    );

class _GoalDetail extends ConsumerStatefulWidget {
  const _GoalDetail({required this.goalId});

  final String goalId;

  @override
  ConsumerState<_GoalDetail> createState() => _GoalDetailState();
}

class _GoalDetailState extends ConsumerState<_GoalDetail> {
  /// The period shown, for attendance goals; null for the goal's own.
  GoalPeriod? period;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = ref.watch(formatsProvider);
    final view = ref.watch(goalPeriodViewProvider((widget.goalId, period)));
    final theme = Theme.of(context);
    if (view == null) return const SizedBox(height: 120);
    final goal = view.goal;
    final p = view.progress;
    final bars = [
      ...view.history,
      PeriodResult(
        p.window,
        p.value,
        p.status == GoalStatus.met,
        sessions: p.sessions,
      ),
    ];
    // Attendance bars show how far toward the aim a period got; others the
    // value against the target or the largest value.
    double? towardAim(PeriodResult h) =>
        aimProgress(h.sessions ?? SessionCount.none, goal.aim);
    double barValue(PeriodResult h) =>
        goal.isAttendance ? (towardAim(h) ?? 0) : h.value;
    String barLabel(PeriodResult h) {
      if (!goal.isAttendance) return f.number(h.value);
      final toward = towardAim(h);
      return toward == null ? '–' : f.percent(toward);
    }

    final maxValue = goal.isAttendance
        ? 1.0
        : [goal.target, ...bars.map(barValue)].reduce((a, b) => a > b ? a : b);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(goal.title, style: theme.textTheme.headlineSmall),
            if (goal.isAttendance) ...[
              const SizedBox(height: 12),
              SegmentedButton<GoalPeriod>(
                segments: [
                  for (final (value, label) in [
                    (GoalPeriod.weekly, l.goalTabWeek),
                    (GoalPeriod.monthly, l.goalTabMonth),
                    (GoalPeriod.yearly, l.goalTabYear),
                  ])
                    ButtonSegment(value: value, label: Text(label)),
                ],
                selected: {view.period},
                showSelectedIcon: false,
                onSelectionChanged: (s) => setState(() => period = s.first),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  GoalRing(
                    progress: p.progress,
                    status: p.status,
                    size: 64,
                    child: Text(
                      goalRingText(f, p, goal),
                      style: theme.textTheme.labelLarge,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          goalValueText(l, f, p, goal, view.period),
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          goalAimText(
                            l,
                            f,
                            p.sessions ?? SessionCount.none,
                            goal,
                          ),
                        ),
                        const SizedBox(height: 6),
                        _StatusChip(
                          status: p.status,
                          text: goalStatusText(l, f, p, goal),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (view.targets.length > 1) ...[
                const SizedBox(height: 20),
                Text(l.goalTasks, style: theme.textTheme.titleSmall),
                for (final t in view.targets)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: GoalTargetRow(target: t, formats: f),
                  ),
              ],
            ] else ...[
              const SizedBox(height: 4),
              Text(goalValueText(l, f, p, goal)),
            ],
            if (view.history.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(l.goalHistory, style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              SizedBox(
                height: 96,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final h in bars)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                barLabel(h),
                                style: theme.textTheme.labelSmall,
                              ),
                              const SizedBox(height: 2),
                              Container(
                                height: maxValue <= 0
                                    ? 2
                                    : (barValue(h) / maxValue * 64)
                                          .clamp(2, 64)
                                          .toDouble(),
                                decoration: BoxDecoration(
                                  color: h.met
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.outlineVariant,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            // Side by side when they fit; stacked with long labels or large
            // text.
            OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              overflowAlignment: OverflowBarAlignment.end,
              overflowSpacing: 8,
              children: [
                TextButton.icon(
                  onPressed: () async {
                    Navigator.pop(context);
                    await ref.read(goalRepositoryProvider).delete(goal.id);
                  },
                  icon: const Icon(Icons.delete_outline),
                  label: Text(l.goalDelete),
                ),
                FilledButton.tonalIcon(
                  key: const Key('goal-archive'),
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    Navigator.pop(context);
                    await ref
                        .read(goalRepositoryProvider)
                        .save(goal.copyWith(archived: true));
                    messenger.showSnackBar(
                      SnackBar(content: Text(l.goalArchived)),
                    );
                  },
                  icon: const Icon(Icons.archive_outlined),
                  label: Text(l.goalArchive),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
