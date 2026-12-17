import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/context.dart';
import '../../../../app/providers.dart';
import '../../../../app/style.dart';
import '../../domain/event.dart';
import '../labels.dart';
import 'pickers.dart';

/// Lets the person choose exactly when a reminder fires: a span before the
/// start, such as 25 minutes or 2 days, or a day and time, such as "the
/// day before at 20:00". Untimed items only get the second kind.
Future<ReminderOffset?> pickCustomReminder(
  BuildContext context, {
  required bool timed,
}) => showAppSheet<ReminderOffset>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  builder: (_) => _CustomReminderSheet(timed: timed),
);

enum _Mode { before, dayAt }

enum _Unit { minutes, hours, days }

class _CustomReminderSheet extends ConsumerStatefulWidget {
  const _CustomReminderSheet({required this.timed});

  final bool timed;

  @override
  ConsumerState<_CustomReminderSheet> createState() =>
      _CustomReminderSheetState();
}

class _CustomReminderSheetState extends ConsumerState<_CustomReminderSheet> {
  late _Mode mode = widget.timed ? _Mode.before : _Mode.dayAt;
  final _amount = TextEditingController(text: '30');
  _Unit unit = _Unit.minutes;
  int daysBefore = 1;
  int minute = 20 * 60;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  int get amount => int.tryParse(_amount.text) ?? 0;

  /// The chosen reminder, or null while the choice is out of range.
  ReminderOffset? get result {
    if (mode == _Mode.before) {
      final minutes =
          amount *
          switch (unit) {
            _Unit.minutes => 1,
            _Unit.hours => 60,
            _Unit.days => 24 * 60,
          };
      if (amount < 1 || minutes > ReminderOffset.maxMinutesBefore) return null;
      return ReminderOffset.before(minutes);
    }
    if (daysBefore > ReminderOffset.maxDaysAhead) return null;
    return ReminderOffset.dayAt(daysBefore: daysBefore, at: minute);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = ref.watch(formatsProvider);
    final theme = Theme.of(context);
    final chosen = result;
    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(text, style: theme.textTheme.titleSmall),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.customReminderTitle, style: theme.textTheme.titleLarge),
            if (widget.timed) ...[
              const SizedBox(height: 16),
              SegmentedButton<_Mode>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: _Mode.before,
                    label: Text(l.customBeforeStart),
                  ),
                  ButtonSegment(
                    value: _Mode.dayAt,
                    label: Text(l.customAtTime),
                  ),
                ],
                selected: {mode},
                onSelectionChanged: (s) => setState(() => mode = s.first),
              ),
            ],
            if (mode == _Mode.before) ...[
              label(l.customHowLongBefore),
              Row(
                children: [
                  SizedBox(
                    width: 88,
                    child: TextField(
                      key: const Key('custom-amount'),
                      controller: _amount,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(5),
                      ],
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SegmentedButton<_Unit>(
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(
                          value: _Unit.minutes,
                          label: Text(l.unitMinutes(amount)),
                        ),
                        ButtonSegment(
                          value: _Unit.hours,
                          label: Text(l.unitHours(amount)),
                        ),
                        ButtonSegment(
                          value: _Unit.days,
                          label: Text(l.unitDays(amount)),
                        ),
                      ],
                      selected: {unit},
                      onSelectionChanged: (s) => setState(() => unit = s.first),
                    ),
                  ),
                ],
              ),
            ] else ...[
              label(l.customWhichDay),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    key: const Key('custom-on-day'),
                    label: Text(l.customOnTheDay),
                    selected: daysBefore == 0,
                    onSelected: (_) => setState(() => daysBefore = 0),
                  ),
                  ChoiceChip(
                    key: const Key('custom-day-before'),
                    label: Text(l.customDayBefore),
                    selected: daysBefore == 1,
                    onSelected: (_) => setState(() => daysBefore = 1),
                  ),
                  ChoiceChip(
                    key: const Key('custom-days-before'),
                    label: Text(l.customDaysBefore),
                    selected: daysBefore >= 2,
                    onSelected: (_) => setState(() {
                      if (daysBefore < 2) daysBefore = 2;
                    }),
                  ),
                ],
              ),
              if (daysBefore >= 2)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Row(
                    children: [
                      IconButton.outlined(
                        onPressed: daysBefore > 2
                            ? () => setState(() => daysBefore--)
                            : null,
                        icon: const Icon(Icons.remove, size: 18),
                      ),
                      Expanded(
                        child: Text(
                          l.remindDaysBefore(daysBefore),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      IconButton.outlined(
                        key: const Key('custom-days-plus'),
                        onPressed: daysBefore < ReminderOffset.maxDaysAhead
                            ? () => setState(() => daysBefore++)
                            : null,
                        icon: const Icon(Icons.add, size: 18),
                      ),
                    ],
                  ),
                ),
              label(l.customAtWhatTime),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  key: const Key('custom-time'),
                  onPressed: () async {
                    final picked = await pickTime(context, minute);
                    if (picked != null) setState(() => minute = picked);
                  },
                  icon: const Icon(Icons.schedule),
                  label: Text(f.time(minute)),
                ),
              ),
            ],
            const SizedBox(height: 20),
            Text(
              chosen == null ? l.customTooFar : reminderText(l, f, chosen),
              key: const Key('custom-preview'),
              style: theme.textTheme.bodyLarge?.copyWith(
                color: chosen == null
                    ? theme.colorScheme.error
                    : theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('custom-reminder-add'),
              onPressed: chosen == null
                  ? null
                  : () => Navigator.of(context).pop(chosen),
              child: Text(l.customAdd),
            ),
          ],
        ),
      ),
    );
  }
}
