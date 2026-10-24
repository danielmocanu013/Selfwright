import 'package:collection/collection.dart';

import '../../../core/time/local_date.dart';
import '../../../core/time/zone_converter.dart';
import 'event.dart';
import 'occurrence.dart';

export '../../../core/time/zone_converter.dart';

/// An immutable view of the Planner's data with occurrence expansion.
///
/// Occurrences are computed for the requested range only and cached per
/// month, so infinite series are never stored or fully expanded.
class PlannerSnapshot {
  PlannerSnapshot({
    required List<PlannerEvent> events,
    List<EventException> exceptions = const [],
    List<Completion> completions = const [],
    this.convertZone,
  }) : events = List.unmodifiable(events),
       _byId = {for (final e in events) e.id: e},
       _exceptions = _indexExceptions(exceptions),
       _completions = {
         for (final c in completions)
           occurrenceKey(c.eventId, c.occurrenceDate): c,
       },
       _completionsByEvent = groupBy(completions, (Completion c) => c.eventId)
           .map(
             (id, list) => MapEntry(
               id,
               list..sort((a, b) => a.completedAt.compareTo(b.completedAt)),
             ),
           ),
       _movedByTarget = groupBy(
         exceptions.where(
           (e) =>
               e.action != ExceptionAction.cancelled &&
               e.override.date != null &&
               e.override.date != e.occurrenceDate,
         ),
         (EventException e) => _monthKey(e.override.date!),
       ),
       allCompletions = List.unmodifiable(completions),
       allExceptions = List.unmodifiable(exceptions);

  static final empty = PlannerSnapshot(events: const []);

  final List<PlannerEvent> events;
  final List<Completion> allCompletions;
  final List<EventException> allExceptions;
  final ZoneConverter? convertZone;

  final Map<String, PlannerEvent> _byId;
  final Map<String, Map<LocalDate, EventException>> _exceptions;
  final Map<String, Completion> _completions;
  final Map<String, List<Completion>> _completionsByEvent;
  final Map<int, List<EventException>> _movedByTarget;
  final Map<int, List<Occurrence>> _months = {};

  static Map<String, Map<LocalDate, EventException>> _indexExceptions(
    List<EventException> list,
  ) {
    final index = <String, Map<LocalDate, EventException>>{};
    for (final e in list) {
      (index[e.eventId] ??= {})[e.occurrenceDate] = e;
    }
    return index;
  }

  static int _monthKey(LocalDate d) => d.year * 12 + d.month - 1;

  PlannerEvent? eventById(String id) => _byId[id];

  Completion? completionFor(String eventId, LocalDate? instanceDate) =>
      _completions[occurrenceKey(eventId, instanceDate)];

  List<Completion> completionsOf(String eventId) =>
      _completionsByEvent[eventId] ?? const [];

  EventException? exceptionFor(String eventId, LocalDate instanceDate) =>
      _exceptions[eventId]?[instanceDate];

  Iterable<PlannerEvent> eventsInSeries(String seriesId) =>
      events.where((e) => e.seriesId == seriesId);

  /// The "as soon as I can" items, done or not.
  List<Occurrence> anytime() => [
    for (final e in events)
      if (e.isAnytime) _build(e, null, null),
  ];

  /// Every dated occurrence whose day falls in [from]..[to], sorted by day,
  /// then time, then importance.
  List<Occurrence> between(LocalDate from, LocalDate to) {
    if (to < from) return const [];
    final result = <Occurrence>[];
    // Fixed-zone conversion can move an occurrence across a month edge.
    var month = from.addDays(-1).firstOfMonth;
    final last = to.addDays(1);
    while (month <= last) {
      for (final o in _month(month)) {
        if (o.date!.isWithin(from, to)) result.add(o);
      }
      month = month.addMonths(1);
    }
    result.sort(compareByDayAndTime);
    return result;
  }

  List<Occurrence> on(LocalDate day) => between(day, day);

  /// Occurrences of one event, by their rule dates, in [from]..[to].
  List<Occurrence> ofEvent(PlannerEvent event, LocalDate from, LocalDate to) =>
      [
        for (final o in between(from.addDays(-31), to.addDays(31)))
          if (o.event.id == event.id &&
              (o.instanceDate ?? o.date!).isWithin(from, to))
            o,
      ];

  /// The occurrence for a stored completion or notification, if it exists.
  Occurrence? find(String eventId, LocalDate? instanceDate) {
    final event = _byId[eventId];
    if (event == null) return null;
    if (instanceDate == null) {
      if (event.repeats) return null;
      return _build(event, event.date, null);
    }
    if (event.repeatsAfterDone) {
      if (completionFor(eventId, instanceDate) != null ||
          nextDue(event) == instanceDate) {
        return _build(event, instanceDate, instanceDate);
      }
      return null;
    }
    if (!event.repeatsOnCalendar) return null;
    final exception = exceptionFor(eventId, instanceDate);
    if (exception?.action == ExceptionAction.cancelled) return null;
    if (!event.fields.repeat!.occursOn(event.date!, instanceDate)) return null;
    return _build(event, instanceDate, instanceDate, exception: exception);
  }

  /// The next date a repeat-after-done item is due: its start date until it
  /// is first finished, then the gap after the latest check-off.
  LocalDate? nextDue(PlannerEvent event) {
    if (!event.repeatsAfterDone || event.date == null) return null;
    final history = completionsOf(event.id);
    if (history.isEmpty) return event.date;
    final lastDay = history.last.completedOn;
    // A start date set after the last check-off means it was moved by hand.
    if (event.date! > lastDay) return event.date;
    return lastDay.addDays(event.fields.repeatAfterDoneDays!);
  }

  List<Occurrence> _month(LocalDate anyDay) {
    final key = _monthKey(anyDay);
    return _months[key] ??= _expandMonth(anyDay.firstOfMonth);
  }

  List<Occurrence> _expandMonth(LocalDate first) {
    final last = first.lastOfMonth;
    final key = _monthKey(first);
    final out = <Occurrence>[];
    for (final event in events) {
      final start = event.date;
      if (start == null) continue;
      if (event.repeatsAfterDone) {
        for (final c in completionsOf(event.id)) {
          final instance = c.occurrenceDate;
          if (instance != null && instance.isWithin(first, last)) {
            out.add(_build(event, instance, instance, completion: c));
          }
        }
        final due = nextDue(event);
        if (due != null &&
            due.isWithin(first, last) &&
            completionFor(event.id, due) == null) {
          out.add(_build(event, due, due));
        }
      } else if (event.repeatsOnCalendar) {
        final rule = event.fields.repeat!;
        for (final instance in rule.datesBetween(start, first, last)) {
          final exception = exceptionFor(event.id, instance);
          if (exception?.action == ExceptionAction.cancelled) continue;
          final target = exception?.override.date;
          if (target != null && _monthKey(target) != key) continue;
          out.add(
            _build(event, target ?? instance, instance, exception: exception),
          );
        }
      } else if (start.isWithin(first, last)) {
        out.add(_build(event, start, null));
      }
    }
    for (final exception in _movedByTarget[key] ?? const <EventException>[]) {
      final event = _byId[exception.eventId];
      if (event == null || !event.repeatsOnCalendar) continue;
      final instance = exception.occurrenceDate;
      if (_monthKey(instance) == key) continue; // Already handled above.
      if (!event.fields.repeat!.occursOn(event.date!, instance)) continue;
      out.add(
        _build(event, exception.override.date!, instance, exception: exception),
      );
    }
    return out;
  }

  Occurrence _build(
    PlannerEvent event,
    LocalDate? date,
    LocalDate? instance, {
    EventException? exception,
    Completion? completion,
  }) {
    final f = event.fields;
    final o = exception?.override ?? const OccurrenceOverride();
    var day = o.date ?? date;
    var minute = o.startMinute ?? f.startMinute;
    final converter = convertZone;
    if (converter != null &&
        f.timeMode == TimeMode.fixed &&
        f.timeZone != null &&
        day != null &&
        minute != null) {
      final local = converter(day, minute, f.timeZone!);
      day = local.date;
      minute = local.minute;
    }
    return Occurrence(
      event: event,
      date: day,
      instanceDate: instance,
      startMinute: day == null ? null : minute,
      durationMin: o.durationMin ?? f.effectiveDuration,
      title: o.title ?? f.title,
      description: o.description ?? f.description,
      importance: o.importance ?? f.importance,
      checkable: o.checkable ?? event.checkable,
      reminders: o.reminders ?? f.reminders,
      completion: completion ?? completionFor(event.id, instance),
      exception: exception,
    );
  }
}

/// Day, then untimed before timed, then time, then importance.
int compareByDayAndTime(Occurrence a, Occurrence b) {
  final aDay = a.date;
  final bDay = b.date;
  if (aDay != bDay) {
    if (aDay == null) return 1;
    if (bDay == null) return -1;
    return aDay.compareTo(bDay);
  }
  final aTime = a.startMinute ?? -1;
  final bTime = b.startMinute ?? -1;
  if (aTime != bTime) return aTime.compareTo(bTime);
  if (a.isHigh != b.isHigh) return a.isHigh ? -1 : 1;
  return a.title.compareTo(b.title);
}
