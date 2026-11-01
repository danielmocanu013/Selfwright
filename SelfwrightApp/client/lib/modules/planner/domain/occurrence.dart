import 'package:meta/meta.dart';

import '../../../core/time/local_date.dart';
import 'event.dart';

enum ExceptionAction { cancelled, moved, edited }

/// The fields one occurrence changes. Unset fields follow the series.
@immutable
class OccurrenceOverride {
  const OccurrenceOverride({
    this.date,
    this.startMinute,
    this.durationMin,
    this.title,
    this.description,
    this.importance,
    this.checkable,
    this.reminders,
  });

  final LocalDate? date;
  final int? startMinute;
  final int? durationMin;
  final String? title;
  final String? description;
  final Importance? importance;
  final bool? checkable;
  final List<ReminderOffset>? reminders;

  bool get isEmpty =>
      date == null &&
      startMinute == null &&
      durationMin == null &&
      title == null &&
      description == null &&
      importance == null &&
      checkable == null &&
      reminders == null;

  Map<String, dynamic> toJson() => {
    if (date != null) 'date': date!.toIso(),
    if (startMinute != null) 'startMinute': startMinute,
    if (durationMin != null) 'durationMin': durationMin,
    if (title != null) 'title': title,
    if (description != null) 'description': description,
    if (importance != null) 'importance': importance!.name,
    if (checkable != null) 'checkable': checkable,
    if (reminders != null)
      'reminders': [for (final r in reminders!) r.encode()],
  };

  factory OccurrenceOverride.fromJson(Map<String, dynamic> json) =>
      OccurrenceOverride(
        date: LocalDate.tryParse(json['date'] as String?),
        startMinute: json['startMinute'] as int?,
        durationMin: json['durationMin'] as int?,
        title: json['title'] as String?,
        description: json['description'] as String?,
        importance: Importance.values
            .where((i) => i.name == json['importance'])
            .firstOrNull,
        checkable: json['checkable'] as bool?,
        reminders: (json['reminders'] as List?)
            ?.map((code) => ReminderOffset.decode(code as String))
            .nonNulls
            .toList(),
      );
}

@immutable
class EventException {
  const EventException({
    required this.id,
    required this.eventId,
    required this.occurrenceDate,
    required this.action,
    this.override = const OccurrenceOverride(),
  });

  final String id;
  final String eventId;

  /// The rule date this exception replaces.
  final LocalDate occurrenceDate;
  final ExceptionAction action;
  final OccurrenceOverride override;
}

enum CompletionStatus { done, skipped }

@immutable
class Completion {
  const Completion({
    required this.id,
    required this.eventId,
    required this.seriesId,
    required this.occurrenceDate,
    required this.status,
    required this.completedAt,
  });

  final String id;
  final String eventId;
  final String seriesId;

  /// The occurrence's own date for repeating events; null for one-time.
  final LocalDate? occurrenceDate;
  final CompletionStatus status;

  /// When it was checked off, in UTC.
  final DateTime completedAt;

  /// The local day it was checked off.
  LocalDate get completedOn => LocalDate.of(completedAt.toLocal());
}

/// The key that ties a completion to one occurrence.
String occurrenceKey(String eventId, LocalDate? instanceDate) =>
    '$eventId@${instanceDate?.toIso() ?? ''}';

/// One appearance of an event on a day, with any single-day changes and
/// its check-off applied. Dates and minutes are on this phone's clock.
@immutable
class Occurrence {
  const Occurrence({
    required this.event,
    required this.date,
    required this.instanceDate,
    required this.startMinute,
    required this.durationMin,
    required this.title,
    required this.description,
    required this.importance,
    required this.checkable,
    required this.reminders,
    this.completion,
    this.exception,
  });

  final PlannerEvent event;

  /// The day it shows on; null for "as soon as I can".
  final LocalDate? date;

  /// For repeating events, the rule date this occurrence stands for. Null
  /// for one-time events.
  final LocalDate? instanceDate;
  final int? startMinute;
  final int durationMin;
  final String title;
  final String description;
  final Importance importance;
  final bool checkable;
  final List<ReminderOffset> reminders;
  final Completion? completion;
  final EventException? exception;

  String get key => occurrenceKey(event.id, instanceDate);
  EventKind get kind => event.kind;
  bool get isRepeating => instanceDate != null;
  bool get isAnytime => date == null;
  bool get isTimed => date != null && startMinute != null;
  bool get isDone => completion?.status == CompletionStatus.done;
  bool get isSkipped => completion?.status == CompletionStatus.skipped;
  bool get isResolved => completion != null;
  bool get isHigh => importance == Importance.high;

  /// For "as soon as I can" items, the last day to do it.
  LocalDate? get deadline => event.fields.deadline;

  /// An "as soon as I can" item still open after its deadline, as of [day].
  bool pastDeadline(LocalDate day) =>
      isAnytime &&
      deadline != null &&
      deadline! < day &&
      checkable &&
      !isResolved;

  int? get endMinute => startMinute == null ? null : startMinute! + durationMin;
  bool get crossesMidnight => (endMinute ?? 0) > 24 * 60;

  DateTime? get start => isTimed ? date!.atMinute(startMinute!) : null;
  DateTime? get end => isTimed ? date!.atMinute(endMinute!) : null;

  Occurrence withCompletion(Completion? value) => Occurrence(
    event: event,
    date: date,
    instanceDate: instanceDate,
    startMinute: startMinute,
    durationMin: durationMin,
    title: title,
    description: description,
    importance: importance,
    checkable: checkable,
    reminders: reminders,
    completion: value,
    exception: exception,
  );

  @override
  bool operator ==(Object other) =>
      other is Occurrence &&
      other.key == key &&
      other.event == event &&
      other.date == date &&
      other.startMinute == startMinute &&
      other.completion?.status == completion?.status &&
      other.exception?.id == exception?.id;

  @override
  int get hashCode => Object.hash(key, date, startMinute, completion?.status);

  @override
  String toString() => 'Occurrence($title, $date, ${startMinute ?? '-'})';
}

/// The fields as one occurrence shows them, for editing that occurrence.
EventFields fieldsForOccurrence(Occurrence o) => o.event.fields.copyWith(
  date: o.date,
  startMinute: o.startMinute,
  durationMin: o.startMinute == null
      ? o.event.fields.durationMin
      : o.durationMin,
  title: o.title,
  description: o.description,
  importance: o.importance,
  reminders: o.reminders,
);
