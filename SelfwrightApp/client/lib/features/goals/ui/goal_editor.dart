import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/context.dart';
import '../../../app/providers.dart';
import '../../../core/ids.dart';
import '../../../core/modules/app_module.dart';
import '../../../core/time/local_date.dart';
import '../../../modules/planner/domain/attendance.dart';
import '../../../modules/planner/planner_module.dart';
import '../../../modules/planner/planner_providers.dart';
import '../../../modules/planner/ui/creation/pickers.dart';
import '../domain/goal.dart';
import '../goals_providers.dart';

enum _Source { series, tag, all }

/// A goal in three questions: what to track, the target, and a name.
/// Repeating tasks make an attendance goal with an aim; a tag or
/// everything makes a goal with a number of check-offs.
class GoalEditorPage extends ConsumerStatefulWidget {
  const GoalEditorPage({super.key});

  @override
  ConsumerState<GoalEditorPage> createState() => _GoalEditorPageState();
}

class _GoalEditorPageState extends ConsumerState<GoalEditorPage> {
  /// The step of the aim for tasks with no schedule to count.
  static const _shareStep = 0.05;

  /// Above this many sessions, such as a year of them, the aim moves in fives.
  static const _manySessions = 60;

  int step = 0;
  _Source? source;

  /// The tasks an attendance goal follows, in the order picked.
  final seriesIds = <String>{};
  String? tag;
  GoalComparator comparator = GoalComparator.atLeast;
  int target = 3;
  GoalPeriod period = GoalPeriod.weekly;
  LocalDate? until;

  /// Attendance goals: the aim as a share of sessions, and the period the
  /// card shows. The aim is picked in sessions of that period; the share is
  /// what carries over to other periods.
  double share = 0.8;
  GoalPeriod shownPeriod = GoalPeriod.monthly;

  /// The days each picked task falls on, kept while the editor is open.
  final _schedules = <String, List<LocalDate>>{};
  final _name = TextEditingController();
  bool _nameEdited = false;

  bool get _attendance => source == _Source.series;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String _seriesTitles() {
    final snapshot = ref.read(plannerSnapshotProvider);
    return [
      for (final id in seriesIds) latestInSeries(snapshot, id)?.title ?? '',
    ].join(', ');
  }

  String _subject() {
    final l = context.l10n;
    return switch (source) {
      _Source.series => _seriesTitles(),
      _Source.tag => l.goalTagLabel(tag ?? ''),
      _ => l.goalEverything,
    };
  }

  String _periodWord([GoalPeriod? of]) {
    final l = context.l10n;
    final f = ref.read(formatsProvider);
    return switch (of ?? period) {
      GoalPeriod.daily => l.goalPeriodDay,
      GoalPeriod.weekly => l.goalPeriodWeek,
      GoalPeriod.monthly => l.goalPeriodMonth,
      GoalPeriod.yearly => l.goalPeriodYear,
      GoalPeriod.untilDate => l.periodByDate(
        f.shortDate(until ?? ref.read(todayProvider)),
      ),
    };
  }

  /// An attendance goal with what is picked so far.
  Goal _attendanceGoal({String title = '', double aim = 0}) {
    final snapshot = ref.read(plannerSnapshotProvider);
    // Starts with its first task, so sessions from before the goal was
    // made count too.
    final starts = seriesIds.map((id) => seriesStart(snapshot, id)).nonNulls;
    return Goal(
      id: newId(),
      title: title,
      module: PlannerModule.moduleId,
      measure: PlannerModule.completionsMeasure,
      filter: {
        'targets': [
          for (final id in seriesIds) {'seriesId': id},
        ],
      },
      aggregation: Aggregation.attendance,
      comparator: GoalComparator.atLeast,
      target: aim * 100,
      period: shownPeriod,
      start: starts.isEmpty
          ? ref.read(todayProvider)
          : starts.reduce(LocalDate.min),
      createdAt: ref.read(clockProvider)().toUtc(),
    );
  }

  /// The most sessions the picked tasks can have in a period of the kind
  /// shown: what the aim is set out of.
  int _possibleSessions() {
    final snapshot = ref.read(plannerSnapshotProvider);
    return mostSessionsInPeriod(_attendanceGoal(), [
      for (final id in seriesIds)
        ..._schedules.putIfAbsent(id, () => seriesSchedule(snapshot, id)),
    ], ref.read(profileSettingsProvider).weekStart);
  }

  int _aimCount(int possible) => math.max(1, sessionsForAim(share, possible));

  /// The aim as shown, which is what gets saved. With no schedule there is
  /// only the share.
  double get _shownShare {
    final possible = _possibleSessions();
    return possible == 0 ? share : _aimCount(possible) / possible;
  }

  void _toName() {
    if (!_nameEdited) {
      final l = context.l10n;
      _name.text = _attendance
          ? l.goalAttendanceNameDefault(
              _subject(),
              ref.read(formatsProvider).percent(_shownShare),
            )
          : l.goalNameDefault(_subject(), target, _periodWord());
    }
    setState(() => step = 2);
  }

  Future<void> _save() async {
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final today = ref.read(todayProvider);
    final snapshot = ref.read(plannerSnapshotProvider);
    final title = _name.text.trim().isEmpty ? _subject() : _name.text.trim();
    final createdAt = ref.read(clockProvider)().toUtc();
    final Goal goal;
    if (_attendance) {
      goal = _attendanceGoal(title: title, aim: _shownShare);
    } else {
      goal = Goal(
        id: newId(),
        title: title,
        module: PlannerModule.moduleId,
        measure: PlannerModule.completionsMeasure,
        filter: {if (source == _Source.tag) 'tag': tag},
        aggregation: Aggregation.count,
        comparator: comparator,
        target: target.toDouble(),
        period: period,
        start: today,
        end: period == GoalPeriod.untilDate
            ? (until ?? today.addDays(30))
            : null,
        createdAt: createdAt,
      );
    }
    await ref.read(goalRepositoryProvider).save(goal);

    // Picking a routine you never check off turns on check-ins for it.
    if (_attendance) {
      final repo = ref.read(plannerRepositoryProvider);
      final turnedOn = <String>[];
      for (final id in seriesIds) {
        final events = snapshot
            .eventsInSeries(id)
            .where((e) => !e.checkable)
            .toList();
        for (final e in events) {
          await repo.save(e.update((f) => f.copyWith(userCheckable: true)));
        }
        if (events.isNotEmpty) {
          turnedOn.add(latestInSeries(snapshot, id)?.title ?? '');
        }
      }
      if (turnedOn.isNotEmpty) {
        messenger.showSnackBar(
          SnackBar(content: Text(l.goalCheckinsOn(turnedOn.join(', ')))),
        );
      }
    }
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final title = [
      l.goalWhatTitle,
      _attendance ? l.goalAimTitle : l.goalHowOftenTitle,
      l.goalNameTitle,
    ][step];
    return PopScope(
      canPop: step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => step--);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: step == 0
              ? const CloseButton()
              : BackButton(onPressed: () => setState(() => step--)),
          title: Text(l.stepCounter(step + 1, 3)),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            children: [
              Text(title, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 20),
              ...switch (step) {
                0 => _what(context),
                1 => _attendance ? _aim(context) : _target(context),
                _ => _naming(context),
              },
            ],
          ),
        ),
        // Tasks are picked one or more at a time, so they need a way on.
        bottomNavigationBar: step == 0 && seriesIds.isNotEmpty
            ? SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                  child: FilledButton(
                    key: const Key('goal-series-next'),
                    onPressed: () => setState(() {
                      source = _Source.series;
                      step = 1;
                    }),
                    child: Text(l.goalSeriesNext(seriesIds.length)),
                  ),
                ),
              )
            : null,
      ),
    );
  }

  List<Widget> _what(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final snapshot = ref.watch(plannerSnapshotProvider);
    // One entry per repeating series, named after its latest part.
    final series = {
      for (final e in snapshot.events)
        if (e.repeats)
          e.seriesId: latestInSeries(snapshot, e.seriesId)?.title ?? e.title,
    };
    final tags = {for (final e in snapshot.events) ...e.fields.tags}.toList()
      ..sort();
    return [
      Text(l.goalPickSeries, style: theme.textTheme.titleSmall),
      const SizedBox(height: 2),
      Text(
        l.goalPickSeriesHint,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      const SizedBox(height: 8),
      if (series.isEmpty)
        Text(l.goalNoRepeating)
      else
        for (final entry in series.entries)
          ChoiceTile(
            key: Key('goal-series-${entry.value}'),
            icon: Icons.repeat,
            title: entry.value,
            selected: seriesIds.contains(entry.key),
            onTap: () => setState(() {
              source = _Source.series;
              if (!seriesIds.remove(entry.key)) seriesIds.add(entry.key);
            }),
          ),
      const SizedBox(height: 16),
      Text(l.goalPickTag, style: theme.textTheme.titleSmall),
      const SizedBox(height: 8),
      if (tags.isEmpty)
        Text(l.goalNoTags)
      else
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final t in tags)
              ChoiceChip(
                label: Text(l.goalTagLabel(t)),
                selected: source == _Source.tag && tag == t,
                onSelected: (_) => setState(() {
                  source = _Source.tag;
                  tag = t;
                  seriesIds.clear();
                  step = 1;
                }),
              ),
          ],
        ),
      const SizedBox(height: 16),
      ChoiceTile(
        icon: Icons.done_all,
        title: l.goalPickAll,
        selected: source == _Source.all,
        onTap: () => setState(() {
          source = _Source.all;
          seriesIds.clear();
          step = 1;
        }),
      ),
    ];
  }

  /// Attendance goals: how many sessions to aim for, and the period the
  /// card shows. The goal itself can be viewed by week, month and year.
  List<Widget> _aim(BuildContext context) {
    final l = context.l10n;
    final f = ref.watch(formatsProvider);
    final theme = Theme.of(context);
    final possible = _possibleSessions();
    final count = _aimCount(possible);
    final inSessions = possible > 0;
    final canLower = inSessions ? count > 1 : share > _shareStep + 1e-9;
    final canRaise = inSessions ? count < possible : share < 1 - 1e-9;
    final stride = possible > _manySessions ? 5 : 1;
    void step(int by) => setState(() {
      share = inSessions
          ? (count + by * stride).clamp(1, possible) / possible
          : (share + by * _shareStep).clamp(_shareStep, 1.0);
    });
    return [
      Text(
        l.goalAimBody,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      const SizedBox(height: 24),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton.outlined(
            key: const Key('goal-aim-minus'),
            onPressed: canLower ? () => step(-1) : null,
            icon: const Icon(Icons.remove),
          ),
          SizedBox(
            width: 200,
            child: Text(
              inSessions
                  ? l.goalProgress(f.number(count), f.number(possible))
                  : l.goalAttendance(f.percent(share)),
              key: const Key('goal-aim'),
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
          ),
          IconButton.outlined(
            key: const Key('goal-aim-plus'),
            onPressed: canRaise ? () => step(1) : null,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      if (inSessions) ...[
        const SizedBox(height: 4),
        Text(
          l.goalAimSessions(
            _periodWord(shownPeriod),
            f.percent(count / possible),
          ),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
      const SizedBox(height: 24),
      Text(l.goalShowPeriod, style: theme.textTheme.titleSmall),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (p, label) in [
            (GoalPeriod.weekly, l.goalTabWeek),
            (GoalPeriod.monthly, l.goalTabMonth),
            (GoalPeriod.yearly, l.goalTabYear),
          ])
            ChoiceChip(
              key: Key('goal-show-${p.name}'),
              label: Text(label),
              selected: shownPeriod == p,
              onSelected: (_) => setState(() => shownPeriod = p),
            ),
        ],
      ),
      const SizedBox(height: 32),
      FilledButton(
        key: const Key('goal-next'),
        onPressed: _toName,
        child: Text(l.next),
      ),
    ];
  }

  List<Widget> _target(BuildContext context) {
    final l = context.l10n;
    final f = ref.watch(formatsProvider);
    final today = ref.watch(todayProvider);
    return [
      SegmentedButton<GoalComparator>(
        segments: [
          ButtonSegment(
            value: GoalComparator.atLeast,
            label: Text(l.goalAtLeast),
          ),
          ButtonSegment(
            value: GoalComparator.atMost,
            label: Text(l.goalAtMost),
          ),
        ],
        selected: {comparator},
        onSelectionChanged: (s) => setState(() => comparator = s.first),
      ),
      const SizedBox(height: 20),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton.outlined(
            onPressed: target > 1 ? () => setState(() => target--) : null,
            icon: const Icon(Icons.remove),
          ),
          SizedBox(
            width: 140,
            child: Text(
              l.goalTimes(target),
              key: const Key('goal-target'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          IconButton.outlined(
            key: const Key('goal-target-plus'),
            onPressed: target < 999 ? () => setState(() => target++) : null,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      const SizedBox(height: 20),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        children: [
          for (final (p, label) in [
            (GoalPeriod.daily, l.goalPeriodDay),
            (GoalPeriod.weekly, l.goalPeriodWeek),
            (GoalPeriod.monthly, l.goalPeriodMonth),
          ])
            ChoiceChip(
              label: Text(label),
              selected: period == p,
              onSelected: (_) => setState(() => period = p),
            ),
          ChoiceChip(
            label: Text(
              period == GoalPeriod.untilDate && until != null
                  ? l.periodByDate(f.shortDate(until!))
                  : l.goalPeriodUntil,
            ),
            selected: period == GoalPeriod.untilDate,
            onSelected: (_) async {
              final picked = await pickDate(
                context,
                until ?? today.addDays(30),
                first: today,
              );
              if (picked != null) {
                setState(() {
                  period = GoalPeriod.untilDate;
                  until = picked;
                });
              }
            },
          ),
        ],
      ),
      const SizedBox(height: 32),
      FilledButton(
        key: const Key('goal-next'),
        onPressed: _toName,
        child: Text(l.next),
      ),
    ];
  }

  List<Widget> _naming(BuildContext context) {
    final l = context.l10n;
    return [
      TextField(
        key: const Key('goal-name'),
        controller: _name,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        onChanged: (_) => _nameEdited = true,
        onSubmitted: (_) => _save(),
      ),
      const SizedBox(height: 32),
      FilledButton(
        key: const Key('goal-save'),
        onPressed: _save,
        child: Text(l.goalSave),
      ),
    ];
  }
}
