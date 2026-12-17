import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/backup_nudge.dart';
import '../../../app/context.dart';
import '../../../app/style.dart';
import '../../../core/device/device_settings.dart';
import '../../../features/goals/ui/inline_goals.dart';
import '../planner_providers.dart';
import 'actions.dart';
import 'date_strip.dart';
import 'timeline_panel.dart';
import 'todo_panel.dart';

class PlannerPage extends ConsumerWidget {
  const PlannerPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final layout = activeStyle.planner;
    if (layout != null) {
      return Scaffold(
        body: layout(
          context,
          const PlannerParts(
            controls: _Header(),
            dates: DateStrip(),
            goals: InlineGoals(moduleId: 'planner'),
            nudge: BackupNudge(),
            panels: _Panels(),
          ),
        ),
      );
    }
    return const Scaffold(
      body: Column(
        children: [
          _Header(),
          DateStrip(),
          InlineGoals(moduleId: 'planner'),
          BackupNudge(),
          Divider(height: 1),
          Expanded(child: _Panels()),
        ],
      ),
    );
  }
}

/// The Planner's "+", hosted by the app shell.
class AddPlanButton extends StatelessWidget {
  const AddPlanButton({super.key});

  @override
  Widget build(BuildContext context) => FloatingActionButton(
    key: const Key('add-plan'),
    tooltip: context.l10n.newPlan,
    heroTag: 'planner-add',
    onPressed: () => startCreation(context, containerOf(context)),
    child: const Icon(Icons.add),
  );
}

class _Header extends ConsumerWidget {
  const _Header();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final layout = ref.watch(plannerViewProvider.select((v) => v.layout));
    final controller = ref.read(plannerViewProvider.notifier);
    void refuse() => ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l.keepOnePanel)));
    final custom = activeStyle.plannerControls;
    if (custom != null) {
      return custom(
        context,
        PlannerControls(
          range: layout.range,
          showTimeline: layout.showTimeline,
          showTodo: layout.showTodo,
          onRange: controller.setRange,
          onTimeline: () {
            if (!controller.toggleTimeline()) refuse();
          },
          onTodo: () {
            if (!controller.toggleTodo()) refuse();
          },
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SegmentedButton<PlannerRange>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: PlannerRange.week, label: Text(l.rangeWeek)),
              ButtonSegment(
                value: PlannerRange.month,
                label: Text(l.rangeMonth),
              ),
            ],
            selected: {layout.range},
            onSelectionChanged: (s) => controller.setRange(s.first),
          ),
          FilterChip(
            key: const Key('toggle-timeline'),
            label: Text(l.panelTimeline),
            selected: layout.showTimeline,
            onSelected: (_) {
              if (!controller.toggleTimeline()) refuse();
            },
          ),
          FilterChip(
            key: const Key('toggle-todo'),
            label: Text(l.panelTodo),
            selected: layout.showTodo,
            onSelected: (_) {
              if (!controller.toggleTodo()) refuse();
            },
          ),
        ],
      ),
    );
  }
}

class _Panels extends ConsumerWidget {
  const _Panels();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(plannerViewProvider);
    final layout = view.layout;
    final controller = ref.read(plannerViewProvider.notifier);
    final month = layout.range == PlannerRange.month;

    // In month range, the grid folds to one week row while a panel scrolls.
    bool onScroll(ScrollUpdateNotification n) {
      if (!month || n.depth > 1) return false;
      if (n.metrics.pixels > 24) {
        controller.setMonthCollapsed(true);
      } else if (n.metrics.pixels <= 0) {
        controller.setMonthCollapsed(false);
      }
      return false;
    }

    return NotificationListener<ScrollUpdateNotification>(
      onNotification: onScroll,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (!layout.showTimeline) return const TodoPanel();
          if (!layout.showTodo) return const TimelinePanel();
          if (sideBySide(layout.arrangement, MediaQuery.sizeOf(context))) {
            final total = constraints.maxWidth;
            final todoWidth = _split(
              total,
              layout.sideDividerFraction,
              _minPanelWidth,
              _minPanelWidth,
            );
            return Row(
              children: [
                SizedBox(width: todoWidth, child: const TodoPanel()),
                _DragHandle(
                  axis: Axis.horizontal,
                  onDrag: (dx) =>
                      controller.setSideDivider((todoWidth + dx) / total),
                  onEnd: () => controller.setSideDivider(
                    ref.read(plannerViewProvider).layout.sideDividerFraction,
                    persist: true,
                  ),
                ),
                const Expanded(child: TimelinePanel()),
              ],
            );
          }
          final total = constraints.maxHeight;
          final todoHeight = _split(total, layout.dividerFraction, 80, 120);
          return Column(
            children: [
              SizedBox(height: todoHeight, child: const TodoPanel()),
              _DragHandle(
                axis: Axis.vertical,
                onDrag: (dy) =>
                    controller.setDivider((todoHeight + dy) / total),
                onEnd: () => controller.setDivider(
                  ref.read(plannerViewProvider).layout.dividerFraction,
                  persist: true,
                ),
              ),
              const Expanded(child: TimelinePanel()),
            ],
          );
        },
      ),
    );
  }
}

/// The narrowest a panel may be dragged when side by side.
const _minPanelWidth = 150.0;

/// The first panel's part of [total], keeping each panel at its minimum
/// where there is room for both. Stacked in landscape there may not be,
/// and then the share alone decides.
double _split(
  double total,
  double fraction,
  double minFirst,
  double minSecond,
) {
  final share = total * fraction;
  if (total < minFirst + minSecond) return share;
  return share.clamp(minFirst, total - minSecond);
}

/// Whether the panels sit side by side. Automatic decides by the screen,
/// not by the panels' area, which a month grid can make short and wide.
bool sideBySide(PanelArrangement arrangement, Size screen) =>
    switch (arrangement) {
      PanelArrangement.stacked => false,
      PanelArrangement.sideBySide => true,
      PanelArrangement.automatic =>
        screen.width >= 720 || screen.width > screen.height,
    };

class _DragHandle extends StatelessWidget {
  const _DragHandle({
    required this.axis,
    required this.onDrag,
    required this.onEnd,
  });

  /// Vertical between stacked panels, horizontal between side-by-side ones.
  final Axis axis;
  final ValueChanged<double> onDrag;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final stacked = axis == Axis.vertical;
    final grip = Container(
      width: stacked ? 40 : 4,
      height: stacked ? 4 : 40,
      decoration: BoxDecoration(
        color: colors.outline,
        borderRadius: BorderRadius.circular(2),
      ),
    );
    return GestureDetector(
      key: Key(stacked ? 'panel-divider' : 'panel-divider-side'),
      behavior: HitTestBehavior.opaque,
      onVerticalDragUpdate: stacked ? (d) => onDrag(d.delta.dy) : null,
      onVerticalDragEnd: stacked ? (_) => onEnd() : null,
      onHorizontalDragUpdate: stacked ? null : (d) => onDrag(d.delta.dx),
      onHorizontalDragEnd: stacked ? null : (_) => onEnd(),
      child: MouseRegion(
        cursor: stacked
            ? SystemMouseCursors.resizeRow
            : SystemMouseCursors.resizeColumn,
        child: Container(
          width: stacked ? null : 14,
          height: stacked ? 18 : null,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: stacked
                ? Border(top: BorderSide(color: colors.outlineVariant))
                : Border(left: BorderSide(color: colors.outlineVariant)),
          ),
          child: grip,
        ),
      ),
    );
  }
}
