import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/context.dart';
import '../../../app/providers.dart';
import '../../../app/style.dart';
import '../../../app/theme.dart';
import '../domain/event.dart';
import '../domain/occurrence.dart';
import '../planner_providers.dart';
import 'actions.dart';
import 'labels.dart';

/// Details and actions for one occurrence.
Future<void> showOccurrenceSheet(BuildContext context, Occurrence o) =>
    showAppSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (_) => _OccurrenceSheet(o),
    );

class _OccurrenceSheet extends ConsumerWidget {
  const _OccurrenceSheet(this.occurrence);

  final Occurrence occurrence;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = ref.watch(formatsProvider);
    final theme = Theme.of(context);
    final colors = PlannerColors.of(context);
    final today = ref.watch(todayProvider);
    // Re-read the occurrence so the sheet reflects changes made from it.
    final o =
        ref
            .watch(plannerSnapshotProvider)
            .find(occurrence.event.id, occurrence.instanceDate) ??
        occurrence;
    final repeat = repeatSummary(l, f, o.event.fields);
    final streak = o.event.repeats && o.checkable
        ? ref.watch(streakProvider(o.event.seriesId))
        : null;
    final routine = o.kind == EventKind.routine;
    final when = [
      if (o.date == null) l.whenAsap else relativeDay(l, f, o.date!, today),
      if (o.deadline != null) deadlineText(l, f, o.deadline!, today),
      if (o.isTimed) '${f.time(o.startMinute!)}–${f.time(o.endMinute!)}',
    ].join(' · ');

    Future<void> act(Future<void> Function() action) async {
      Navigator.of(context).pop();
      await action();
    }

    final pageContext = Navigator.of(context).context;
    final container = containerOf(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Chip(
                  label: Text(kindText(l, o.kind)),
                  backgroundColor: routine
                      ? colors.routineFill
                      : colors.planFill,
                  side: BorderSide(
                    color: routine ? colors.routineBorder : colors.planBorder,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                const SizedBox(width: 8),
                if (o.isHigh) Icon(Icons.flag, size: 18, color: colors.high),
                if (!o.checkable) ...[
                  const SizedBox(width: 8),
                  Text(
                    l.notCheckable,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Text(o.title, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(when, style: theme.textTheme.bodyLarge),
            if (repeat != null)
              Text(
                repeat,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            if (o.description.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(o.description, style: theme.textTheme.bodyMedium),
            ],
            if (o.event.fields.tags.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [
                  for (final t in o.event.fields.tags)
                    Text(
                      '#$t',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                ],
              ),
            ],
            if (streak != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.local_fire_department_outlined,
                    size: 20,
                    color: colors.high,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    l.streakCurrent(streak.current),
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    l.streakBest(streak.best),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
            if (o.completion != null) ...[
              const SizedBox(height: 8),
              Text(
                o.isDone
                    ? l.doneOn(f.shortDate(o.completion!.completedOn))
                    : l.skippedOn(f.shortDate(o.completion!.completedOn)),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (o.checkable)
                  FilledButton.icon(
                    key: const Key('sheet-check'),
                    onPressed: () =>
                        act(() => toggleDone(pageContext, container, o)),
                    icon: Icon(o.isResolved ? Icons.undo : Icons.check),
                    label: Text(o.isResolved ? l.actionUncheck : l.actionCheck),
                  ),
                if (o.checkable && o.isRepeating && !o.isResolved)
                  OutlinedButton.icon(
                    onPressed: () =>
                        act(() => skipOccurrence(pageContext, container, o)),
                    icon: const Icon(Icons.redo),
                    label: Text(l.actionSkip),
                  ),
                if (o.date != null && !o.isResolved)
                  OutlinedButton.icon(
                    onPressed: () => act(
                      () => moveOccurrence(
                        pageContext,
                        container,
                        o,
                        today.addDays(1),
                      ),
                    ),
                    icon: const Icon(Icons.wb_sunny_outlined),
                    label: Text(l.actionMoveTomorrow),
                  ),
                if (o.date != null && !o.isResolved)
                  OutlinedButton.icon(
                    onPressed: () =>
                        act(() => moveToPickedDate(pageContext, container, o)),
                    icon: const Icon(Icons.edit_calendar_outlined),
                    label: Text(l.actionMoveDate),
                  ),
                OutlinedButton.icon(
                  key: const Key('sheet-edit'),
                  onPressed: () => act(() => openEditor(pageContext, o)),
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(l.actionEdit),
                ),
                OutlinedButton.icon(
                  key: const Key('sheet-delete'),
                  onPressed: () =>
                      act(() => deleteOccurrence(pageContext, container, o)),
                  icon: const Icon(Icons.delete_outline),
                  label: Text(l.actionDelete),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
