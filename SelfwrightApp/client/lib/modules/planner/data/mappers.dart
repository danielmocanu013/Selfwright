import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/recurrence/repeat_rule.dart';
import '../../../core/time/local_date.dart';
import '../domain/event.dart';
import '../domain/occurrence.dart';

T _byName<T extends Enum>(List<T> values, String name, T fallback) =>
    values.where((v) => v.name == name).firstOrNull ?? fallback;

List<String> _stringList(String json) {
  try {
    return (jsonDecode(json) as List).whereType<String>().toList();
  } on FormatException {
    return const [];
  }
}

EventFields fieldsFromRow(EventRow r) => EventFields(
  id: r.id,
  seriesId: r.seriesId,
  title: r.title,
  description: r.description,
  date: LocalDate.tryParse(r.date),
  deadline: LocalDate.tryParse(r.deadline),
  startMinute: r.startMinute,
  durationMin: r.durationMin,
  repeat: RepeatRule.tryParse(r.recurrence),
  repeatMode: _byName(
    EventRepeatMode.values,
    r.repeatMode,
    EventRepeatMode.calendar,
  ),
  repeatAfterDoneDays: r.repeatAfterDoneDays,
  intent: _byName(EventIntent.values, r.intent, EventIntent.accomplish),
  userKind: r.kindSetByUser
      ? _byName(EventKind.values, r.kind, EventKind.plan)
      : null,
  userCheckable: r.checkableSetByUser ? r.checkable : null,
  importance: _byName(Importance.values, r.importance, Importance.normal),
  reminders: _stringList(r.reminders)
      .map(ReminderOffset.decode)
      .nonNulls
      .toList(),
  timeMode: _byName(TimeMode.values, r.timeMode, TimeMode.floating),
  timeZone: r.timeZone,
  tags: _stringList(r.tags),
  sortOrder: r.sortOrder,
  createdAt: r.createdAt,
);

PlannerEvent eventFromRow(EventRow r) => PlannerEvent(fieldsFromRow(r));

EventsCompanion rowFromEvent(PlannerEvent event, String clock) {
  final f = event.fields;
  return EventsCompanion.insert(
    id: f.id,
    updatedAt: clock,
    deleted: const Value(false),
    deletedAt: const Value(null),
    seriesId: f.seriesId,
    title: f.title.trim(),
    description: Value(f.description.trim()),
    kind: event.kind.name,
    kindSetByUser: Value(f.userKind != null && isRoutineEligible(f)),
    intent: Value(f.intent.name),
    checkable: event.checkable,
    checkableSetByUser: Value(f.userCheckable != null),
    date: Value(f.date?.toIso()),
    deadline: Value(f.date == null ? f.deadline?.toIso() : null),
    startMinute: Value(f.date == null ? null : f.startMinute),
    durationMin: Value(f.startMinute == null ? null : f.durationMin),
    recurrence: Value(
      f.repeatMode == EventRepeatMode.calendar ? f.repeat?.toRrule() : null,
    ),
    repeatMode: Value(f.repeatMode.name),
    repeatAfterDoneDays: Value(
      f.repeatMode == EventRepeatMode.afterDone ? f.repeatAfterDoneDays : null,
    ),
    importance: Value(f.importance.name),
    reminders: Value(jsonEncode([for (final r in f.reminders) r.encode()])),
    timeMode: Value(f.timeMode.name),
    timeZone: Value(f.timeMode == TimeMode.fixed ? f.timeZone : null),
    tags: Value(jsonEncode(f.tags)),
    sortOrder: Value(f.sortOrder),
    createdAt: f.createdAt.toUtc(),
  );
}

EventException exceptionFromRow(ExceptionRow r) => EventException(
  id: r.id,
  eventId: r.eventId,
  occurrenceDate: LocalDate.parse(r.occurrenceDate),
  action: _byName(ExceptionAction.values, r.action, ExceptionAction.edited),
  override: OccurrenceOverride.fromJson(
    jsonDecode(r.overrides) as Map<String, dynamic>,
  ),
);

Completion completionFromRow(CompletionRow r) => Completion(
  id: r.id,
  eventId: r.eventId,
  seriesId: r.seriesId,
  occurrenceDate: LocalDate.tryParse(r.occurrenceDate),
  status: _byName(CompletionStatus.values, r.status, CompletionStatus.done),
  completedAt: r.completedAt.toUtc(),
);
