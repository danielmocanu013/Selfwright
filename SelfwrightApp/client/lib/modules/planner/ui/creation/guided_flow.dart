import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/context.dart';
import '../../../../app/providers.dart';
import '../../../../core/recurrence/repeat_rule.dart';
import '../../../../core/time/local_date.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/event.dart';
import '../labels.dart';
import 'draft.dart';
import 'pickers.dart';
import 'reminder_picker.dart';
import 'repeat_sheet.dart';
import 'review_card.dart';

enum _Step {
  title,
  details,
  when,
  deadline,
  day,
  time,
  duration,
  repeat,
  deciding,
  remind,
  importance,
}

/// Creating an event as a short conversation, one question per screen. The
/// answers set the kind and checkability; the review card shows the result.
class GuidedCreationPage extends ConsumerStatefulWidget {
  const GuidedCreationPage({super.key, required this.initial});

  final EventFields initial;

  @override
  ConsumerState<GuidedCreationPage> createState() => _GuidedCreationPageState();
}

class _GuidedCreationPageState extends ConsumerState<GuidedCreationPage> {
  late EventFields fields = widget.initial;

  /// Null until "When does it need to happen?" is answered.
  bool? dated;
  bool remindersChosen = false;
  int index = 0;
  late final _title = TextEditingController(text: widget.initial.title);
  late final _details = TextEditingController(text: widget.initial.description);

  @override
  void initState() {
    super.initState();
    // Started from a timeline slot: the day is already decided.
    if (widget.initial.startMinute != null) dated = true;
  }

  @override
  void dispose() {
    _title.dispose();
    _details.dispose();
    super.dispose();
  }

  List<_Step> get steps => [
    _Step.title,
    _Step.details,
    _Step.when,
    if (dated ?? true) ...[
      _Step.day,
      _Step.time,
      if (fields.startMinute != null) _Step.duration,
      _Step.repeat,
      // Repeat-after-done items are always checked off.
      if (fields.startMinute != null && !fields.repeatsAfterDone)
        _Step.deciding,
      _Step.remind,
    ] else ...[
      _Step.deadline,
      if (fields.deadline != null) _Step.remind,
    ],
    _Step.importance,
  ];

  _Step get step => steps[index.clamp(0, steps.length - 1)];

  String get _defaultReminder =>
      ref.read(profileSettingsProvider).defaultReminder;

  EventFields _withText(EventFields f) =>
      f.copyWith(title: _title.text.trim(), description: _details.text.trim());

  void _set(EventFields Function(EventFields) change) =>
      setState(() => fields = tidy(change(fields)));

  void _next() {
    FocusScope.of(context).unfocus();
    if (index >= steps.length - 1) {
      _toReview();
    } else {
      setState(() => index++);
    }
  }

  void _back() {
    if (index == 0) {
      Navigator.of(context).pop();
    } else {
      setState(() => index--);
    }
  }

  void _toReview() {
    var result = tidy(_withText(fields));
    if (!remindersChosen) {
      result = withDefaultReminders(result, _defaultReminder);
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => ReviewCardPage(initial: result)),
    );
  }

  /// Answers and moves on, like tapping a chip.
  void _answer(EventFields Function(EventFields) change) {
    _set(change);
    _next();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final total = steps.length;
    return PopScope(
      canPop: index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: index == 0
              ? const CloseButton()
              : BackButton(onPressed: _back),
          title: Text(l.stepCounter(index + 1, total)),
          actions: [
            TextButton(
              key: const Key('skip-to-form'),
              onPressed: _toReview,
              child: Text(l.skipToForm),
            ),
            const SizedBox(width: 8),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(3),
            child: LinearProgressIndicator(
              value: (index + 1) / total,
              minHeight: 3,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
            ),
          ),
        ),
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: SingleChildScrollView(
              key: ValueKey(step),
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(_question(l), style: theme.textTheme.headlineSmall),
                  const SizedBox(height: 24),
                  ..._content(context),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _question(AppLocalizations l) => switch (step) {
    _Step.title => l.qTitle,
    _Step.details => l.qDetails,
    _Step.when => l.qWhen,
    _Step.deadline => l.qDeadline,
    _Step.day => l.qWhichDay,
    _Step.time => l.qTime,
    _Step.duration => l.qDuration,
    _Step.repeat => l.qRepeat,
    _Step.deciding =>
      fields.repeat != null ? l.qRoutineOrMust : l.qAttendOrDone,
    _Step.remind => fields.date == null ? l.qRemindDeadline : l.qRemind,
    _Step.importance => l.qImportance,
  };

  List<Widget> _content(BuildContext context) {
    final l = context.l10n;
    final f = ref.watch(formatsProvider);
    final today = ref.watch(todayProvider);
    switch (step) {
      case _Step.title:
        return [
          TextField(
            key: const Key('guided-title'),
            controller: _title,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            style: Theme.of(context).textTheme.titleLarge,
            decoration: InputDecoration(hintText: l.qTitleHint),
            onChanged: (_) => setState(() {}),
            onSubmitted: (v) {
              if (v.trim().isNotEmpty) _next();
            },
          ),
          const SizedBox(height: 24),
          FilledButton(
            key: const Key('guided-next'),
            onPressed: _title.text.trim().isEmpty ? null : _next,
            child: Text(l.next),
          ),
        ];
      case _Step.details:
        return [
          TextField(
            controller: _details,
            autofocus: true,
            minLines: 3,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(hintText: l.qDetailsHint),
          ),
          const SizedBox(height: 24),
          _NavRow(
            onSkip: () {
              _details.clear();
              _next();
            },
            onNext: _next,
          ),
        ];
      case _Step.when:
        return [
          ChoiceTile(
            key: const Key('when-day'),
            icon: Icons.calendar_today_outlined,
            title: l.whenOnDay,
            selected: dated == true,
            onTap: () {
              setState(() {
                dated = true;
                remindersChosen = false;
              });
              _set(
                (x) => x.date == null
                    ? x.copyWith(date: ref.read(todayProvider))
                    : x,
              );
              _next();
            },
          ),
          ChoiceTile(
            key: const Key('when-asap'),
            icon: Icons.bolt_outlined,
            title: l.whenAsap,
            selected: dated == false,
            onTap: () {
              setState(() {
                dated = false;
                remindersChosen = false;
              });
              _set((x) => x.copyWith(date: null));
              _next();
            },
          ),
        ];
      case _Step.deadline:
        final weekStart = ref.read(profileSettingsProvider).weekStart;
        final options = <(String, LocalDate)>[
          (l.tomorrow, today.addDays(1)),
          (l.chipThisWeekend, thisWeekend(today)),
          (l.chipNextWeek, nextWeek(today, weekStart)),
        ];
        return [
          ChoiceTile(
            key: const Key('deadline-none'),
            icon: Icons.bolt_outlined,
            title: l.deadlineNone,
            selected: fields.deadline == null,
            onTap: () => _answer((x) => x.copyWith(deadline: null)),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (label, day) in options)
                ChoiceChip(
                  label: Text(label),
                  selected: fields.deadline == day,
                  onSelected: (_) => _answer((x) => x.copyWith(deadline: day)),
                ),
              ActionChip(
                key: const Key('deadline-pick'),
                avatar: const Icon(Icons.edit_calendar_outlined, size: 18),
                label: Text(l.chipPickDate),
                onPressed: () async {
                  final picked = await pickDate(
                    context,
                    fields.deadline ?? today.addDays(1),
                    first: today,
                  );
                  if (picked != null) {
                    _answer((x) => x.copyWith(deadline: picked));
                  }
                },
              ),
            ],
          ),
        ];
      case _Step.day:
        final weekStart = ref.read(profileSettingsProvider).weekStart;
        final options = <(String, LocalDate)>[
          (l.today, today),
          (l.tomorrow, today.addDays(1)),
          (l.chipThisWeekend, thisWeekend(today)),
          (l.chipNextWeek, nextWeek(today, weekStart)),
        ];
        final chosen = fields.date ?? today;
        return [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (label, day) in options)
                ChoiceChip(
                  label: Text(label),
                  selected: chosen == day,
                  onSelected: (_) => _answer((x) => x.withDate(day)),
                ),
              ActionChip(
                avatar: const Icon(Icons.edit_calendar_outlined, size: 18),
                label: Text(l.chipPickDate),
                onPressed: () async {
                  final picked = await pickDate(context, chosen);
                  if (picked != null) _answer((x) => x.withDate(picked));
                },
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            f.longDate(chosen),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 24),
          FilledButton(onPressed: _next, child: Text(l.next)),
        ];
      case _Step.time:
        return [
          ChoiceTile(
            key: const Key('time-any'),
            icon: Icons.wb_twilight_outlined,
            title: l.timeAnyTime,
            selected: fields.startMinute == null,
            onTap: () => _answer((x) => x.copyWith(startMinute: null)),
          ),
          ChoiceTile(
            key: const Key('time-pick'),
            icon: Icons.schedule,
            title: fields.startMinute == null
                ? l.timePick
                : f.time(fields.startMinute!),
            selected: fields.startMinute != null,
            onTap: () async {
              final picked = await pickTime(context, fields.startMinute);
              if (picked != null) {
                _answer((x) => x.copyWith(startMinute: picked));
              }
            },
          ),
        ];
      case _Step.duration:
        return [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in const [15, 30, 60, 120])
                ChoiceChip(
                  label: Text(durationText(l, m)),
                  selected: fields.effectiveDuration == m,
                  onSelected: (_) => _answer((x) => x.copyWith(durationMin: m)),
                ),
              ActionChip(
                label: Text(l.durationCustom),
                onPressed: () async {
                  final m = await pickDuration(
                    context,
                    fields.effectiveDuration,
                  );
                  if (m != null) _answer((x) => x.copyWith(durationMin: m));
                },
              ),
            ],
          ),
          const SizedBox(height: 24),
          FilledButton(onPressed: _next, child: Text(l.next)),
        ];
      case _Step.repeat:
        final anchor = fields.date ?? today;
        final presets = <(String, RepeatRule)>[
          (l.repeatEveryDay, RepeatRule.daily()),
          (l.repeatWeekdays, RepeatRule.weekdays()),
          (
            l.repeatWeeklyOn(f.weekdayName(anchor.weekday)),
            RepeatRule.weekly(anchor),
          ),
          (l.repeatMonthlyOnDay(anchor.day), RepeatRule.monthly(anchor)),
        ];
        return [
          ChoiceTile(
            key: const Key('repeat-once'),
            title: l.repeatOnce,
            selected: !fields.repeats,
            onTap: () => _answer(
              (x) => x.copyWith(
                repeat: null,
                repeatMode: EventRepeatMode.calendar,
                repeatAfterDoneDays: null,
              ),
            ),
          ),
          for (final (label, rule) in presets)
            ChoiceTile(
              title: label,
              selected:
                  fields.repeatMode == EventRepeatMode.calendar &&
                  fields.repeat == rule,
              onTap: () => _answer(
                (x) => x.copyWith(
                  repeat: rule,
                  repeatMode: EventRepeatMode.calendar,
                ),
              ),
            ),
          ChoiceTile(
            icon: Icons.tune,
            title: l.repeatCustom,
            subtitle: repeatSummary(l, f, fields),
            onTap: () async {
              final choice = await showRepeatSheet(
                context,
                anchor: anchor,
                current: fields,
              );
              if (choice != null) _answer(choice.applyTo);
            },
          ),
        ];
      case _Step.deciding:
        final repeats = fields.repeat != null;
        return [
          ChoiceTile(
            key: const Key('decide-attend'),
            title: repeats ? l.answerRoutine : l.answerAttend,
            subtitle: repeats ? l.answerRoutineHint : l.answerAttendHint,
            selected: fields.intent == EventIntent.attend,
            onTap: () => _answer((x) => x.copyWith(intent: EventIntent.attend)),
          ),
          ChoiceTile(
            key: const Key('decide-accomplish'),
            title: repeats ? l.answerMust : l.answerGetDone,
            subtitle: repeats ? l.answerMustHint : l.answerGetDoneHint,
            selected: fields.intent == EventIntent.accomplish,
            onTap: () =>
                _answer((x) => x.copyWith(intent: EventIntent.accomplish)),
          ),
        ];
      case _Step.remind:
        if (fields.date == null) return _dailyReminderChoices(context);
        final suggested = withDefaultReminders(
          fields,
          _defaultReminder,
        ).reminders;
        final current = remindersChosen ? fields.reminders : suggested;
        final options = fields.startMinute == null
            ? const [ReminderOffset.morning]
            : const [
                ReminderOffset.atTime,
                ReminderOffset.tenMinutes,
                ReminderOffset.oneHour,
              ];
        void choose(List<ReminderOffset> value) {
          setState(() => remindersChosen = true);
          _answer((x) => x.copyWith(reminders: value));
        }

        final custom = current.length == 1 && !options.contains(current.first)
            ? current.first
            : null;
        return [
          ChoiceTile(
            key: const Key('remind-none'),
            icon: Icons.notifications_off_outlined,
            title: l.remindNone,
            selected: current.isEmpty,
            onTap: () => choose(const []),
          ),
          for (final option in options)
            ChoiceTile(
              icon: Icons.notifications_outlined,
              title: reminderText(l, f, option),
              selected: current.length == 1 && current.first == option,
              onTap: () => choose([option]),
            ),
          ChoiceTile(
            key: const Key('remind-custom'),
            icon: Icons.edit_notifications_outlined,
            title: l.reminderCustom,
            subtitle: custom == null ? null : reminderText(l, f, custom),
            selected: custom != null,
            onTap: () async {
              final picked = await pickCustomReminder(
                context,
                timed: fields.startMinute != null,
              );
              if (picked != null) choose([picked]);
            },
          ),
        ];
      case _Step.importance:
        return [
          ChoiceTile(
            key: const Key('importance-normal'),
            title: l.importanceNormal,
            selected: fields.importance == Importance.normal,
            onTap: () =>
                _answer((x) => x.copyWith(importance: Importance.normal)),
          ),
          ChoiceTile(
            key: const Key('importance-high'),
            icon: Icons.flag,
            title: l.importanceHigh,
            selected: fields.importance == Importance.high,
            onTap: () =>
                _answer((x) => x.copyWith(importance: Importance.high)),
          ),
        ];
    }
  }

  /// An item with a deadline is reminded every day until then, at a time
  /// picked for it.
  List<Widget> _dailyReminderChoices(BuildContext context) {
    final l = context.l10n;
    final f = ref.watch(formatsProvider);
    final suggested = withDefaultReminders(fields, _defaultReminder).reminders;
    final current = remindersChosen ? fields.reminders : suggested;
    final daily = current.isEmpty
        ? const ReminderOffset.daily(at: defaultDeadlineReminderMinute)
        : current.first;
    void choose(List<ReminderOffset> value) {
      setState(() => remindersChosen = true);
      _answer((x) => x.copyWith(reminders: value));
    }

    return [
      ChoiceTile(
        key: const Key('remind-none'),
        icon: Icons.notifications_off_outlined,
        title: l.remindNone,
        selected: current.isEmpty,
        onTap: () => choose(const []),
      ),
      ChoiceTile(
        key: const Key('remind-daily'),
        icon: Icons.notifications_outlined,
        title: reminderText(l, f, daily),
        selected: current.isNotEmpty,
        onTap: () => choose([daily]),
      ),
      ChoiceTile(
        key: const Key('remind-daily-time'),
        icon: Icons.schedule,
        title: l.timePick,
        onTap: () async {
          final picked = await pickTime(context, daily.minuteOfDay);
          if (picked != null) choose([ReminderOffset.daily(at: picked)]);
        },
      ),
    ];
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({required this.onSkip, required this.onNext});

  final VoidCallback onSkip;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      TextButton(onPressed: onSkip, child: Text(context.l10n.skip)),
      const Spacer(),
      FilledButton(onPressed: onNext, child: Text(context.l10n.next)),
    ],
  );
}
