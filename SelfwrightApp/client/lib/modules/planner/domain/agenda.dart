import 'package:meta/meta.dart';

import '../../../core/time/local_date.dart';
import 'event.dart';
import 'occurrence.dart';
import 'snapshot.dart';

/// How far back missed repeating plans are looked for.
const overdueLookbackDays = 180;

/// A missed item in the Overdue section. Repeating plans carry only their
/// latest missed occurrence, with a count of how many were missed in a row.
@immutable
class OverdueEntry {
  const OverdueEntry(this.occurrence, {this.missedCount = 1});

  final Occurrence occurrence;
  final int missedCount;
}

/// Everything that is overdue at [now]:
///
/// * one-time items whose day has passed, or whose time has passed today;
/// * the latest missed occurrence of each repeating Plan, until it is done
///   or skipped;
/// * repeat-after-done items past their due date;
/// * "as soon as I can" items past their deadline.
///
/// Routines never become overdue: a missed routine stays on its own day.
List<OverdueEntry> overdueAt(PlannerSnapshot snapshot, DateTime now) {
  final today = LocalDate.of(now);
  final entries = <OverdueEntry>[];
  for (final event in snapshot.events) {
    if (event.isAnytime) {
      final o = snapshot.find(event.id, null);
      if (o != null && o.pastDeadline(today)) entries.add(OverdueEntry(o));
      continue;
    }
    if (event.repeatsAfterDone) {
      final due = snapshot.nextDue(event);
      if (due != null && due < today) {
        final o = snapshot.find(event.id, due);
        if (o != null && !o.isResolved) entries.add(OverdueEntry(o));
      }
    } else if (event.repeatsOnCalendar) {
      if (event.kind != EventKind.plan) continue;
      final past = snapshot.ofEvent(
        event,
        today.addDays(-overdueLookbackDays),
        today.addDays(-1),
      )..sort((a, b) => a.instanceDate!.compareTo(b.instanceDate!));
      Occurrence? latest;
      var missed = 0;
      for (final o in past.reversed) {
        if (!o.checkable) continue;
        if (o.isResolved) break;
        if (o.date! >= today) continue; // Moved to today or later.
        latest ??= o;
        missed++;
      }
      if (latest != null) {
        entries.add(OverdueEntry(latest, missedCount: missed));
      }
    } else {
      final o = snapshot.find(event.id, null);
      if (o == null || !o.checkable || o.isResolved) continue;
      final passed =
          o.date! < today ||
          (o.date == today && o.isTimed && !o.end!.isAfter(now));
      if (passed) entries.add(OverdueEntry(o));
    }
  }
  entries.sort((a, b) {
    final x = a.occurrence;
    final y = b.occurrence;
    if (x.isHigh != y.isHigh) return x.isHigh ? -1 : 1;
    final byDay = (x.date ?? x.deadline!).compareTo(y.date ?? y.deadline!);
    if (byDay != 0) return byDay;
    return x.title.compareTo(y.title);
  });
  return entries;
}

enum DayTense { past, today, future }

/// The To-do panel for one day.
@immutable
class DayAgenda {
  const DayAgenda({
    required this.day,
    required this.tense,
    this.overdue = const [],
    this.due = const [],
    this.anytime = const [],
    this.done = const [],
  });

  final LocalDate day;
  final DayTense tense;

  /// Today only.
  final List<OverdueEntry> overdue;

  /// Untimed items dated this day that are not checked off. On past days
  /// the checkable ones among them were missed.
  final List<Occurrence> due;

  /// "As soon as I can" items not past a deadline. Today only.
  final List<Occurrence> anytime;

  /// Items checked off or skipped.
  final List<Occurrence> done;

  bool get isEmpty =>
      overdue.isEmpty && due.isEmpty && anytime.isEmpty && done.isEmpty;
}

DayAgenda dayAgenda(PlannerSnapshot snapshot, LocalDate day, DateTime now) {
  final today = LocalDate.of(now);
  final tense = day < today
      ? DayTense.past
      : (day == today ? DayTense.today : DayTense.future);
  final untimed = snapshot.on(day).where((o) => !o.isTimed).toList();
  final due = untimed.where((o) => !o.isResolved).toList()..sort(compareTodo);
  final done = <Occurrence>[
    ...untimed.where((o) => o.isResolved),
    for (final o in snapshot.anytime())
      if (o.isResolved && o.completion!.completedOn == day) o,
  ];
  if (tense != DayTense.today) {
    done.sort(compareTodo);
    return DayAgenda(day: day, tense: tense, due: due, done: done);
  }
  // Items cleared from Overdue today also count as done today.
  final seen = done.map((o) => o.key).toSet();
  for (final c in snapshot.allCompletions) {
    if (c.completedOn != today) continue;
    final o = snapshot.find(c.eventId, c.occurrenceDate);
    if (o == null || o.date == null || o.date! >= today) continue;
    if (seen.add(o.key)) done.add(o);
  }
  done.sort(compareTodo);
  final anytime =
      snapshot
          .anytime()
          .where((o) => !o.isResolved && !o.pastDeadline(today))
          .toList()
        ..sort(compareTodo);
  return DayAgenda(
    day: day,
    tense: tense,
    overdue: overdueAt(snapshot, now),
    due: due,
    anytime: anytime,
    done: done,
  );
}

/// To-do order: high importance first, then the manual drag order, then
/// time, then creation.
int compareTodo(Occurrence a, Occurrence b) {
  if (a.isHigh != b.isHigh) return a.isHigh ? -1 : 1;
  final aOrder = a.event.fields.sortOrder;
  final bOrder = b.event.fields.sortOrder;
  if (aOrder != bOrder) {
    if (aOrder == null) return 1;
    if (bOrder == null) return -1;
    return aOrder.compareTo(bOrder);
  }
  final aTime = a.startMinute ?? -1;
  final bTime = b.startMinute ?? -1;
  if (aTime != bTime) return aTime.compareTo(bTime);
  return a.event.fields.createdAt.compareTo(b.event.fields.createdAt);
}

/// What the week strip and month grid show under a day.
@immutable
class DayMarker {
  const DayMarker({
    this.routines = 0,
    this.plans = 0,
    this.checkable = 0,
    this.resolved = 0,
  });

  final int routines;
  final int plans;
  final int checkable;
  final int resolved;

  bool get hasRoutine => routines > 0;
  bool get hasPlan => plans > 0;

  /// Every checkable item that day is checked off or skipped.
  bool get allDone => checkable > 0 && resolved == checkable;
}

Map<LocalDate, DayMarker> markersBetween(
  PlannerSnapshot snapshot,
  LocalDate from,
  LocalDate to,
) {
  final counts = <LocalDate, List<int>>{};
  for (final o in snapshot.between(from, to)) {
    final c = counts[o.date!] ??= [0, 0, 0, 0];
    if (o.kind == EventKind.routine) {
      c[0]++;
    } else {
      c[1]++;
    }
    if (o.checkable) {
      c[2]++;
      if (o.isResolved) c[3]++;
    }
  }
  return counts.map(
    (day, c) => MapEntry(
      day,
      DayMarker(routines: c[0], plans: c[1], checkable: c[2], resolved: c[3]),
    ),
  );
}

@immutable
class MonthTodoGroup {
  const MonthTodoGroup(this.day, this.items);

  final LocalDate day;
  final List<Occurrence> items;
}

@immutable
class MonthTodos {
  const MonthTodos({this.overdue = const [], this.groups = const []});

  final List<OverdueEntry> overdue;
  final List<MonthTodoGroup> groups;

  bool get isEmpty => overdue.isEmpty && groups.isEmpty;
}

/// Untimed to-dos from today to the end of the viewed month, grouped by
/// day, with Overdue pinned on top when the month includes today.
MonthTodos monthTodos(
  PlannerSnapshot snapshot,
  LocalDate month,
  DateTime now, {
  bool showCompleted = false,
}) {
  final today = LocalDate.of(now);
  final first = month.firstOfMonth;
  final last = month.lastOfMonth;
  if (last < today) {
    return const MonthTodos();
  }
  final from = LocalDate.max(first, today);
  final byDay = <LocalDate, List<Occurrence>>{};
  for (final o in snapshot.between(from, last)) {
    if (o.isTimed || !o.checkable) continue;
    if (o.isResolved && !showCompleted) continue;
    (byDay[o.date!] ??= []).add(o);
  }
  final groups = [
    for (final day in byDay.keys.toList()..sort())
      MonthTodoGroup(day, byDay[day]!..sort(compareTodo)),
  ];
  return MonthTodos(
    overdue: today.isWithin(first, last) ? overdueAt(snapshot, now) : const [],
    groups: groups,
  );
}
