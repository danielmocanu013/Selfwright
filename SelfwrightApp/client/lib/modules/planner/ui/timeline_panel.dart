import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/context.dart';
import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../core/modules/app_module.dart';
import '../../../core/time/local_date.dart';
import '../domain/event.dart';
import '../domain/timeline.dart';
import '../planner_providers.dart';
import 'actions.dart';
import 'labels.dart';
import 'occurrence_sheet.dart';
import 'widgets.dart';

const _hourHeight = 64.0;
const _gutter = 56.0;
const _narrowGutter = 44.0;

class TimelinePanel extends ConsumerWidget {
  const TimelinePanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = ref.watch(formatsProvider);
    final view = ref.watch(plannerViewProvider);
    final today = ref.watch(todayProvider);
    final routines = view.layout.showRoutines;
    void toggle() => ref.read(plannerViewProvider.notifier).toggleRoutines();
    final icon = routines
        ? Icons.visibility_outlined
        : Icons.visibility_off_outlined;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Side by side on a phone the chip would crowd out the day, so it
        // becomes an icon toggle with the same meaning.
        final narrow = constraints.maxWidth < narrowPanelWidth;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                narrow ? 12 : 20,
                4,
                narrow ? 4 : 12,
                2,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      relativeDay(l, f, view.selected, today),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  if (narrow)
                    IconButton(
                      key: const Key('routines-chip'),
                      tooltip: l.routinesChip,
                      isSelected: routines,
                      visualDensity: VisualDensity.compact,
                      onPressed: toggle,
                      icon: Icon(icon, size: 20),
                    )
                  else
                    FilterChip(
                      key: const Key('routines-chip'),
                      avatar: Icon(icon, size: 18),
                      label: Text(l.routinesChip),
                      selected: routines,
                      onSelected: (_) => toggle(),
                    ),
                ],
              ),
            ),
            Expanded(
              child: _DayGrid(
                key: ValueKey(view.selected),
                day: view.selected,
                showRoutines: routines,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DayGrid extends ConsumerStatefulWidget {
  const _DayGrid({super.key, required this.day, required this.showRoutines});

  final LocalDate day;
  final bool showRoutines;

  @override
  ConsumerState<_DayGrid> createState() => _DayGridState();
}

class _DayGridState extends ConsumerState<_DayGrid> {
  late final ScrollController _scroll;

  @override
  void initState() {
    super.initState();
    // Open scrolled to the current hour, or to the first block of the day.
    final now = ref.read(nowProvider);
    final entries = ref.read(
      timelineProvider((widget.day, widget.showRoutines)),
    );
    final hour = widget.day == LocalDate.of(now)
        ? now.hour
        : (entries.isEmpty ? 8 : entries.first.startMinute ~/ 60);
    _scroll = ScrollController(
      initialScrollOffset: math.max(0, (hour - 1) * _hourHeight),
    );
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = ref.watch(formatsProvider);
    final theme = Theme.of(context);
    final planner = PlannerColors.of(context);
    final entries = ref.watch(
      timelineProvider((widget.day, widget.showRoutines)),
    );
    final placed = layoutLanes(entries);
    final feed = ref
        .watch(feedItemsProvider((widget.day, widget.day)))
        .where((i) => i.startMinute != null)
        .toList();
    final now = ref.watch(nowProvider);
    final isToday = widget.day == LocalDate.of(now);

    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < narrowPanelWidth;
        final gutter = narrow ? _narrowGutter : _gutter;
        final width = constraints.maxWidth - gutter - 12;
        return Stack(
          children: [
            SingleChildScrollView(
              controller: _scroll,
              padding: const EdgeInsets.only(bottom: 96),
              child: SizedBox(
                height: 24 * _hourHeight + 16,
                child: Stack(
                  children: [
                    // Hour lines and labels; tapping empty space creates.
                    Positioned.fill(
                      child: GestureDetector(
                        key: const Key('timeline-grid'),
                        behavior: HitTestBehavior.opaque,
                        onTapUp: (d) {
                          final minute =
                              (d.localPosition.dy / _hourHeight * 60) ~/
                              30 *
                              30;
                          startCreation(
                            context,
                            containerOf(context),
                            date: widget.day,
                            startMinute: minute.clamp(0, 23 * 60 + 30),
                          );
                        },
                        child: CustomPaint(
                          painter: _GridPainter(
                            gutter: gutter,
                            line: theme.colorScheme.outlineVariant.withValues(
                              alpha: 0.6,
                            ),
                          ),
                        ),
                      ),
                    ),
                    for (var h = 0; h < 24; h++)
                      Positioned(
                        left: 0,
                        top: h * _hourHeight - 7,
                        width: gutter - 8,
                        // Large font sizes shrink the label rather than
                        // wrap it onto a second line.
                        child: IgnorePointer(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              h == 0 ? '' : f.hourLabel(h, short: narrow),
                              maxLines: 1,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    for (final p in placed)
                      Positioned(
                        left: gutter + p.lane * width / p.lanes,
                        width: width / p.lanes - 3,
                        top: p.entry.startMinute / 60 * _hourHeight + 1,
                        height: math.max(
                          22,
                          (p.entry.endMinute - p.entry.startMinute) /
                                  60 *
                                  _hourHeight -
                              2,
                        ),
                        child: _Block(entry: p.entry),
                      ),
                    for (final item in feed)
                      Positioned(
                        left: gutter,
                        width: width - 3,
                        top: item.startMinute! / 60 * _hourHeight + 1,
                        height: math.max(
                          22,
                          item.durationMin / 60 * _hourHeight - 2,
                        ),
                        child: _FeedBlock(item: item),
                      ),
                    if (isToday)
                      Positioned(
                        left: gutter - 5,
                        right: 0,
                        top:
                            (now.hour * 60 + now.minute) / 60 * _hourHeight - 5,
                        child: IgnorePointer(
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: planner.nowLine,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              Expanded(
                                child: Container(
                                  height: 2,
                                  color: planner.nowLine,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (entries.isEmpty && feed.isEmpty)
              Positioned(
                left: gutter,
                right: 16,
                top: 12,
                child: IgnorePointer(
                  child: Text(
                    l.timelineHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _GridPainter extends CustomPainter {
  _GridPainter({required this.gutter, required this.line});

  final double gutter;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = line
      ..strokeWidth = 1;
    for (var h = 1; h < 24; h++) {
      final y = h * _hourHeight;
      canvas.drawLine(Offset(gutter, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) =>
      old.line != line || old.gutter != gutter;
}

class _Block extends ConsumerWidget {
  const _Block({required this.entry});

  final TimelineEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = ref.watch(formatsProvider);
    final theme = Theme.of(context);
    final planner = PlannerColors.of(context);
    final shapes = PlannerShapes.of(context);
    final o = entry.occurrence;
    final routine = o.kind == EventKind.routine;
    final textColor = routine ? planner.routineText : planner.planText;
    final height = (entry.endMinute - entry.startMinute) / 60 * _hourHeight;
    final compact = height < 44;
    final detail = [
      kindText(l, o.kind).toLowerCase(),
      if (entry.fromPreviousDay)
        l.untilTime(f.time(o.endMinute! - minutesPerDay))
      else
        f.time(o.startMinute!),
      if (o.isDone) l.done.toLowerCase(),
    ].join(' · ');

    final content = Padding(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: compact ? 0 : 6),
      child: Row(
        crossAxisAlignment: compact
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          if (o.checkable)
            SizedBox(
              width: 30,
              height: 30,
              child: CheckToggle(
                checked: o.isDone,
                skipped: o.isSkipped,
                color: routine ? planner.routineBorder : planner.planBorder,
                onChanged: () => toggleDone(context, containerOf(context), o),
              ),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: compact
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.start,
              children: [
                Text(
                  o.title,
                  maxLines: compact ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: textColor,
                    decoration: o.isDone ? TextDecoration.lineThrough : null,
                  ),
                ),
                if (!compact)
                  Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: textColor,
                    ),
                  ),
              ],
            ),
          ),
          if (o.isHigh && !compact)
            Icon(Icons.flag, size: 16, color: planner.high),
        ],
      ),
    );

    final block = routine
        ? DashedBorder(
            color: planner.routineBorder,
            fill: planner.routineFill,
            radius: shapes.blockRadius,
            child: content,
          )
        : DecoratedBox(
            decoration: BoxDecoration(
              color: planner.planFill,
              borderRadius: BorderRadius.circular(shapes.blockRadius),
              border: Border.all(
                color: planner.planBorder,
                width: shapes.blockBorder,
              ),
            ),
            child: content,
          );

    return Semantics(
      button: true,
      label: '${o.title}, $detail',
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: Key('block-${o.key}'),
          borderRadius: BorderRadius.circular(shapes.blockRadius),
          onTap: () => showOccurrenceSheet(context, o),
          child: Opacity(opacity: o.isResolved ? 0.7 : 1, child: block),
        ),
      ),
    );
  }
}

class _FeedBlock extends ConsumerWidget {
  const _FeedBlock({required this.item});

  final FeedItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final modules = ref.watch(enabledModulesProvider);
    final module = modules.where((m) => m.id == item.moduleId).firstOrNull;
    final feed = feedFor(modules, item.moduleId);
    final radius = BorderRadius.circular(PlannerShapes.of(context).blockRadius);
    return Material(
      color: theme.colorScheme.secondaryContainer,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: feed == null ? null : () => feed.open(context, ref, item),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            children: [
              Icon(module?.icon ?? Icons.extension_outlined, size: 16),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
