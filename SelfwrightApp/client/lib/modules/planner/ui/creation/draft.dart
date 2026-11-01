import '../../../../core/ids.dart';
import '../../../../core/time/local_date.dart';
import '../../domain/event.dart';

/// A blank event, prefilled with the day (and time) it was started from.
EventFields newDraft({
  required DateTime now,
  LocalDate? date,
  int? startMinute,
}) {
  final id = newId();
  return EventFields(
    id: id,
    seriesId: id,
    title: '',
    createdAt: now.toUtc(),
    date: date,
    startMinute: date == null ? null : startMinute,
    durationMin: date != null && startMinute != null
        ? EventFields.defaultDuration
        : null,
  );
}

/// When an item with a deadline is reminded, until a time is picked for it.
/// Later than the morning digest, which lists the item too.
const defaultDeadlineReminderMinute = 18 * 60;

/// The reminders a new item gets from Settings: the default offset for
/// timed items, the morning of for untimed ones, every day for anytime items
/// with a deadline, none for other anytime items.
EventFields withDefaultReminders(EventFields f, String defaultCode) {
  if (defaultCode == 'none' || (f.date == null && f.deadline == null)) {
    return f.copyWith(reminders: const []);
  }
  if (f.date == null) {
    return f.copyWith(
      reminders: const [
        ReminderOffset.daily(at: defaultDeadlineReminderMinute),
      ],
    );
  }
  if (f.startMinute == null) {
    return f.copyWith(reminders: const [ReminderOffset.morning]);
  }
  final offset = ReminderOffset.decode(defaultCode);
  return f.copyWith(reminders: offset == null ? const [] : [offset]);
}

/// Preset reminders offered as one-tap chips. Anything else is custom.
List<ReminderOffset> reminderPresets({required bool timed}) => timed
    ? const [
        ReminderOffset.atTime,
        ReminderOffset.tenMinutes,
        ReminderOffset.oneHour,
        ReminderOffset.morning,
      ]
    : const [ReminderOffset.morning];

/// When an untimed item gets a time: the default timed reminder, keeping
/// any day-and-time reminders the person already chose.
EventFields withTimeAdded(EventFields f, String defaultCode) {
  final custom = [
    for (final r in f.reminders)
      if (r.isDayAt) r,
  ];
  final defaults = withDefaultReminders(f, defaultCode).reminders;
  return f.copyWith(
    reminders: [
      ...defaults,
      for (final r in custom)
        if (!defaults.contains(r)) r,
    ],
  );
}

/// Keeps fields consistent after a change: no time or repeat without a
/// day, no deadline with one, no duration without a time, and only reminders
/// that fit.
EventFields tidy(EventFields f) {
  var next = f;
  if (next.date == null) {
    next = next.copyWith(
      startMinute: null,
      durationMin: null,
      repeat: null,
      repeatMode: EventRepeatMode.calendar,
      repeatAfterDoneDays: null,
      reminders: next.deadline == null
          ? const []
          : [
              for (final r in next.reminders)
                if (r.isDaily) r,
            ],
    );
  } else {
    next = next.copyWith(
      deadline: null,
      reminders: [
        for (final r in next.reminders)
          if (!r.isDaily) r,
      ],
    );
  }
  if (next.startMinute == null) {
    // Reminders counted from the start time have nothing to count from.
    // Day-and-time reminders still fit; if none are left, the morning of.
    final kept = [
      for (final r in next.reminders)
        if (!r.needsTime) r,
    ];
    next = next.copyWith(
      durationMin: null,
      reminders: kept.isEmpty && next.reminders.isNotEmpty
          ? const [ReminderOffset.morning]
          : kept,
    );
  } else if (next.durationMin == null) {
    next = next.copyWith(durationMin: EventFields.defaultDuration);
  }
  return next;
}

/// The coming Saturday, or today at the weekend.
LocalDate thisWeekend(LocalDate today) {
  if (today.weekday >= DateTime.saturday) return today;
  return today.addDays(DateTime.saturday - today.weekday);
}

/// The first day of next week.
LocalDate nextWeek(LocalDate today, int weekStart) =>
    today.startOfWeek(weekStart).addDays(7);
