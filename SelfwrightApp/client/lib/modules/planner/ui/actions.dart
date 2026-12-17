import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/context.dart';
import '../../../app/providers.dart';
import '../../../app/style.dart';
import '../../../core/time/local_date.dart';
import '../data/planner_repository.dart';
import '../domain/occurrence.dart';
import '../planner_providers.dart';
import 'creation/draft.dart';
import 'creation/guided_flow.dart';
import 'creation/pickers.dart';
import 'creation/review_card.dart';

/// The app-wide provider container. Actions use it instead of a widget's
/// ref, because the sheet or row that started them may close first.
ProviderContainer containerOf(BuildContext context) =>
    ProviderScope.containerOf(context, listen: false);

/// Asks which events a change applies to. [allowSingle] hides "This event"
/// for changes that only make sense for the series.
Future<EditScope?> askScope(
  BuildContext context, {
  required bool deleting,
  bool allowSingle = true,
}) {
  final l = context.l10n;
  return showAppSheet<EditScope>(
    context: context,
    useRootNavigator: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
            child: Text(
              deleting ? l.scopeDeleteTitle : l.scopeEditTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          if (allowSingle)
            ListTile(
              leading: const Icon(Icons.event_outlined),
              title: Text(l.scopeThis),
              onTap: () => Navigator.pop(context, EditScope.thisEvent),
            ),
          ListTile(
            leading: const Icon(Icons.east),
            title: Text(l.scopeFollowing),
            onTap: () => Navigator.pop(context, EditScope.thisAndFollowing),
          ),
          ListTile(
            leading: const Icon(Icons.event_repeat_outlined),
            title: Text(l.scopeAll),
            onTap: () => Navigator.pop(context, EditScope.allEvents),
          ),
          const SizedBox(height: 12),
        ],
      ),
    ),
  );
}

void showUndoSnack(BuildContext context, String message, [UndoAction? undo]) {
  final messenger = ScaffoldMessenger.of(context);
  final l = context.l10n;
  // Flutter keeps a message with an action until it's dismissed. Only
  // screen reader users need that; everyone else gets the usual timeout.
  final accessible = MediaQuery.accessibleNavigationOf(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        persist: accessible,
        showCloseIcon: accessible,
        action: undo == null
            ? null
            : SnackBarAction(label: l.undo, onPressed: () => undo()),
      ),
    );
}

Future<void> toggleDone(
  BuildContext context,
  ProviderContainer ref,
  Occurrence o,
) async {
  final repo = ref.read(plannerRepositoryProvider);
  final l = context.l10n;
  if (o.isResolved) {
    final undo = await repo.setStatus(o, null);
    if (context.mounted) showUndoSnack(context, l.actionUncheck, undo);
  } else {
    final undo = await repo.setStatus(o, CompletionStatus.done);
    if (context.mounted) showUndoSnack(context, l.checkedSnack, undo);
  }
}

Future<void> skipOccurrence(
  BuildContext context,
  ProviderContainer ref,
  Occurrence o,
) async {
  final undo = await ref
      .read(plannerRepositoryProvider)
      .setStatus(o, CompletionStatus.skipped);
  if (context.mounted) showUndoSnack(context, context.l10n.skippedSnack, undo);
}

Future<void> deleteOccurrence(
  BuildContext context,
  ProviderContainer ref,
  Occurrence o,
) async {
  var scope = EditScope.allEvents;
  if (o.event.repeatsOnCalendar) {
    final picked = await askScope(context, deleting: true);
    if (picked == null) return;
    scope = picked;
  }
  final undo = await ref
      .read(plannerRepositoryProvider)
      .deleteOccurrence(o, scope);
  if (context.mounted) showUndoSnack(context, context.l10n.deletedSnack, undo);
}

Future<void> moveOccurrence(
  BuildContext context,
  ProviderContainer ref,
  Occurrence o,
  LocalDate to,
) async {
  final undo = await ref.read(plannerRepositoryProvider).moveOccurrence(o, to);
  if (context.mounted) {
    showUndoSnack(
      context,
      context.l10n.movedSnack(ref.read(formatsProvider).shortDate(to)),
      undo,
    );
  }
}

Future<void> moveToPickedDate(
  BuildContext context,
  ProviderContainer ref,
  Occurrence o,
) async {
  final today = ref.read(todayProvider);
  final current = o.date ?? o.deadline;
  final picked = await pickDate(
    context,
    current != null && current >= today ? current : today,
  );
  if (picked != null && context.mounted) {
    await moveOccurrence(context, ref, o, picked);
  }
}

Future<void> openEditor(BuildContext context, Occurrence o) =>
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ReviewCardPage(initial: fieldsForOccurrence(o), occurrence: o),
      ),
    );

/// Starts the creation flow for the selected day, or for a timeline slot.
Future<void> startCreation(
  BuildContext context,
  ProviderContainer ref, {
  LocalDate? date,
  int? startMinute,
}) {
  final settings = ref.read(profileSettingsProvider);
  final draft = newDraft(
    now: ref.read(clockProvider)(),
    date: date ?? ref.read(plannerViewProvider).selected,
    startMinute: startMinute,
  );
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => settings.startWithFullForm
          ? ReviewCardPage(
              initial: withDefaultReminders(draft, settings.defaultReminder),
            )
          : GuidedCreationPage(initial: draft),
    ),
  );
}

/// Quick add: a title and Enter. On today's list it creates an "as soon as
/// I can" task; on another day's list, a to-do for that day.
Future<void> quickAdd(
  ProviderContainer ref,
  String title, {
  LocalDate? date,
}) async {
  final trimmed = title.trim();
  if (trimmed.isEmpty) return;
  final draft = newDraft(now: ref.read(clockProvider)(), date: date);
  await ref
      .read(plannerRepositoryProvider)
      .create(draft.copyWith(title: trimmed));
}
