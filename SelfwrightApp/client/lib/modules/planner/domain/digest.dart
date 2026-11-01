import 'package:meta/meta.dart';

import '../../../core/time/local_date.dart';
import 'agenda.dart';
import 'event.dart';
import 'occurrence.dart';
import 'snapshot.dart';

/// What one morning's digest will list, projected from the data as it
/// stands. Rebuilt after every change, so it only goes stale when another
/// phone changed something that has not synced yet.
@immutable
class DayDigest {
  const DayDigest({
    required this.day,
    this.timed = const [],
    this.due = const [],
    this.overdue = const [],
    this.anytime = const [],
  });

  final LocalDate day;

  /// Timed plans and checkable routines, in time order.
  final List<Occurrence> timed;

  /// Untimed items dated that day.
  final List<Occurrence> due;

  /// What will be overdue at the start of that day if nothing changes.
  final List<OverdueEntry> overdue;

  /// The "as soon as I can" items still open and not past a deadline, in
  /// to-do order.
  final List<Occurrence> anytime;

  bool get isEmpty =>
      timed.isEmpty && due.isEmpty && overdue.isEmpty && anytime.isEmpty;
}

DayDigest digestFor(PlannerSnapshot snapshot, LocalDate day) {
  final occurrences = snapshot.on(day).where((o) => !o.isResolved).toList();
  return DayDigest(
    day: day,
    // The routine skeleton is no news; only routines you check off appear.
    timed: [
      for (final o in occurrences)
        if (o.isTimed && (o.kind == EventKind.plan || o.checkable)) o,
    ],
    due: [
      for (final o in occurrences)
        if (!o.isTimed) o,
    ]..sort(compareTodo),
    overdue: overdueAt(snapshot, day.atMinute(0)),
    anytime:
        snapshot
            .anytime()
            .where((o) => !o.isResolved && !o.pastDeadline(day))
            .toList()
          ..sort(compareTodo),
  );
}
