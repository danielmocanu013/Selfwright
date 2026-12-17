import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/context.dart';
import '../../../../app/providers.dart';
import '../../../../app/style.dart';
import '../../../../core/recurrence/repeat_rule.dart';
import '../../../../core/time/local_date.dart';
import '../../domain/event.dart';
import '../labels.dart';
import 'pickers.dart';

/// The result of the repeat builder. A null [rule] with the calendar mode
/// means "does not repeat".
class RepeatChoice {
  const RepeatChoice.none()
    : mode = EventRepeatMode.calendar,
      rule = null,
      afterDoneDays = null;
  const RepeatChoice.schedule(RepeatRule this.rule)
    : mode = EventRepeatMode.calendar,
      afterDoneDays = null;
  const RepeatChoice.afterDone(int this.afterDoneDays)
    : mode = EventRepeatMode.afterDone,
      rule = null;

  final EventRepeatMode mode;
  final RepeatRule? rule;
  final int? afterDoneDays;

  EventFields applyTo(EventFields f) => f.copyWith(
    repeatMode: mode,
    repeat: rule,
    repeatAfterDoneDays: afterDoneDays,
  );
}

Future<RepeatChoice?> showRepeatSheet(
  BuildContext context, {
  required LocalDate anchor,
  required EventFields current,
}) => showAppSheet<RepeatChoice>(
  context: context,
  isScrollControlled: true,
  builder: (context) => _RepeatSheet(anchor: anchor, current: current),
);

class _RepeatSheet extends ConsumerStatefulWidget {
  const _RepeatSheet({required this.anchor, required this.current});

  final LocalDate anchor;
  final EventFields current;

  @override
  ConsumerState<_RepeatSheet> createState() => _RepeatSheetState();
}

enum _End { never, date, count }

class _RepeatSheetState extends ConsumerState<_RepeatSheet> {
  late EventRepeatMode mode;
  late RepeatFrequency frequency;
  late int interval;
  late Set<int> weekdays;
  late MonthlyPattern pattern;
  late _End end;
  late LocalDate until;
  late int count;
  late int gapDays;
  bool gapInWeeks = false;

  @override
  void initState() {
    super.initState();
    final f = widget.current;
    final rule = f.repeat;
    mode = f.repeatMode;
    frequency = rule?.frequency ?? RepeatFrequency.weekly;
    interval = rule?.interval ?? 1;
    weekdays = {...?rule?.weekdays};
    if (weekdays.isEmpty) weekdays = {widget.anchor.weekday};
    final options = RepeatRule.patternsFor(widget.anchor);
    pattern = rule != null && options.contains(rule.pattern)
        ? rule.pattern
        : MonthlyPattern.dayOfMonth;
    end = rule?.until != null
        ? _End.date
        : (rule?.count != null ? _End.count : _End.never);
    until = rule?.until ?? widget.anchor.addMonths(3);
    count = rule?.count ?? 10;
    gapDays = f.repeatAfterDoneDays ?? 3;
    gapInWeeks = gapDays >= 7 && gapDays % 7 == 0;
  }

  RepeatRule _rule() {
    final a = widget.anchor;
    final base = switch (frequency) {
      RepeatFrequency.daily => RepeatRule.daily(interval: interval),
      RepeatFrequency.weekly => RepeatRule.weekly(
        a,
        interval: interval,
        days: weekdays,
      ),
      RepeatFrequency.monthly => RepeatRule.monthly(
        a,
        pattern: pattern,
        interval: interval,
      ),
      RepeatFrequency.yearly => RepeatRule.yearly(
        a,
        pattern: pattern == MonthlyPattern.lastDay
            ? MonthlyPattern.dayOfMonth
            : pattern,
        interval: interval,
      ),
    };
    return switch (end) {
      _End.never => base,
      _End.date => base.endingOn(until),
      _End.count => base.endingAfter(count),
    };
  }

  String _patternLabel(MonthlyPattern p) {
    final l = context.l10n;
    final f = ref.read(formatsProvider);
    final a = widget.anchor;
    return switch (p) {
      MonthlyPattern.dayOfMonth =>
        frequency == RepeatFrequency.yearly
            ? f.dayMonth(a)
            : l.repeatOnDay(a.day),
      MonthlyPattern.lastDay => l.repeatOnLastDay,
      MonthlyPattern.nthWeekday => l.repeatOnNth(
        ordinalText(l, a.weekdayOrdinal.clamp(1, 4)),
        f.weekdayName(a.weekday),
      ),
      MonthlyPattern.lastWeekday => l.repeatOnNth(
        l.ordinalLast,
        f.weekdayName(a.weekday),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = ref.watch(formatsProvider);
    final theme = Theme.of(context);
    final patterns = RepeatRule.patternsFor(widget.anchor)
        .where(
          (p) =>
              frequency != RepeatFrequency.yearly ||
              p != MonthlyPattern.lastDay,
        )
        .toList();
    final valid =
        mode == EventRepeatMode.afterDone ||
        frequency != RepeatFrequency.weekly ||
        weekdays.isNotEmpty;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.repeatTitle, style: theme.textTheme.titleLarge),
            const SizedBox(height: 16),
            SegmentedButton<EventRepeatMode>(
              segments: [
                ButtonSegment(
                  value: EventRepeatMode.calendar,
                  label: Text(l.repeatModeSchedule),
                ),
                ButtonSegment(
                  value: EventRepeatMode.afterDone,
                  label: Text(l.repeatModeAfterDone),
                ),
              ],
              selected: {mode},
              onSelectionChanged: (s) => setState(() => mode = s.first),
            ),
            const SizedBox(height: 20),
            if (mode == EventRepeatMode.afterDone) ...[
              Text(l.afterDoneGap, style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              _Stepper(
                value: gapInWeeks ? gapDays ~/ 7 : gapDays,
                min: 1,
                max: gapInWeeks ? 52 : 366,
                label: (n) => gapInWeeks ? l.unitWeeks(n) : l.unitDays(n),
                onChanged: (n) =>
                    setState(() => gapDays = gapInWeeks ? n * 7 : n),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.afterDoneWeeks),
                value: gapInWeeks,
                onChanged: (v) => setState(() {
                  gapInWeeks = v;
                  gapDays = v
                      ? ((gapDays / 7).ceil().clamp(1, 52)) * 7
                      : gapDays;
                }),
              ),
            ] else ...[
              Row(
                children: [
                  Text(l.repeatEvery, style: theme.textTheme.titleSmall),
                  const SizedBox(width: 12),
                  _Stepper(
                    value: interval,
                    min: 1,
                    max: 99,
                    label: (n) => '$n',
                    onChanged: (n) => setState(() => interval = n),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<RepeatFrequency>(
                      initialValue: frequency,
                      items: [
                        for (final fr in RepeatFrequency.values)
                          DropdownMenuItem(
                            value: fr,
                            child: Text(switch (fr) {
                              RepeatFrequency.daily => l.unitDays(interval),
                              RepeatFrequency.weekly => l.unitWeeks(interval),
                              RepeatFrequency.monthly => l.unitMonths(interval),
                              RepeatFrequency.yearly => l.unitYears(interval),
                            }),
                          ),
                      ],
                      onChanged: (v) => setState(() {
                        frequency = v ?? frequency;
                        if (!patterns.contains(pattern)) {
                          pattern = MonthlyPattern.dayOfMonth;
                        }
                      }),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (frequency == RepeatFrequency.weekly) ...[
                Text(l.repeatOnDays, style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var day = 1; day <= 7; day++)
                      FilterChip(
                        label: Text(f.weekdayShort(day)),
                        selected: weekdays.contains(day),
                        onSelected: (on) => setState(() {
                          if (on) {
                            weekdays = {...weekdays, day};
                          } else {
                            weekdays = {...weekdays}..remove(day);
                          }
                        }),
                      ),
                  ],
                ),
                if (weekdays.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      l.errWeekdays,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
              ],
              if (frequency == RepeatFrequency.monthly ||
                  frequency == RepeatFrequency.yearly)
                RadioGroup<MonthlyPattern>(
                  groupValue: pattern,
                  onChanged: (v) => setState(() => pattern = v ?? pattern),
                  child: Column(
                    children: [
                      for (final p in patterns)
                        RadioListTile<MonthlyPattern>(
                          contentPadding: EdgeInsets.zero,
                          value: p,
                          title: Text(_patternLabel(p)),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              Text(l.endsLabel, style: theme.textTheme.titleSmall),
              RadioGroup<_End>(
                groupValue: end,
                onChanged: (v) => setState(() => end = v ?? end),
                child: Column(
                  children: [
                    RadioListTile<_End>(
                      contentPadding: EdgeInsets.zero,
                      value: _End.never,
                      title: Text(l.endsNever),
                    ),
                    RadioListTile<_End>(
                      contentPadding: EdgeInsets.zero,
                      value: _End.date,
                      title: Text(l.endsOnDate),
                      subtitle: end == _End.date
                          ? Text(f.fullDate(until))
                          : null,
                      secondary: end == _End.date
                          ? IconButton(
                              icon: const Icon(Icons.edit_calendar_outlined),
                              onPressed: () async {
                                final picked = await pickDate(
                                  context,
                                  until,
                                  first: widget.anchor,
                                );
                                if (picked != null) {
                                  setState(() => until = picked);
                                }
                              },
                            )
                          : null,
                    ),
                    RadioListTile<_End>(
                      contentPadding: EdgeInsets.zero,
                      value: _End.count,
                      title: Text(
                        end == _End.count
                            ? l.endsAfterTimes(count)
                            : l.endsAfterCount,
                      ),
                      secondary: end == _End.count
                          ? _Stepper(
                              value: count,
                              min: 1,
                              max: 999,
                              label: (n) => '$n',
                              onChanged: (n) => setState(() => count = n),
                            )
                          : null,
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              mode == EventRepeatMode.afterDone
                  ? l.summaryAfterDone(gapDays)
                  : (valid ? ruleSummary(l, f, _rule()) : ''),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                TextButton(
                  onPressed: () =>
                      Navigator.pop(context, const RepeatChoice.none()),
                  child: Text(l.repeatOnce),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: valid
                      ? () => Navigator.pop(
                          context,
                          mode == EventRepeatMode.afterDone
                              ? RepeatChoice.afterDone(gapDays)
                              : RepeatChoice.schedule(_rule()),
                        )
                      : null,
                  child: Text(l.done),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.value,
    required this.min,
    required this.max,
    required this.label,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final String Function(int) label;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton.outlined(
        visualDensity: VisualDensity.compact,
        onPressed: value > min ? () => onChanged(value - 1) : null,
        icon: const Icon(Icons.remove, size: 18),
      ),
      ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 36),
        child: Text(
          label(value),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
      IconButton.outlined(
        visualDensity: VisualDensity.compact,
        onPressed: value < max ? () => onChanged(value + 1) : null,
        icon: const Icon(Icons.add, size: 18),
      ),
    ],
  );
}
