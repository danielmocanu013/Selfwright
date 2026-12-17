import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/context.dart';
import '../../../../app/providers.dart';
import '../../../../app/reminder_permissions.dart';
import '../../../../app/style.dart';
import '../../../../core/time/local_date.dart';
import '../../../../core/time/time_zones.dart';
import '../../data/planner_repository.dart';
import '../../domain/event.dart';
import '../../domain/occurrence.dart';
import '../../planner_providers.dart';
import '../actions.dart';
import '../labels.dart';
import 'draft.dart';
import 'pickers.dart';
import 'reminder_picker.dart';
import 'repeat_sheet.dart';

/// The editable summary every creation path ends on, and the editor for
/// existing items. Derived fields show why they have their value.
class ReviewCardPage extends ConsumerStatefulWidget {
  const ReviewCardPage({super.key, required this.initial, this.occurrence});

  final EventFields initial;

  /// Set when editing an existing occurrence.
  final Occurrence? occurrence;

  @override
  ConsumerState<ReviewCardPage> createState() => _ReviewCardPageState();
}

class _ReviewCardPageState extends ConsumerState<ReviewCardPage> {
  late EventFields fields = tidy(widget.initial);
  late final EventKind initialKind = PlannerEvent(widget.initial).kind;
  late final _title = TextEditingController(text: widget.initial.title);
  late final _details = TextEditingController(text: widget.initial.description);
  final _tag = TextEditingController();
  bool _showErrors = false;
  bool _saving = false;
  bool _exactAllowed = true;

  bool get _editing => widget.occurrence != null;

  @override
  void initState() {
    super.initState();
    ref.read(notificationGatewayProvider).canScheduleExact().then((v) {
      if (mounted) setState(() => _exactAllowed = v);
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _details.dispose();
    _tag.dispose();
    super.dispose();
  }

  EventFields get _current =>
      fields.copyWith(title: _title.text, description: _details.text);

  void _update(EventFields Function(EventFields) change) =>
      setState(() => fields = tidy(change(_current)));

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = ref.watch(formatsProvider);
    final theme = Theme.of(context);
    final current = _current;
    final event = PlannerEvent(current);
    final issues = validateEvent(current);
    final repeat = repeatSummary(l, f, current);
    final today = ref.watch(todayProvider);
    final lateNote =
        !_exactAllowed &&
            current.reminders.isNotEmpty &&
            defaultTargetPlatform == TargetPlatform.android
        ? Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Text(
              l.remindersLate,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          )
        : null;

    return Scaffold(
      appBar: AppBar(
        leading: const CloseButton(),
        title: Text(_editing ? l.editPlanTitle : l.reviewTitle),
        actions: [
          TextButton(onPressed: _saving ? null : _save, child: Text(l.save)),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          TextField(
            key: const Key('review-title'),
            controller: _title,
            autofocus: !_editing && widget.initial.title.isEmpty,
            textCapitalization: TextCapitalization.sentences,
            style: theme.textTheme.titleLarge,
            decoration: InputDecoration(
              hintText: l.qTitleHint,
              errorText:
                  _showErrors && issues.contains(ValidationIssue.titleRequired)
                  ? l.errTitle
                  : null,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _details,
            minLines: 1,
            maxLines: 5,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(hintText: l.qDetailsHint),
          ),
          const SizedBox(height: 16),
          _Card(
            children: [
              _Row(
                icon: Icons.calendar_today_outlined,
                label: l.fieldDay,
                value: current.date == null
                    ? l.whenAsap
                    : relativeDay(l, f, current.date!, today),
                onTap: _editDay,
              ),
              if (current.date == null)
                _Row(
                  icon: Icons.event_busy_outlined,
                  label: l.fieldDeadline,
                  value: current.deadline == null
                      ? l.deadlineNone
                      : relativeDay(l, f, current.deadline!, today),
                  onTap: _editDeadline,
                  trailing: current.deadline == null
                      ? null
                      : IconButton(
                          tooltip: l.deadlineNone,
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: () =>
                              _update((x) => x.copyWith(deadline: null)),
                        ),
                ),
              if (current.date != null)
                _Row(
                  icon: Icons.schedule,
                  label: l.fieldTime,
                  value: current.startMinute == null
                      ? l.noTime
                      : f.time(current.startMinute!),
                  onTap: _editTime,
                  trailing: current.startMinute == null
                      ? null
                      : IconButton(
                          tooltip: l.timeAnyTime,
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: () =>
                              _update((x) => x.copyWith(startMinute: null)),
                        ),
                ),
              if (current.isTimed)
                _Row(
                  icon: Icons.timelapse,
                  label: l.fieldDuration,
                  value: durationText(l, current.effectiveDuration),
                  onTap: _editDuration,
                ),
              if (current.date != null)
                _Row(
                  icon: Icons.repeat,
                  label: l.fieldRepeat,
                  value: repeat ?? l.repeatOnce,
                  onTap: _editRepeat,
                ),
            ],
          ),
          const SizedBox(height: 12),
          _Card(
            children: [
              _Row(
                icon: event.kind == EventKind.routine
                    ? Icons.view_week_outlined
                    : Icons.task_alt,
                label: l.fieldKind,
                value: kindText(l, event.kind),
                detail: kindReasonText(l, kindReason(current)),
                trailing: isRoutineEligible(current)
                    ? SegmentedButton<EventKind>(
                        showSelectedIcon: false,
                        segments: [
                          ButtonSegment(
                            value: EventKind.routine,
                            label: Text(l.kindRoutine),
                          ),
                          ButtonSegment(
                            value: EventKind.plan,
                            label: Text(l.kindPlan),
                          ),
                        ],
                        selected: {event.kind},
                        onSelectionChanged: (s) => _update(
                          (x) => x.copyWith(
                            userKind: s.first == EventKind.plan
                                ? EventKind.plan
                                : null,
                          ),
                        ),
                      )
                    : null,
              ),
              if (_editing &&
                  initialKind == EventKind.routine &&
                  event.kind == EventKind.plan &&
                  !isRoutineEligible(current))
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Text(
                    l.kindChangedSnack,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.tertiary,
                    ),
                  ),
                ),
              SwitchListTile(
                key: const Key('review-checkable'),
                secondary: const Icon(Icons.check_box_outlined),
                title: Text(l.fieldCheckable),
                subtitle: Text(
                  checkableReasonText(l, checkableReason(current)),
                ),
                value: event.checkable,
                onChanged: current.repeatsAfterDone
                    ? null
                    : (v) => _update((x) => x.copyWith(userCheckable: v)),
              ),
              if (current.userCheckable != null && !current.repeatsAfterDone)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 60, bottom: 8),
                    child: TextButton(
                      onPressed: () =>
                          _update((x) => x.copyWith(userCheckable: null)),
                      child: Text(l.useSuggestion),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (current.date == null && current.deadline != null)
            _Card(
              children: [
                _Row(
                  icon: Icons.notifications_outlined,
                  label: l.fieldReminders,
                  value: current.reminders.isEmpty
                      ? l.remindNone
                      : reminderText(l, f, current.reminders.first),
                  onTap: _editDailyReminder,
                  trailing: current.reminders.isEmpty
                      ? null
                      : IconButton(
                          tooltip: l.remindNone,
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: () =>
                              _update((x) => x.copyWith(reminders: const [])),
                        ),
                ),
                ?lateNote,
              ],
            ),
          if (current.date != null)
            _Card(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                  child: Text(
                    l.fieldReminders,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final option in reminderPresets(
                        timed: current.isTimed,
                      ))
                        FilterChip(
                          label: Text(reminderText(l, f, option)),
                          selected: current.reminders.contains(option),
                          onSelected: (on) => _update(
                            (x) => x.copyWith(
                              // Parenthesised: a cascade binds looser than
                              // the conditional and would apply to both arms.
                              reminders: on
                                  ? [...x.reminders, option]
                                  : ([...x.reminders]..remove(option)),
                            ),
                          ),
                        ),
                      // Custom reminders show as removable chips.
                      for (final custom in current.reminders)
                        if (!reminderPresets(timed: current.isTimed)
                            .contains(custom))
                          InputChip(
                            key: Key('reminder-${custom.encode()}'),
                            label: Text(reminderText(l, f, custom)),
                            selected: true,
                            showCheckmark: false,
                            onDeleted: () => _update(
                              (x) => x.copyWith(
                                reminders: [...x.reminders]..remove(custom),
                              ),
                            ),
                          ),
                      ActionChip(
                        key: const Key('reminder-custom'),
                        avatar: const Icon(Icons.add, size: 18),
                        label: Text(l.reminderCustom),
                        onPressed: _addCustomReminder,
                      ),
                    ],
                  ),
                ),
                ?lateNote,
              ],
            ),
          const SizedBox(height: 12),
          _Card(
            children: [
              _Row(
                icon: Icons.flag_outlined,
                label: l.fieldImportance,
                trailing: SegmentedButton<Importance>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: Importance.normal,
                      label: Text(l.importanceNormal),
                    ),
                    ButtonSegment(
                      value: Importance.high,
                      label: Text(l.importanceHigh),
                    ),
                  ],
                  selected: {current.importance},
                  onSelectionChanged: (s) =>
                      _update((x) => x.copyWith(importance: s.first)),
                ),
              ),
              if (current.isTimed)
                _Row(
                  icon: Icons.public,
                  label: l.fieldTimeZone,
                  value:
                      current.timeMode == TimeMode.fixed &&
                          current.timeZone != null
                      ? l.timeModeFixed(current.timeZone!.replaceAll('_', ' '))
                      : l.timeModeFloating,
                  onTap: _editTimeMode,
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.fieldTags, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final tag in current.tags)
                          InputChip(
                            label: Text('#$tag'),
                            onDeleted: () => _update(
                              (x) => x.copyWith(tags: [...x.tags]..remove(tag)),
                            ),
                          ),
                      ],
                    ),
                    TextField(
                      controller: _tag,
                      decoration: InputDecoration(
                        hintText: l.tagsHint,
                        isDense: true,
                      ),
                      onSubmitted: _addTag,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_showErrors && issues.isNotEmpty) ...[
            const SizedBox(height: 16),
            for (final issue in issues)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  validationText(l, issue),
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
          ],
          const SizedBox(height: 24),
          FilledButton(
            key: const Key('review-save'),
            onPressed: _saving ? null : _save,
            child: Text(l.save),
          ),
        ],
      ),
    );
  }

  void _addTag(String raw) {
    final tag = raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '-');
    _tag.clear();
    if (tag.isEmpty || fields.tags.contains(tag)) return;
    _update((x) => x.copyWith(tags: [...x.tags, tag]));
  }

  Future<void> _editDay() async {
    final l = context.l10n;
    final today = ref.read(todayProvider);
    final weekStart = ref.read(profileSettingsProvider).weekStart;
    final result = await showAppSheet<(bool, LocalDate?)>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.bolt_outlined),
              title: Text(l.whenAsap),
              onTap: () => Navigator.pop(context, (true, null)),
            ),
            ListTile(
              leading: const Icon(Icons.today_outlined),
              title: Text(l.today),
              onTap: () => Navigator.pop(context, (true, today)),
            ),
            ListTile(
              leading: const Icon(Icons.wb_sunny_outlined),
              title: Text(l.tomorrow),
              onTap: () => Navigator.pop(context, (true, today.addDays(1))),
            ),
            ListTile(
              leading: const Icon(Icons.weekend_outlined),
              title: Text(l.chipThisWeekend),
              onTap: () => Navigator.pop(context, (true, thisWeekend(today))),
            ),
            ListTile(
              leading: const Icon(Icons.next_week_outlined),
              title: Text(l.chipNextWeek),
              onTap: () =>
                  Navigator.pop(context, (true, nextWeek(today, weekStart))),
            ),
            ListTile(
              leading: const Icon(Icons.edit_calendar_outlined),
              title: Text(l.chipPickDate),
              onTap: () => Navigator.pop(context, (false, null)),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (result == null || !mounted) return;
    var day = result.$2;
    if (!result.$1) {
      day = await pickDate(context, fields.date ?? today);
      if (day == null) return;
    }
    // A deadline's daily reminder says nothing about the new day's.
    final keepDefaults =
        fields.date == null && fields.reminders.every((r) => r.isDaily);
    _update((x) {
      var next = x.withDate(day);
      if (keepDefaults && day != null) {
        next = withDefaultReminders(
          next,
          ref.read(profileSettingsProvider).defaultReminder,
        );
      }
      return next;
    });
  }

  Future<void> _editDeadline() async {
    final today = ref.read(todayProvider);
    final current = fields.deadline;
    final picked = await pickDate(
      context,
      current ?? today.addDays(1),
      first: current == null ? today : LocalDate.min(current, today),
    );
    if (picked == null) return;
    _update((x) {
      final next = x.copyWith(deadline: picked);
      return current != null
          ? next
          : withDefaultReminders(
              next,
              ref.read(profileSettingsProvider).defaultReminder,
            );
    });
  }

  Future<void> _editDailyReminder() async {
    final current = fields.reminders.isEmpty ? null : fields.reminders.first;
    final picked = await pickTime(
      context,
      current?.minuteOfDay ?? defaultDeadlineReminderMinute,
    );
    if (picked != null) {
      _update((x) => x.copyWith(reminders: [ReminderOffset.daily(at: picked)]));
    }
  }

  Future<void> _editTime() async {
    final picked = await pickTime(context, fields.startMinute);
    if (picked == null) return;
    final wasUntimed = fields.startMinute == null;
    _update((x) {
      final next = x.copyWith(startMinute: picked);
      return wasUntimed
          ? withTimeAdded(
              next,
              ref.read(profileSettingsProvider).defaultReminder,
            )
          : next;
    });
  }

  Future<void> _addCustomReminder() async {
    final picked = await pickCustomReminder(context, timed: _current.isTimed);
    if (picked == null) return;
    _update(
      (x) => x.reminders.contains(picked)
          ? x
          : x.copyWith(reminders: [...x.reminders, picked]),
    );
  }

  Future<void> _editDuration() async {
    final l = context.l10n;
    final picked = await showAppSheet<int>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in const [15, 30, 60, 120])
                ChoiceChip(
                  label: Text(durationText(l, m)),
                  selected: fields.effectiveDuration == m,
                  onSelected: (_) => Navigator.pop(context, m),
                ),
              ActionChip(
                label: Text(l.durationCustom),
                onPressed: () async {
                  final custom = await pickDuration(
                    context,
                    fields.effectiveDuration,
                  );
                  if (custom != null && context.mounted) {
                    Navigator.pop(context, custom);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) _update((x) => x.copyWith(durationMin: picked));
  }

  Future<void> _editRepeat() async {
    final anchor = fields.date;
    if (anchor == null) return;
    final choice = await showRepeatSheet(
      context,
      anchor: anchor,
      current: fields,
    );
    if (choice != null) _update(choice.applyTo);
  }

  Future<void> _editTimeMode() async {
    final l = context.l10n;
    final fixed = await showAppSheet<bool>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.flight_takeoff),
              title: Text(l.timeModeFloating),
              subtitle: Text(l.timeModeFloatingHint),
              onTap: () => Navigator.pop(context, false),
            ),
            ListTile(
              leading: const Icon(Icons.public),
              title: Text(
                l.timeModeFixed(
                  (fields.timeZone ?? TimeZones.localZone).replaceAll('_', ' '),
                ),
              ),
              subtitle: Text(l.timeModeFixedHint),
              onTap: () => Navigator.pop(context, true),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (fixed == null || !mounted) return;
    if (!fixed) {
      _update((x) => x.copyWith(timeMode: TimeMode.floating, timeZone: null));
      return;
    }
    final zone = await pickTimeZone(
      context,
      fields.timeZone ?? TimeZones.localZone,
    );
    if (zone != null) {
      _update((x) => x.copyWith(timeMode: TimeMode.fixed, timeZone: zone));
    }
  }

  Future<void> _save() async {
    final l = context.l10n;
    final next = tidy(
      _current.copyWith(
        title: _title.text.trim(),
        description: _details.text.trim(),
      ),
    );
    if (validateEvent(next).isNotEmpty) {
      setState(() => _showErrors = true);
      return;
    }
    setState(() => _saving = true);
    final repo = ref.read(plannerRepositoryProvider);
    try {
      final occurrence = widget.occurrence;
      if (occurrence == null) {
        await repo.create(next);
        if (mounted) showUndoSnack(context, l.savedSnack);
      } else {
        var scope = EditScope.allEvents;
        if (occurrence.event.repeatsOnCalendar) {
          final picked = await askScope(
            context,
            deleting: false,
            allowSingle: PlannerRepository.canEditSingle(occurrence, next),
          );
          if (picked == null) {
            setState(() => _saving = false);
            return;
          }
          scope = picked;
        }
        final undo = await repo.editOccurrence(occurrence, next, scope);
        if (mounted) showUndoSnack(context, l.savedSnack, undo);
      }
      if (next.reminders.isNotEmpty && mounted) {
        await ensureReminderPermissions(context, containerOf(context));
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ValidationFailure {
      setState(() {
        _showErrors = true;
        _saving = false;
      });
    }
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card.outlined(
    margin: EdgeInsets.zero,
    color: Theme.of(context).colorScheme.surfaceContainerLowest,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.label,
    this.value,
    this.detail,
    this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String? value;
  final String? detail;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (value != null)
                    Text(value!, style: theme.textTheme.bodyLarge),
                  if (detail != null)
                    Text(
                      detail!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}
