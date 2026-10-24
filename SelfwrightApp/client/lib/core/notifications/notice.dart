import 'dart:convert';

import 'package:meta/meta.dart';

/// What a notification points back to. Holds ids only, never content, so
/// nothing readable sits in the system's notification store beyond the
/// visible text.
@immutable
class NoticePayload {
  const NoticePayload({
    required this.profile,
    required this.type,
    this.eventId,
    this.instance,
    this.date,
    this.feedKey,
  });

  static const occurrence = 'occurrence';
  static const digest = 'digest';
  static const feed = 'feed';

  final String profile;
  final String type;
  final String? eventId;

  /// The occurrence's rule date for repeating events, as `yyyy-MM-dd`.
  final String? instance;

  /// The day to open, as `yyyy-MM-dd`.
  final String? date;
  final String? feedKey;

  String encode() => jsonEncode({
    'v': 1,
    'p': profile,
    't': type,
    if (eventId != null) 'e': eventId,
    if (instance != null) 'i': instance,
    if (date != null) 'd': date,
    if (feedKey != null) 'f': feedKey,
  });

  static NoticePayload? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      if (json['v'] != 1) return null;
      return NoticePayload(
        profile: json['p'] as String,
        type: json['t'] as String,
        eventId: json['e'] as String?,
        instance: json['i'] as String?,
        date: json['d'] as String?,
        feedKey: json['f'] as String?,
      );
    } on Object {
      return null;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is NoticePayload && other.encode() == encode();

  @override
  int get hashCode => encode().hashCode;
}

enum NoticeKind { reminder, digest }

/// A notification to schedule. [at] is local wall-clock time.
@immutable
class ScheduledNotice {
  const ScheduledNotice({
    required this.key,
    required this.at,
    required this.title,
    required this.body,
    required this.kind,
    required this.payload,
  });

  /// Stable identity, so the same reminder is recognised across rebuilds.
  final String key;
  final DateTime at;
  final String title;
  final String body;
  final NoticeKind kind;
  final NoticePayload payload;

  /// Reminders get Done and Snooze buttons; digests do not.
  bool get actionable => kind == NoticeKind.reminder;

  @override
  bool operator ==(Object other) =>
      other is ScheduledNotice &&
      other.key == key &&
      other.at == at &&
      other.title == title &&
      other.body == body &&
      other.kind == kind &&
      other.payload == payload;

  @override
  int get hashCode => Object.hash(key, at, title, body, kind);
}

/// iOS keeps at most 64 pending local notifications per app. Staying under
/// it leaves room for anything another part of the app schedules.
const maxPendingNotices = 60;

/// Picks what to schedule: future digests first, then the soonest
/// reminders, up to [cap].
List<ScheduledNotice> selectNotices({
  required Iterable<ScheduledNotice> digests,
  required Iterable<ScheduledNotice> reminders,
  required DateTime now,
  int cap = maxPendingNotices,
}) {
  final upcomingDigests = digests.where((n) => n.at.isAfter(now)).toList()
    ..sort((a, b) => a.at.compareTo(b.at));
  final upcoming = reminders.where((n) => n.at.isAfter(now)).toList()
    ..sort((a, b) => a.at.compareTo(b.at));
  final keys = <String>{};
  final selected = <ScheduledNotice>[];
  for (final n in [...upcomingDigests, ...upcoming]) {
    if (selected.length >= cap) break;
    if (keys.add(n.key)) selected.add(n);
  }
  selected.sort((a, b) => a.at.compareTo(b.at));
  return selected;
}
