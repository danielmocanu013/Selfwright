import 'dart:math' as math;

import '../../../core/format/formats.dart';
import '../../../core/modules/app_module.dart';
import '../../../core/notifications/notice.dart';
import '../../../core/notifications/snoozes.dart';
import '../../../core/time/local_date.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/digest.dart';
import '../domain/event.dart';
import '../domain/occurrence.dart';
import '../domain/snapshot.dart';

/// How far ahead occurrence reminders are considered. The selection cap
/// keeps only the nearest ones anyway.
const reminderHorizonDays = 30;

/// How many morning digests are scheduled ahead.
const digestDays = 7;

/// Builds notifications from Planner data. Shared by the app and the
/// background action handler, so both schedule exactly the same set.
class PlannerNoticeBuilder {
  const PlannerNoticeBuilder({
    required this.l10n,
    required this.profile,
    required this.morningMinute,
    this.formats = const Formats(),
  });

  final AppLocalizations l10n;
  final String profile;
  final int morningMinute;
  final Formats formats;

  List<ScheduledNotice> reminders(PlannerSnapshot snapshot, DateTime now) {
    final today = LocalDate.of(now);
    // A reminder set days ahead belongs to an occurrence beyond the usual
    // window, so the window grows by the longest lead.
    final lead = [
      for (final e in snapshot.events)
        for (final r in e.fields.reminders) r.leadDays,
      for (final x in snapshot.allExceptions)
        for (final r in x.override.reminders ?? const <ReminderOffset>[])
          r.leadDays,
    ].fold(0, math.max);
    final notices = <ScheduledNotice>[];
    for (final o in snapshot.between(
      today,
      today.addDays(reminderHorizonDays + lead),
    )) {
      if (o.isResolved || o.reminders.isEmpty) continue;
      for (final r in o.reminders) {
        final at = fireTime(o, r);
        if (at == null || !at.isAfter(now)) continue;
        notices.add(
          ScheduledNotice(
            key: 'r:${o.key}:${r.encode()}',
            at: at,
            title: o.title,
            body: _reminderBody(o, at),
            kind: NoticeKind.reminder,
            payload: payloadFor(o),
          ),
        );
      }
    }
    return notices;
  }

  /// When [r] fires for [o], on this phone's clock.
  DateTime? fireTime(Occurrence o, ReminderOffset r) {
    final day = o.date;
    if (day == null) return null;
    return switch (r.kind) {
      // Without a start time, "before" falls back to the morning of.
      ReminderKind.before =>
        o.isTimed
            ? o.start!.subtract(Duration(minutes: r.minutesBefore!))
            : day.atMinute(morningMinute),
      ReminderKind.morningOf => day.atMinute(morningMinute),
      ReminderKind.dayAt =>
        day.addDays(-r.daysBefore!).atMinute(r.minuteOfDay!),
    };
  }

  /// "10:00, in 10 min" or "in 1 h 40 min" on the day; "Tomorrow at
  /// 10:00" or "Fri 23 Oct" when the reminder comes on an earlier day.
  String _reminderBody(Occurrence o, DateTime at) {
    final day = o.date!;
    final fireDay = LocalDate.of(at);
    final time = o.isTimed ? formats.time(o.startMinute!) : null;
    if (fireDay == day) {
      if (time == null) return l10n.reminderBodyToday;
      final minutes = o.start!.difference(at).inMinutes;
      if (minutes <= 0) return l10n.reminderBodyAt(time);
      if (minutes < 60) return l10n.reminderBodyIn(time, minutes);
      if (minutes % 60 == 0) {
        return l10n.reminderBodyInHours(time, minutes ~/ 60);
      }
      return l10n.reminderBodyInHoursMinutes(time, minutes ~/ 60, minutes % 60);
    }
    final dayLabel = fireDay.addDays(1) == day
        ? l10n.tomorrow
        : formats.shortDate(day);
    return time == null ? dayLabel : l10n.reminderBodyDayAt(dayLabel, time);
  }

  NoticePayload payloadFor(Occurrence o) => NoticePayload(
    profile: profile,
    type: NoticePayload.occurrence,
    eventId: o.event.id,
    instance: o.instanceDate?.toIso(),
    date: o.date?.toIso(),
  );

  List<ScheduledNotice> digests(PlannerSnapshot snapshot, DateTime now) {
    final today = LocalDate.of(now);
    final notices = <ScheduledNotice>[];
    for (var i = 0; i < digestDays; i++) {
      final day = today.addDays(i);
      final at = day.atMinute(morningMinute);
      if (!at.isAfter(now)) continue;
      final digest = digestFor(snapshot, day);
      if (digest.isEmpty) continue;
      notices.add(
        ScheduledNotice(
          key: 'd:${day.toIso()}',
          at: at,
          title: l10n.digestTitle(formats.shortDate(day)),
          body: digestBody(digest),
          kind: NoticeKind.digest,
          payload: NoticePayload(
            profile: profile,
            type: NoticePayload.digest,
            date: day.toIso(),
          ),
        ),
      );
    }
    return notices;
  }

  /// "Dentist 10:00 · Call the bank (overdue) · 2 anytime tasks"
  String digestBody(DayDigest digest, {int maxItems = 6}) {
    final parts = <String>[
      for (final o in digest.timed)
        '${o.title} ${formats.time(o.startMinute!)}',
      for (final e in digest.overdue) l10n.digestOverdue(e.occurrence.title),
      for (final o in digest.due) o.title,
    ];
    final shown = parts.take(maxItems).toList();
    if (parts.length > maxItems) {
      shown.add(l10n.digestMore(parts.length - maxItems));
    }
    if (digest.anytimeCount > 0) {
      shown.add(l10n.digestAnytime(digest.anytimeCount));
    }
    return shown.join(' · ');
  }

  ScheduledNotice snoozed(Snooze snooze) => ScheduledNotice(
    key: 's:${snooze.key}',
    at: snooze.until,
    title: snooze.title,
    body: l10n.reminderBodySnoozed,
    kind: NoticeKind.reminder,
    payload: snooze.payload,
  );

  List<ScheduledNotice> feedReminders(List<FeedItem> items, DateTime now) {
    final notices = <ScheduledNotice>[];
    for (final item in items) {
      if (item.done) continue;
      final payload = NoticePayload(
        profile: profile,
        type: NoticePayload.feed,
        date: item.date.toIso(),
        feedKey: item.key,
      );
      final times = <(String, DateTime, String)>[
        if (item.remindMorningOf)
          (
            'morning',
            item.date.atMinute(morningMinute),
            l10n.reminderBodyToday,
          ),
        if (item.startMinute != null)
          for (final before in item.reminderMinutesBefore)
            (
              '$before',
              item.date.atMinute(item.startMinute! - before),
              l10n.reminderBodyAt(formats.time(item.startMinute!)),
            ),
      ];
      for (final (code, at, body) in times) {
        if (!at.isAfter(now)) continue;
        notices.add(
          ScheduledNotice(
            key: 'f:${item.key}:$code',
            at: at,
            title: item.title,
            body: body,
            kind: NoticeKind.reminder,
            payload: payload,
          ),
        );
      }
    }
    return notices;
  }
}
