import 'dart:math' as math;

import 'package:collection/collection.dart';

import '../../../core/modules/app_module.dart';
import '../../../core/time/local_date.dart';
import 'event.dart';
import 'occurrence.dart';
import 'snapshot.dart';

/// The sessions of a series between two dates, for attendance goals.
///
/// Done is attended, an open occurrence is missed once its day is over, and
/// one skipped, removed or moved away can't be attended either. Occurrences
/// that are not checked off at all do not count. The whole period comes from
/// the schedule alone, including the days before the series started.
SessionCount seriesSessions(
  PlannerSnapshot snapshot,
  String seriesId,
  LocalDate from,
  LocalDate to,
  LocalDate today,
) {
  final parts = snapshot.eventsInSeries(seriesId);
  final ids = {for (final e in parts) e.id};
  if (ids.isEmpty) return SessionCount.none;
  var attended = 0;
  var missed = 0;
  var upcoming = 0;
  for (final o in snapshot.between(from, to)) {
    if (!ids.contains(o.event.id) || !o.checkable) continue;
    switch (o.completion?.status) {
      case CompletionStatus.done:
        attended++;
      case CompletionStatus.skipped:
        missed++;
      case null:
        if (o.date! < today) {
          missed++;
        } else {
          upcoming++;
        }
    }
  }
  final onCalendar = [
    for (final e in parts)
      if (e.checkable && e.repeatsOnCalendar && e.date != null) e,
  ];
  if (onCalendar.isEmpty) {
    return SessionCount(attended: attended, missed: missed, upcoming: upcoming);
  }
  var planned = 0;
  for (final e in onCalendar) {
    planned += e.fields.repeat!.datesBetween(e.date!, from, to).length;
  }
  final first = minBy(onCalendar, (PlannerEvent e) => e.date!)!;
  final beforeStart = first.fields.repeat!.datesBefore(first.date!, from, to);
  return SessionCount(
    attended: attended,
    missed: missed + math.max(0, planned - attended - missed - upcoming),
    upcoming: upcoming,
    whole: planned + beforeStart.length,
  );
}

/// The days a series is scheduled on from its newest part, for working out
/// the most sessions a period can hold. Eight years always include a leap
/// year and every kind of month. Only the schedule counts, not what happened
/// to its sessions or when it ends. Items that repeat after being done have
/// no schedule.
List<LocalDate> seriesSchedule(PlannerSnapshot snapshot, String seriesId) {
  final newest = maxBy(
    snapshot
        .eventsInSeries(seriesId)
        .where((e) => e.repeatsOnCalendar && e.date != null),
    (PlannerEvent e) => e.date!,
  );
  if (newest == null) return const [];
  final start = newest.date!;
  return newest.fields.repeat!
      .endingOn(null)
      .datesBetween(start, start, start.addMonths(8 * 12));
}

/// The newest part of a series, whose title names the whole series.
PlannerEvent? latestInSeries(PlannerSnapshot snapshot, String seriesId) =>
    maxBy(
      snapshot.eventsInSeries(seriesId),
      (PlannerEvent e) => e.fields.createdAt,
    );

/// The first day any part of a series is scheduled.
LocalDate? seriesStart(PlannerSnapshot snapshot, String seriesId) {
  LocalDate? first;
  for (final e in snapshot.eventsInSeries(seriesId)) {
    final date = e.date;
    if (date != null && (first == null || date < first)) first = date;
  }
  return first;
}
