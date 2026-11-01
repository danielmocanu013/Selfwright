import '../../../core/format/formats.dart';
import '../../../core/recurrence/repeat_rule.dart';
import '../../../core/time/local_date.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/event.dart';

String kindReasonText(AppLocalizations l, KindReason reason) =>
    switch (reason) {
      KindReason.repeatsAtSetTime => l.reasonRoutine,
      KindReason.chosenByYou => l.reasonKindByYou,
      KindReason.noDate => l.reasonNoDate,
      KindReason.noTime => l.reasonNoTime,
      KindReason.happensOnce => l.reasonOnce,
      KindReason.repeatsAfterDone => l.reasonAfterDone,
    };

String checkableReasonText(AppLocalizations l, CheckableReason reason) =>
    switch (reason) {
      CheckableReason.noFixedTime => l.reasonCheckNoTime,
      CheckableReason.mustGetDone => l.reasonCheckMust,
      CheckableReason.youAttend => l.reasonCheckAttend,
      CheckableReason.routineNotChecked => l.reasonCheckRoutine,
      CheckableReason.chosenByYou => l.reasonCheckByYou,
      CheckableReason.repeatsAfterDone => l.reasonCheckAfterDone,
    };

String validationText(AppLocalizations l, ValidationIssue issue) =>
    switch (issue) {
      ValidationIssue.titleRequired => l.errTitle,
      ValidationIssue.timeNeedsDate => l.errTimeNeedsDate,
      ValidationIssue.durationOutOfRange => l.errDuration,
      ValidationIssue.repeatNeedsDate => l.errRepeatNeedsDate,
      ValidationIssue.repeatEndsBeforeStart => l.errRepeatEnd,
      ValidationIssue.repeatGapOutOfRange => l.errGap,
      ValidationIssue.weeklyNeedsDays => l.errWeekdays,
      ValidationIssue.fixedTimeNeedsZone => l.errZone,
    };

String kindText(AppLocalizations l, EventKind kind) =>
    kind == EventKind.routine ? l.kindRoutine : l.kindPlan;

String durationText(AppLocalizations l, int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return l.durationMinutes(m);
  if (m == 0) return l.durationHours(h);
  return l.durationHoursMinutes(h, m);
}

String reminderText(AppLocalizations l, Formats f, ReminderOffset r) {
  switch (r.kind) {
    case ReminderKind.morningOf:
      return l.remindMorning;
    case ReminderKind.dayAt:
      final time = f.time(r.minuteOfDay!);
      return switch (r.daysBefore!) {
        0 => l.remindOnDayAt(time),
        1 => l.remindDayBeforeAt(time),
        final days => l.remindDaysBeforeAt(days, time),
      };
    case ReminderKind.dailyAt:
      return l.remindDailyAt(f.time(r.minuteOfDay!));
    case ReminderKind.before:
      final m = r.minutesBefore!;
      if (m == 0) return l.remindAtTime;
      if (m % (24 * 60) == 0) return l.remindDaysBefore(m ~/ (24 * 60));
      if (m < 60) return l.remindMinutesBefore(m);
      if (m % 60 == 0) return l.remindHoursBefore(m ~/ 60);
      return l.remindHoursMinutesBefore(m ~/ 60, m % 60);
  }
}

String ordinalText(AppLocalizations l, int ordinal) => switch (ordinal) {
  1 => l.ordinalFirst,
  2 => l.ordinalSecond,
  3 => l.ordinalThird,
  4 => l.ordinalFourth,
  _ => l.ordinalLast,
};

String weekdayList(Formats f, Set<int> days) =>
    (days.toList()..sort()).map(f.weekdayShort).join(', ');

/// A one-line description of how an event repeats, or null if it doesn't.
String? repeatSummary(AppLocalizations l, Formats f, EventFields fields) {
  if (fields.repeatMode == EventRepeatMode.afterDone) {
    final days = fields.repeatAfterDoneDays;
    return days == null ? null : l.summaryAfterDone(days);
  }
  final rule = fields.repeat;
  if (rule == null) return null;
  return ruleSummary(l, f, rule);
}

String ruleSummary(AppLocalizations l, Formats f, RepeatRule rule) {
  final n = rule.interval;
  final String base;
  switch (rule.frequency) {
    case RepeatFrequency.daily:
      base = l.summaryDaily(n);
    case RepeatFrequency.weekly:
      final days = rule.weekdays;
      base = n == 1 && days.length == 5 && days.containsAll({1, 2, 3, 4, 5})
          ? l.summaryWeekdays
          : l.summaryWeekly(n, weekdayList(f, days));
    case RepeatFrequency.monthly:
      base = switch (rule.pattern) {
        MonthlyPattern.dayOfMonth => l.summaryMonthlyDay(n, rule.monthDay ?? 1),
        MonthlyPattern.lastDay => l.summaryMonthlyLastDay(n),
        _ => l.summaryMonthlyNth(
          n,
          ordinalText(l, rule.ordinal ?? 1),
          f.weekdayName(rule.ordinalWeekday ?? 1),
        ),
      };
    case RepeatFrequency.yearly:
      final month = rule.month ?? 1;
      base = rule.pattern == MonthlyPattern.dayOfMonth
          ? l.summaryYearlyDate(
              n,
              f.dayMonth(LocalDate(2026, month, rule.monthDay ?? 1)),
            )
          : l.summaryYearlyNth(
              n,
              ordinalText(l, rule.ordinal ?? 1),
              f.weekdayName(rule.ordinalWeekday ?? 1),
              f.monthName(month),
            );
  }
  if (rule.until != null) return l.summaryUntil(base, f.fullDate(rule.until!));
  if (rule.count != null) return l.summaryCount(base, rule.count!);
  return base;
}

/// "due today", "by tomorrow" or "by Fri 30 Oct", as seen on [today].
String deadlineText(
  AppLocalizations l,
  Formats f,
  LocalDate deadline,
  LocalDate today,
) {
  final diff = today.daysUntil(deadline);
  if (diff == 0) return l.deadlineToday;
  if (diff == 1) return l.deadlineTomorrow;
  return l.deadlineBy(f.shortDate(deadline));
}

/// "Today", "Tomorrow", "Yesterday" or a short date.
String relativeDay(
  AppLocalizations l,
  Formats f,
  LocalDate day,
  LocalDate today,
) {
  final diff = today.daysUntil(day);
  if (diff == 0) return l.today;
  if (diff == 1) return l.tomorrow;
  if (diff == -1) return l.yesterday;
  return f.shortDate(day);
}
