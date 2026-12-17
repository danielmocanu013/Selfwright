import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/context.dart';
import '../../../app/providers.dart';
import '../../../app/style.dart';
import '../../../app/theme.dart';
import '../../../core/device/device_settings.dart';
import '../../../core/time/local_date.dart';
import '../domain/agenda.dart';
import '../planner_providers.dart';

/// The month label, Today and arrows, above a week strip or month grid.
/// Swiping sideways changes the week or month.
class DateStrip extends ConsumerWidget {
  const DateStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final view = ref.watch(plannerViewProvider);
    final controller = ref.read(plannerViewProvider.notifier);
    final f = ref.watch(formatsProvider);
    final today = ref.watch(todayProvider);
    final weekStart = ref.watch(
      profileSettingsProvider.select((s) => s.weekStart),
    );
    final month = view.layout.range == PlannerRange.month;
    final showGrid = month && !view.monthCollapsed;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragEnd: (details) {
        final v = details.primaryVelocity ?? 0;
        if (v.abs() < 200) return;
        controller.shift(v < 0 ? 1 : -1);
      },
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 8, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    f.monthYear(view.selected),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (view.selected != today)
                  TextButton(
                    key: const Key('today-button'),
                    onPressed: controller.goToday,
                    child: Text(l.todayButton),
                  ),
                IconButton(
                  tooltip: l.previousPeriod,
                  onPressed: () => controller.shift(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                IconButton(
                  tooltip: l.nextPeriod,
                  onPressed: () => controller.shift(1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
          AnimatedSize(
            duration: activeStyle.calendarDuration,
            curve: activeStyle.calendarCurve,
            alignment: Alignment.topCenter,
            child: showGrid
                ? _MonthGrid(
                    selected: view.selected,
                    today: today,
                    weekStart: weekStart,
                  )
                : _WeekRow(
                    selected: view.selected,
                    today: today,
                    weekStart: weekStart,
                    showLetters: true,
                  ),
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}

class _WeekRow extends ConsumerWidget {
  const _WeekRow({
    required this.selected,
    required this.today,
    required this.weekStart,
    this.showLetters = false,
    this.weekOf,
    this.month,
    this.compact = false,
  });

  final LocalDate selected;
  final LocalDate today;
  final int weekStart;
  final bool showLetters;

  /// Smaller cells for the month grid, so the panels keep room.
  final bool compact;

  /// The week to show; defaults to the selected day's week.
  final LocalDate? weekOf;

  /// In the month grid, days outside this month are faded.
  final int? month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final start = (weekOf ?? selected).startOfWeek(weekStart);
    final end = start.addDays(6);
    final markers = ref.watch(markersProvider((start, end)));
    final f = ref.watch(formatsProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          for (var i = 0; i < 7; i++)
            Expanded(
              child: _DayCell(
                day: start.addDays(i),
                letter: showLetters
                    ? f.weekdayLetter(start.addDays(i).weekday)
                    : null,
                selected: start.addDays(i) == selected,
                today: start.addDays(i) == today,
                faded: month != null && start.addDays(i).month != month,
                marker: markers[start.addDays(i)],
                compact: compact,
              ),
            ),
        ],
      ),
    );
  }
}

class _MonthGrid extends ConsumerWidget {
  const _MonthGrid({
    required this.selected,
    required this.today,
    required this.weekStart,
  });

  final LocalDate selected;
  final LocalDate today;
  final int weekStart;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = ref.watch(formatsProvider);
    final first = selected.firstOfMonth.startOfWeek(weekStart);
    final last = selected.lastOfMonth;
    final weeks = <LocalDate>[];
    for (var w = first; w <= last; w = w.addDays(7)) {
      weeks.add(w);
    }
    final theme = Theme.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Center(
                    child: Text(
                      f.weekdayLetter(first.addDays(i).weekday),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        for (final w in weeks)
          _WeekRow(
            selected: selected,
            today: today,
            weekStart: weekStart,
            weekOf: w,
            month: selected.month,
            compact: true,
          ),
      ],
    );
  }
}

class _DayCell extends ConsumerWidget {
  const _DayCell({
    required this.day,
    required this.selected,
    required this.today,
    this.letter,
    this.faded = false,
    this.marker,
    this.compact = false,
  });

  final bool compact;
  final LocalDate day;
  final String? letter;
  final bool selected;
  final bool today;
  final bool faded;
  final DayMarker? marker;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final planner = PlannerColors.of(context);
    final dayRadius = PlannerShapes.of(context).dayRadius;
    final m = marker;
    return InkWell(
      key: Key('day-${day.toIso()}'),
      borderRadius: BorderRadius.circular(14),
      onTap: () => ref.read(plannerViewProvider.notifier).select(day),
      child: Opacity(
        opacity: faded ? 0.4 : 1,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: compact ? 1 : 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (letter != null)
                Text(
                  letter!,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              const SizedBox(height: 2),
              Container(
                width: compact ? 30 : 36,
                height: compact ? 30 : 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: dayRadius == null
                      ? BoxShape.circle
                      : BoxShape.rectangle,
                  borderRadius: dayRadius == null
                      ? null
                      : BorderRadius.circular(dayRadius),
                  color: selected ? colors.primaryContainer : null,
                  border: selected
                      ? Border.all(color: colors.primary, width: 1.5)
                      : null,
                ),
                child: Text(
                  '${day.day}',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: today || selected ? FontWeight.w700 : null,
                    color: today ? colors.primary : null,
                    decoration: today && !selected
                        ? TextDecoration.underline
                        : null,
                  ),
                ),
              ),
              SizedBox(height: compact ? 1 : 3),
              SizedBox(
                height: compact ? 6 : 8,
                child: m == null
                    ? null
                    : m.allDone
                    ? Icon(Icons.check, size: 10, color: planner.planDot)
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (m.hasRoutine) _Dot(planner.routineDot),
                          if (m.hasRoutine && m.hasPlan)
                            const SizedBox(width: 3),
                          if (m.hasPlan) _Dot(planner.planDot),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 5,
    height: 5,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}
