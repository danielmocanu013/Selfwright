import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/context.dart';
import '../../../app/providers.dart';
import '../../../app/style.dart';
import '../../../app/theme.dart';
import '../../../core/device/device_settings.dart';
import '../../../core/modules/app_module.dart';
import '../../../core/time/local_date.dart';
import '../domain/agenda.dart';
import '../domain/occurrence.dart';
import '../planner_providers.dart';
import 'actions.dart';
import 'labels.dart';
import 'occurrence_sheet.dart';
import 'widgets.dart';

/// Overdue, today, anytime and done for the selected day, or the rest of
/// the month.
class TodoPanel extends ConsumerWidget {
  const TodoPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final view = ref.watch(plannerViewProvider);
    final scope = view.layout.todoScope;
    final scopes = SegmentedButton<TodoScope>(
      showSelectedIcon: false,
      style: const ButtonStyle(
        visualDensity: VisualDensity(horizontal: -2, vertical: -3),
      ),
      segments: [
        ButtonSegment(value: TodoScope.day, label: Text(l.todoScopeDay)),
        ButtonSegment(value: TodoScope.month, label: Text(l.todoScopeMonth)),
      ],
      selected: {scope},
      onSelectionChanged: (s) =>
          ref.read(plannerViewProvider.notifier).setTodoScope(s.first),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        // A narrow side panel drops the title; the day/month switch and
        // the tab bar already say what it is.
        final narrow = constraints.maxWidth < narrowPanelWidth;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                narrow ? 10 : 20,
                6,
                narrow ? 10 : 12,
                2,
              ),
              child: narrow
                  ? scopes
                  : Row(
                      children: [
                        Expanded(
                          child: Text(
                            l.panelTodo,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        scopes,
                      ],
                    ),
            ),
            Expanded(
              child: scope == TodoScope.day
                  ? _DayList(day: view.selected)
                  : _MonthList(month: view.selected),
            ),
          ],
        );
      },
    );
  }
}

class _DayList extends ConsumerStatefulWidget {
  const _DayList({required this.day});

  final LocalDate day;

  @override
  ConsumerState<_DayList> createState() => _DayListState();
}

class _DayListState extends ConsumerState<_DayList> {
  bool showDone = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final agenda = ref.watch(dayAgendaProvider(widget.day));
    final feed = ref
        .watch(feedItemsProvider((widget.day, widget.day)))
        .where((i) => i.startMinute == null)
        .toList();
    final planner = PlannerColors.of(context);
    final today = agenda.tense == DayTense.today;
    final past = agenda.tense == DayTense.past;
    final missed = past
        ? agenda.due.where((o) => o.checkable).toList()
        : const <Occurrence>[];
    final plain = past
        ? agenda.due.where((o) => !o.checkable).toList()
        : agenda.due;

    final slivers = <Widget>[
      SliverToBoxAdapter(
        child: _QuickAdd(day: widget.day, today: today),
      ),
      if (agenda.overdue.isNotEmpty) ...[
        SliverToBoxAdapter(
          child: SectionHeader(
            l.sectionOverdue,
            count: agenda.overdue.length,
            color: planner.overdue,
          ),
        ),
        SliverList.list(
          children: [
            for (final e in agenda.overdue)
              TodoRow(
                key: ValueKey('overdue-${e.occurrence.key}'),
                occurrence: e.occurrence,
                overdue: true,
                missedCount: e.missedCount,
              ),
          ],
        ),
      ],
      if (plain.isNotEmpty || feed.isNotEmpty) ...[
        SliverToBoxAdapter(
          child: SectionHeader(
            today ? l.sectionToday : l.sectionTodo,
            count: plain.length + feed.length,
          ),
        ),
        _ReorderableSection(items: plain, prefix: 'due'),
        SliverList.list(
          children: [for (final item in feed) FeedRow(item: item)],
        ),
      ],
      if (missed.isNotEmpty) ...[
        SliverToBoxAdapter(
          child: SectionHeader(
            l.sectionMissed,
            count: missed.length,
            color: planner.overdue,
          ),
        ),
        SliverList.list(
          children: [
            for (final o in missed)
              TodoRow(key: ValueKey('missed-${o.key}'), occurrence: o),
          ],
        ),
      ],
      if (agenda.anytime.isNotEmpty) ...[
        SliverToBoxAdapter(
          child: SectionHeader(l.sectionAnytime, count: agenda.anytime.length),
        ),
        _ReorderableSection(items: agenda.anytime, prefix: 'anytime'),
      ],
      if (agenda.done.isNotEmpty) ...[
        SliverToBoxAdapter(
          child: SectionHeader(
            l.sectionDone,
            count: agenda.done.length,
            trailing: IconButton(
              key: const Key('toggle-done'),
              visualDensity: VisualDensity.compact,
              icon: Icon(showDone ? Icons.expand_less : Icons.expand_more),
              onPressed: () => setState(() => showDone = !showDone),
            ),
          ),
        ),
        if (showDone)
          SliverList.list(
            children: [
              for (final o in agenda.done)
                TodoRow(key: ValueKey('done-${o.key}'), occurrence: o),
            ],
          ),
      ],
      if (agenda.isEmpty && feed.isEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            child: Text(
              today ? l.emptyTodoToday : l.emptyTodoDay,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      const SliverToBoxAdapter(child: SizedBox(height: 88)),
    ];
    return CustomScrollView(slivers: slivers);
  }
}

/// A section the user can reorder by long-pressing a row.
class _ReorderableSection extends ConsumerWidget {
  const _ReorderableSection({required this.items, required this.prefix});

  final List<Occurrence> items;
  final String prefix;

  @override
  Widget build(BuildContext context, WidgetRef ref) => SliverReorderableList(
    itemCount: items.length,
    onReorderItem: (from, to) {
      final list = [...items];
      list.insert(to, list.removeAt(from));
      ref.read(plannerRepositoryProvider).reorder(list, to);
    },
    itemBuilder: (context, i) => ReorderableDelayedDragStartListener(
      key: ValueKey('$prefix-${items[i].key}'),
      index: i,
      child: TodoRow(occurrence: items[i]),
    ),
  );
}

class _QuickAdd extends ConsumerStatefulWidget {
  const _QuickAdd({required this.day, required this.today});

  final LocalDate day;
  final bool today;

  @override
  ConsumerState<_QuickAdd> createState() => _QuickAddState();
}

class _QuickAddState extends ConsumerState<_QuickAdd> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _controller.text;
    if (text.trim().isEmpty) return;
    _controller.clear();
    await quickAdd(
      containerOf(context),
      text,
      date: widget.today ? null : widget.day,
    );
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = ref.watch(formatsProvider);
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < narrowPanelWidth;
        return Padding(
          padding: EdgeInsets.fromLTRB(narrow ? 8 : 16, 6, narrow ? 8 : 16, 2),
          child: TextField(
            key: const Key('quick-add'),
            controller: _controller,
            focusNode: _focus,
            textInputAction: TextInputAction.done,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              isDense: true,
              prefixIcon: const Icon(Icons.add),
              hintText: narrow
                  ? l.quickAddHintShort
                  : widget.today
                  ? l.quickAddHintToday
                  : l.quickAddHintDay(f.shortDate(widget.day)),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
            onSubmitted: (_) => _submit(),
          ),
        );
      },
    );
  }
}

/// One to-do. Swipe right to check it off; swipe left to move, skip or
/// delete it; tap for details.
class TodoRow extends ConsumerWidget {
  const TodoRow({
    super.key,
    required this.occurrence,
    this.overdue = false,
    this.missedCount = 1,
  });

  final Occurrence occurrence;
  final bool overdue;
  final int missedCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = ref.watch(formatsProvider);
    final theme = Theme.of(context);
    final planner = PlannerColors.of(context);
    final today = ref.watch(todayProvider);
    final o = occurrence;
    final dueDay = o.date ?? o.deadline;
    final showDeadline =
        !overdue && o.isAnytime && o.deadline != null && !o.isResolved;
    final subtitle = <String>[
      if (overdue && dueDay != null) relativeDay(l, f, dueDay, today),
      if (overdue && missedCount > 1) l.missedCount(missedCount),
      if (o.isTimed) f.time(o.startMinute!),
      if (showDeadline) deadlineText(l, f, o.deadline!, today),
    ];
    final row = InkWell(
      onTap: () => showOccurrenceSheet(context, o),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 2, 16, 2),
        child: Row(
          children: [
            if (o.checkable)
              CheckToggle(
                checked: o.isDone,
                skipped: o.isSkipped,
                onChanged: () => toggleDone(context, containerOf(context), o),
              )
            else
              Padding(
                padding: const EdgeInsets.all(10),
                child: Icon(
                  Icons.circle_outlined,
                  size: 14,
                  color: theme.colorScheme.outline,
                ),
              ),
            const SizedBox(width: 6),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      o.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        decoration: o.isDone
                            ? TextDecoration.lineThrough
                            : null,
                        color: o.isResolved
                            ? theme.colorScheme.onSurfaceVariant
                            : null,
                      ),
                    ),
                    if (subtitle.isNotEmpty)
                      Text(
                        subtitle.join(' · '),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: overdue
                              ? planner.overdue
                              : showDeadline && o.deadline == today
                              ? planner.high
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (o.isRepeating)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Icon(
                  Icons.repeat,
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            if (o.isHigh)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Icon(Icons.flag, size: 18, color: planner.high),
              ),
          ],
        ),
      ),
    );
    if (o.isResolved && !o.checkable) return row;
    return Dismissible(
      key: ValueKey('dismiss-${o.key}-${o.isResolved}'),
      background: _SwipeBackground(
        color: theme.colorScheme.primary,
        icon: o.isResolved ? Icons.undo : Icons.check,
        alignment: Alignment.centerLeft,
      ),
      secondaryBackground: _SwipeBackground(
        color: theme.colorScheme.secondary,
        icon: Icons.more_time,
        alignment: Alignment.centerRight,
      ),
      confirmDismiss: (direction) async {
        final container = containerOf(context);
        if (direction == DismissDirection.startToEnd) {
          if (o.checkable) await toggleDone(context, container, o);
        } else {
          await _swipeActions(context, container, o);
        }
        return false;
      },
      child: row,
    );
  }

  Future<void> _swipeActions(
    BuildContext context,
    ProviderContainer container,
    Occurrence o,
  ) async {
    final l = context.l10n;
    final today = container.read(todayProvider);
    final choice = await showAppSheet<String>(
      context: context,
      useRootNavigator: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (o.date != null || !o.isRepeating)
              ListTile(
                leading: const Icon(Icons.wb_sunny_outlined),
                title: Text(l.actionTomorrow),
                onTap: () => Navigator.pop(context, 'tomorrow'),
              ),
            ListTile(
              leading: const Icon(Icons.edit_calendar_outlined),
              title: Text(l.actionPickDate),
              onTap: () => Navigator.pop(context, 'pick'),
            ),
            if (o.isRepeating && o.checkable)
              ListTile(
                leading: const Icon(Icons.redo),
                title: Text(l.actionSkip),
                onTap: () => Navigator.pop(context, 'skip'),
              ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: Text(l.actionDelete),
              onTap: () => Navigator.pop(context, 'delete'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (choice == null || !context.mounted) return;
    switch (choice) {
      case 'tomorrow':
        final base = o.date != null && o.date! > today ? o.date! : today;
        await moveOccurrence(context, container, o, base.addDays(1));
      case 'pick':
        await moveToPickedDate(context, container, o);
      case 'skip':
        await skipOccurrence(context, container, o);
      case 'delete':
        await deleteOccurrence(context, container, o);
    }
  }
}

class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground({
    required this.color,
    required this.icon,
    required this.alignment,
  });

  final Color color;
  final IconData icon;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => Container(
    color: color.withValues(alpha: 0.14),
    alignment: alignment,
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: Icon(icon, color: color),
  );
}

/// A read-only item from another module, such as a bill.
class FeedRow extends ConsumerWidget {
  const FeedRow({super.key, required this.item});

  final FeedItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final modules = ref.watch(enabledModulesProvider);
    final module = modules.where((m) => m.id == item.moduleId).firstOrNull;
    final feed = feedFor(modules, item.moduleId);
    final theme = Theme.of(context);
    return ListTile(
      dense: true,
      leading: Icon(module?.icon ?? Icons.extension_outlined, size: 20),
      title: Text(
        item.title,
        style: theme.textTheme.bodyLarge?.copyWith(
          decoration: item.done ? TextDecoration.lineThrough : null,
        ),
      ),
      subtitle: module == null ? null : Text(l.fromModule(module.label(l))),
      trailing: item.actionLabel == null || item.done || feed == null
          ? null
          : TextButton(
              onPressed: () => feed.runAction(ref, item),
              child: Text(item.actionLabel!(l)),
            ),
      onTap: feed == null ? null : () => feed.open(context, ref, item),
    );
  }
}

class _MonthList extends ConsumerStatefulWidget {
  const _MonthList({required this.month});

  final LocalDate month;

  @override
  ConsumerState<_MonthList> createState() => _MonthListState();
}

class _MonthListState extends ConsumerState<_MonthList> {
  bool showCompleted = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = ref.watch(formatsProvider);
    final today = ref.watch(todayProvider);
    final planner = PlannerColors.of(context);
    final list = ref.watch(monthTodosProvider((widget.month, showCompleted)));
    final past = widget.month.lastOfMonth < today;
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                label: Text(l.showCompleted),
                selected: showCompleted,
                onSelected: (v) => setState(() => showCompleted = v),
              ),
            ),
          ),
        ),
        if (list.overdue.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: SectionHeader(
              l.sectionOverdue,
              count: list.overdue.length,
              color: planner.overdue,
            ),
          ),
          SliverList.list(
            children: [
              for (final e in list.overdue)
                TodoRow(
                  key: ValueKey('m-overdue-${e.occurrence.key}'),
                  occurrence: e.occurrence,
                  overdue: true,
                  missedCount: e.missedCount,
                ),
            ],
          ),
        ],
        for (final group in list.groups) ...[
          SliverToBoxAdapter(
            child: SectionHeader(
              relativeDay(l, f, group.day, today),
              count: group.items.length,
            ),
          ),
          SliverList.list(
            children: [
              for (final o in group.items)
                TodoRow(key: ValueKey('m-${o.key}'), occurrence: o),
            ],
          ),
        ],
        if (list.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                past ? l.monthTodoPast : l.monthTodoEmpty,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 88)),
      ],
    );
  }
}
