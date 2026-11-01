import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

import '../../../core/recurrence/repeat_rule.dart';
import '../../../core/time/local_date.dart';

enum EventKind { routine, plan }

/// The answer to the deciding question. "Routine" and "attend" both mean
/// the event happens without being checked off.
enum EventIntent { attend, accomplish }

enum Importance { normal, high }

enum EventRepeatMode { calendar, afterDone }

/// Floating times stay at the same wall-clock time when travelling. Fixed
/// times belong to one time zone.
enum TimeMode { floating, fixed }

enum ReminderKind {
  /// A span before a timed event starts, such as 25 minutes or 2 days.
  before,

  /// On the day, at the morning time from Settings.
  morningOf,

  /// A clock time on the day or some days before, such as "the day before
  /// at 20:00". Works for timed and untimed items.
  dayAt,

  /// A clock time every day until the deadline of an "as soon as I can"
  /// item, the deadline itself included.
  dailyAt,
}

/// When a reminder fires, relative to its occurrence. The same offset
/// applies to every occurrence of a repeating event.
@immutable
class ReminderOffset {
  const ReminderOffset.before(int minutes)
    : kind = ReminderKind.before,
      minutesBefore = minutes,
      daysBefore = null,
      minuteOfDay = null;

  const ReminderOffset.morningOf()
    : kind = ReminderKind.morningOf,
      minutesBefore = null,
      daysBefore = null,
      minuteOfDay = null;

  const ReminderOffset.dayAt({required int this.daysBefore, required int at})
    : kind = ReminderKind.dayAt,
      minutesBefore = null,
      minuteOfDay = at;

  const ReminderOffset.daily({required int at})
    : kind = ReminderKind.dailyAt,
      minutesBefore = null,
      daysBefore = null,
      minuteOfDay = at;

  static const atTime = ReminderOffset.before(0);
  static const tenMinutes = ReminderOffset.before(10);
  static const oneHour = ReminderOffset.before(60);
  static const morning = ReminderOffset.morningOf();

  /// How far ahead a custom reminder may be set.
  static const maxDaysAhead = 30;
  static const maxMinutesBefore = maxDaysAhead * 24 * 60;

  final ReminderKind kind;

  /// Set for [ReminderKind.before].
  final int? minutesBefore;

  /// Set for [ReminderKind.dayAt]; 0 means the day itself.
  final int? daysBefore;

  /// Set for [ReminderKind.dayAt] and [ReminderKind.dailyAt]: minutes after
  /// midnight.
  final int? minuteOfDay;

  bool get isMorningOf => kind == ReminderKind.morningOf;
  bool get isBefore => kind == ReminderKind.before;
  bool get isDayAt => kind == ReminderKind.dayAt;
  bool get isDaily => kind == ReminderKind.dailyAt;

  /// Only "before the start" needs a start time.
  bool get needsTime => isBefore;

  /// Whole days between the reminder and its occurrence, at most.
  int get leadDays => switch (kind) {
    ReminderKind.before => (minutesBefore! + 24 * 60 - 1) ~/ (24 * 60),
    ReminderKind.morningOf => 0,
    ReminderKind.dayAt => daysBefore!,
    ReminderKind.dailyAt => 0,
  };

  /// `10`, `morning`, `d1@1200` (one day before at 20:00) or `daily@1080`
  /// (every day at 18:00).
  String encode() => switch (kind) {
    ReminderKind.before => '$minutesBefore',
    ReminderKind.morningOf => 'morning',
    ReminderKind.dayAt => 'd$daysBefore@$minuteOfDay',
    ReminderKind.dailyAt => 'daily@$minuteOfDay',
  };

  static final _dayAt = RegExp(r'^d(\d{1,2})@(\d{1,4})$');
  static final _daily = RegExp(r'^daily@(\d{1,4})$');

  static ReminderOffset? decode(String code) {
    if (code == 'morning') return morning;
    final dayAt = _dayAt.firstMatch(code);
    if (dayAt != null) {
      final days = int.parse(dayAt[1]!);
      final minute = int.parse(dayAt[2]!);
      if (days > maxDaysAhead || minute >= 24 * 60) return null;
      return ReminderOffset.dayAt(daysBefore: days, at: minute);
    }
    final daily = _daily.firstMatch(code);
    if (daily != null) {
      final minute = int.parse(daily[1]!);
      return minute >= 24 * 60 ? null : ReminderOffset.daily(at: minute);
    }
    final minutes = int.tryParse(code);
    if (minutes == null || minutes < 0 || minutes > maxMinutesBefore) {
      return null;
    }
    return ReminderOffset.before(minutes);
  }

  @override
  bool operator ==(Object other) =>
      other is ReminderOffset &&
      other.kind == kind &&
      other.minutesBefore == minutesBefore &&
      other.daysBefore == daysBefore &&
      other.minuteOfDay == minuteOfDay;

  @override
  int get hashCode => Object.hash(kind, minutesBefore, daysBefore, minuteOfDay);

  @override
  String toString() => encode();
}

const _unset = Object();

/// Everything stored about an event. [PlannerEvent] wraps it and decides
/// whether it is a Routine or a Plan.
@immutable
class EventFields {
  const EventFields({
    required this.id,
    required this.seriesId,
    required this.title,
    required this.createdAt,
    this.description = '',
    this.date,
    this.deadline,
    this.startMinute,
    this.durationMin,
    this.repeat,
    this.repeatMode = EventRepeatMode.calendar,
    this.repeatAfterDoneDays,
    this.intent = EventIntent.accomplish,
    this.userKind,
    this.userCheckable,
    this.importance = Importance.normal,
    this.reminders = const [],
    this.timeMode = TimeMode.floating,
    this.timeZone,
    this.tags = const [],
    this.sortOrder,
  });

  final String id;

  /// Shared by both halves of a "this and following" split, so goals and
  /// streaks still see one history.
  final String seriesId;
  final String title;
  final String description;

  /// Null means "as soon as I can".
  final LocalDate? date;

  /// For "as soon as I can" items, the last day to do it. Past it, the item
  /// is overdue.
  final LocalDate? deadline;

  /// Minutes after midnight. Null means any time that day.
  final int? startMinute;
  final int? durationMin;

  /// The calendar repeat rule, used when [repeatMode] is calendar.
  final RepeatRule? repeat;
  final EventRepeatMode repeatMode;

  /// The gap after a completion, used when [repeatMode] is afterDone.
  final int? repeatAfterDoneDays;
  final EventIntent intent;

  /// A kind chosen by hand. Only a Plan can be chosen over a derived
  /// Routine; nothing can become a Routine outside the rule.
  final EventKind? userKind;

  /// Checkability chosen by hand, which recomputing never overwrites.
  final bool? userCheckable;
  final Importance importance;
  final List<ReminderOffset> reminders;
  final TimeMode timeMode;

  /// IANA zone id for fixed-time events, such as Europe/Bucharest.
  final String? timeZone;
  final List<String> tags;

  /// Fractional key for manual order in the to-do list.
  final String? sortOrder;
  final DateTime createdAt;

  static const defaultDuration = 30;

  bool get isAnytime => date == null;
  bool get isTimed => date != null && startMinute != null;
  bool get repeatsOnCalendar =>
      repeatMode == EventRepeatMode.calendar && repeat != null;
  bool get repeatsAfterDone =>
      repeatMode == EventRepeatMode.afterDone && repeatAfterDoneDays != null;
  bool get repeats => repeatsOnCalendar || repeatsAfterDone;
  int get effectiveDuration => durationMin ?? defaultDuration;

  EventFields copyWith({
    String? id,
    String? seriesId,
    String? title,
    String? description,
    Object? date = _unset,
    Object? deadline = _unset,
    Object? startMinute = _unset,
    Object? durationMin = _unset,
    Object? repeat = _unset,
    EventRepeatMode? repeatMode,
    Object? repeatAfterDoneDays = _unset,
    EventIntent? intent,
    Object? userKind = _unset,
    Object? userCheckable = _unset,
    Importance? importance,
    List<ReminderOffset>? reminders,
    TimeMode? timeMode,
    Object? timeZone = _unset,
    List<String>? tags,
    Object? sortOrder = _unset,
    DateTime? createdAt,
  }) => EventFields(
    id: id ?? this.id,
    seriesId: seriesId ?? this.seriesId,
    title: title ?? this.title,
    description: description ?? this.description,
    date: date == _unset ? this.date : date as LocalDate?,
    deadline: deadline == _unset ? this.deadline : deadline as LocalDate?,
    startMinute: startMinute == _unset ? this.startMinute : startMinute as int?,
    durationMin: durationMin == _unset ? this.durationMin : durationMin as int?,
    repeat: repeat == _unset ? this.repeat : repeat as RepeatRule?,
    repeatMode: repeatMode ?? this.repeatMode,
    repeatAfterDoneDays: repeatAfterDoneDays == _unset
        ? this.repeatAfterDoneDays
        : repeatAfterDoneDays as int?,
    intent: intent ?? this.intent,
    userKind: userKind == _unset ? this.userKind : userKind as EventKind?,
    userCheckable: userCheckable == _unset
        ? this.userCheckable
        : userCheckable as bool?,
    importance: importance ?? this.importance,
    reminders: reminders ?? this.reminders,
    timeMode: timeMode ?? this.timeMode,
    timeZone: timeZone == _unset ? this.timeZone : timeZone as String?,
    tags: tags ?? this.tags,
    sortOrder: sortOrder == _unset ? this.sortOrder : sortOrder as String?,
    createdAt: createdAt ?? this.createdAt,
  );

  /// Moves the start date and keeps a rule derived from it in step, so
  /// "every week on Wednesday" follows the event to Thursday.
  EventFields withDate(LocalDate? next) {
    final previous = date;
    final rule = repeat;
    return copyWith(
      date: next,
      repeat: rule != null && previous != null && next != null
          ? rule.followAnchor(previous, next)
          : rule,
    );
  }

  static const _listEquality = ListEquality<Object>();

  @override
  bool operator ==(Object other) =>
      other is EventFields &&
      other.id == id &&
      other.seriesId == seriesId &&
      other.title == title &&
      other.description == description &&
      other.date == date &&
      other.deadline == deadline &&
      other.startMinute == startMinute &&
      other.durationMin == durationMin &&
      other.repeat == repeat &&
      other.repeatMode == repeatMode &&
      other.repeatAfterDoneDays == repeatAfterDoneDays &&
      other.intent == intent &&
      other.userKind == userKind &&
      other.userCheckable == userCheckable &&
      other.importance == importance &&
      _listEquality.equals(other.reminders, reminders) &&
      other.timeMode == timeMode &&
      other.timeZone == timeZone &&
      _listEquality.equals(other.tags, tags) &&
      other.sortOrder == sortOrder &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hashAll([
    id,
    seriesId,
    title,
    description,
    date,
    deadline,
    startMinute,
    durationMin,
    repeat,
    repeatMode,
    repeatAfterDoneDays,
    intent,
    userKind,
    userCheckable,
    importance,
    ...reminders,
    timeMode,
    timeZone,
    ...tags,
    sortOrder,
    createdAt,
  ]);
}

// ---------------------------------------------------------------------------
// Derivation rules: date, time and repeat set the kind; the deciding
// question only sets whether it can be checked off.
// ---------------------------------------------------------------------------

/// A Routine needs a date, a time and a calendar repeat. Repeat-after-done
/// items move with each completion, so they are never the fixed rhythm of
/// the week.
bool isRoutineEligible(EventFields f) =>
    f.date != null && f.startMinute != null && f.repeatsOnCalendar;

EventKind deriveKind(EventFields f) =>
    isRoutineEligible(f) ? (f.userKind ?? EventKind.routine) : EventKind.plan;

/// What the questions alone would make checkable.
bool derivedCheckable(EventFields f) {
  if (f.repeatsAfterDone) return true;
  if (f.startMinute == null || f.date == null) return true;
  return f.intent == EventIntent.accomplish;
}

/// Repeat-after-done always needs a check-off, since the next date counts
/// from it.
bool deriveCheckable(EventFields f) =>
    f.repeatsAfterDone ? true : (f.userCheckable ?? derivedCheckable(f));

enum KindReason {
  repeatsAtSetTime,
  chosenByYou,
  noDate,
  noTime,
  happensOnce,
  repeatsAfterDone,
}

KindReason kindReason(EventFields f) {
  if (isRoutineEligible(f)) {
    return f.userKind == EventKind.plan
        ? KindReason.chosenByYou
        : KindReason.repeatsAtSetTime;
  }
  if (f.date == null) return KindReason.noDate;
  if (f.startMinute == null) return KindReason.noTime;
  if (f.repeatsAfterDone) return KindReason.repeatsAfterDone;
  return KindReason.happensOnce;
}

enum CheckableReason {
  noFixedTime,
  mustGetDone,
  youAttend,
  routineNotChecked,
  chosenByYou,
  repeatsAfterDone,
}

CheckableReason checkableReason(EventFields f) {
  if (f.repeatsAfterDone) return CheckableReason.repeatsAfterDone;
  if (f.userCheckable != null) return CheckableReason.chosenByYou;
  if (f.startMinute == null || f.date == null) {
    return CheckableReason.noFixedTime;
  }
  if (f.intent == EventIntent.accomplish) return CheckableReason.mustGetDone;
  return f.repeatsOnCalendar
      ? CheckableReason.routineNotChecked
      : CheckableReason.youAttend;
}

enum ValidationIssue {
  titleRequired,
  timeNeedsDate,
  durationOutOfRange,
  repeatNeedsDate,
  repeatEndsBeforeStart,
  repeatGapOutOfRange,
  weeklyNeedsDays,
  fixedTimeNeedsZone,
}

const maxDurationMinutes = 24 * 60;

List<ValidationIssue> validateEvent(EventFields f) => [
  if (f.title.trim().isEmpty) ValidationIssue.titleRequired,
  if (f.startMinute != null && f.date == null) ValidationIssue.timeNeedsDate,
  if (f.durationMin != null &&
      (f.durationMin! <= 0 || f.durationMin! > maxDurationMinutes))
    ValidationIssue.durationOutOfRange,
  if (f.repeats && f.date == null) ValidationIssue.repeatNeedsDate,
  if (f.repeatsOnCalendar &&
      f.date != null &&
      f.repeat!.until != null &&
      f.repeat!.until! < f.date!)
    ValidationIssue.repeatEndsBeforeStart,
  if (f.repeatMode == EventRepeatMode.afterDone &&
      (f.repeatAfterDoneDays == null ||
          f.repeatAfterDoneDays! < 1 ||
          f.repeatAfterDoneDays! > 366))
    ValidationIssue.repeatGapOutOfRange,
  if (f.repeatsOnCalendar &&
      f.repeat!.frequency == RepeatFrequency.weekly &&
      f.repeat!.weekdays.isEmpty)
    ValidationIssue.weeklyNeedsDays,
  if (f.timeMode == TimeMode.fixed &&
      f.startMinute != null &&
      f.timeZone == null)
    ValidationIssue.fixedTimeNeedsZone,
];

// ---------------------------------------------------------------------------
// The sealed hierarchy.
// ---------------------------------------------------------------------------

/// A planner event: a [Routine] or a [Plan]. The kind is always derived from
/// the fields, so editing an event can turn one into the other.
@immutable
sealed class PlannerEvent {
  const PlannerEvent._(this.fields);

  factory PlannerEvent(EventFields fields) => switch (deriveKind(fields)) {
    EventKind.routine => Routine._(fields),
    EventKind.plan => Plan._(fields),
  };

  final EventFields fields;

  EventKind get kind;

  String get id => fields.id;
  String get seriesId => fields.seriesId;
  String get title => fields.title;
  LocalDate? get date => fields.date;
  int? get startMinute => fields.startMinute;
  Importance get importance => fields.importance;
  bool get checkable => deriveCheckable(fields);
  bool get isAnytime => fields.isAnytime;
  bool get isTimed => fields.isTimed;
  bool get repeats => fields.repeats;
  bool get repeatsOnCalendar => fields.repeatsOnCalendar;
  bool get repeatsAfterDone => fields.repeatsAfterDone;

  /// Builds the event again from changed fields, re-deriving its kind.
  PlannerEvent update(EventFields Function(EventFields) change) =>
      PlannerEvent(change(fields));

  @override
  bool operator ==(Object other) =>
      other is PlannerEvent && other.fields == fields;

  @override
  int get hashCode => fields.hashCode;

  @override
  String toString() => '${kind.name}(${fields.title})';
}

/// The fixed rhythm of the week. Always has a date, a time and a repeat.
final class Routine extends PlannerEvent {
  const Routine._(super.fields) : super._();

  @override
  EventKind get kind => EventKind.routine;

  LocalDate get startDate => fields.date!;
  int get time => fields.startMinute!;
  RepeatRule get rule => fields.repeat!;
}

/// Everything else: anytime and dated to-dos, appointments, one-time tasks
/// and recurring obligations.
final class Plan extends PlannerEvent {
  const Plan._(super.fields) : super._();

  @override
  EventKind get kind => EventKind.plan;
}
