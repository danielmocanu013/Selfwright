import 'package:selfwright/core/recurrence/repeat_rule.dart';
import 'package:selfwright/core/time/local_date.dart';
import 'package:selfwright/modules/planner/domain/event.dart';
import 'package:selfwright/modules/planner/domain/occurrence.dart';

LocalDate d(int y, int m, int day) => LocalDate(y, m, day);

int _counter = 0;

/// Builds an event with test-friendly defaults.
PlannerEvent ev(
  String title, {
  String? id,
  String? seriesId,
  LocalDate? date,
  LocalDate? deadline,
  int? at,
  int? duration,
  RepeatRule? repeat,
  int? afterDoneDays,
  EventIntent intent = EventIntent.accomplish,
  EventKind? userKind,
  bool? userCheckable,
  Importance importance = Importance.normal,
  List<ReminderOffset> reminders = const [],
  String? sortOrder,
  List<String> tags = const [],
}) {
  final eventId = id ?? 'e${_counter++}';
  return PlannerEvent(
    EventFields(
      id: eventId,
      seriesId: seriesId ?? eventId,
      title: title,
      createdAt: DateTime.utc(2026, 1, 1, 0, 0, _counter),
      date: date,
      deadline: deadline,
      startMinute: at,
      durationMin: duration,
      repeat: repeat,
      repeatMode: afterDoneDays == null
          ? EventRepeatMode.calendar
          : EventRepeatMode.afterDone,
      repeatAfterDoneDays: afterDoneDays,
      intent: intent,
      userKind: userKind,
      userCheckable: userCheckable,
      importance: importance,
      reminders: reminders,
      sortOrder: sortOrder,
      tags: tags,
    ),
  );
}

Completion done(
  PlannerEvent event,
  LocalDate? instance, {
  DateTime? at,
  CompletionStatus status = CompletionStatus.done,
}) => Completion(
  id: 'c-${event.id}-$instance',
  eventId: event.id,
  seriesId: event.seriesId,
  occurrenceDate: instance,
  status: status,
  completedAt: (at ?? (instance ?? d(2026, 10, 1)).atMinute(12 * 60)).toUtc(),
);

int hm(int h, [int m = 0]) => h * 60 + m;
