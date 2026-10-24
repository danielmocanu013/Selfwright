import 'package:collection/collection.dart';

import '../../../core/modules/app_module.dart';
import '../../../core/time/local_date.dart';
import 'event.dart';
import 'occurrence.dart';
import 'snapshot.dart';

/// The sessions of a series between two dates, for attendance goals.
///
/// Counted in scheduled occurrences, like streaks: done is attended,
/// skipped is left out, and an open occurrence is missed once its day is
/// over. Occurrences that are not checked off at all do not count.
SessionCount seriesSessions(
  PlannerSnapshot snapshot,
  String seriesId,
  LocalDate from,
  LocalDate to,
  LocalDate today,
) {
  final ids = {for (final e in snapshot.eventsInSeries(seriesId)) e.id};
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
        break;
      case null:
        if (o.date! < today) {
          missed++;
        } else {
          upcoming++;
        }
    }
  }
  return SessionCount(attended: attended, missed: missed, upcoming: upcoming);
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
