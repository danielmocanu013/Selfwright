import 'package:meta/meta.dart';

import '../../../core/time/local_date.dart';
import 'occurrence.dart';
import 'snapshot.dart';

@immutable
class Streak {
  const Streak({required this.current, required this.best});

  static const none = Streak(current: 0, best: 0);

  final int current;
  final int best;
}

/// The streak of a repeating series, counted in scheduled occurrences, not
/// calendar days, so rest days never break it.
///
/// Done extends the streak, skipped pauses it, and missed ends it. Today's
/// occurrence cannot end it before the day is over. Returns null for
/// series that are not checkable or do not repeat.
Streak? seriesStreak(PlannerSnapshot snapshot, String seriesId, DateTime now) {
  final events = snapshot
      .eventsInSeries(seriesId)
      .where((e) => e.repeats && e.checkable && e.date != null)
      .toList();
  if (events.isEmpty) return null;
  final today = LocalDate.of(now);
  final first = events
      .map((e) => e.date!)
      .reduce((a, b) => LocalDate.min(a, b));
  if (first > today) return Streak.none;
  final ids = {for (final e in events) e.id};
  final history = [
    for (final o in snapshot.between(first, today))
      if (ids.contains(o.event.id) && o.checkable) o,
  ]..sort(_chronological);
  return streakOf(history, today);
}

/// The streak over occurrences already in order.
Streak streakOf(List<Occurrence> history, LocalDate today) {
  var current = 0;
  var best = 0;
  for (final o in history) {
    switch (o.completion?.status) {
      case CompletionStatus.done:
        current++;
        if (current > best) best = current;
      case CompletionStatus.skipped:
        break;
      case null:
        if (o.date! < today) current = 0;
    }
  }
  return Streak(current: current, best: best);
}

int _chronological(Occurrence a, Occurrence b) {
  final byDay = a.date!.compareTo(b.date!);
  if (byDay != 0) return byDay;
  return (a.startMinute ?? -1).compareTo(b.startMinute ?? -1);
}
