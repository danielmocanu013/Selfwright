import 'dart:convert';

import 'package:meta/meta.dart';

import '../db/app_database.dart';
import 'notice.dart';

/// A reminder pushed back with Snooze. Kept in the profile database, which
/// both the app and the notification action handler can open, but never
/// synced: snoozes belong to this phone.
@immutable
class Snooze {
  const Snooze({
    required this.key,
    required this.title,
    required this.until,
    required this.payload,
  });

  /// The key of the reminder it replaces.
  final String key;
  final String title;
  final DateTime until;
  final NoticePayload payload;

  Map<String, dynamic> toJson() => {
    'key': key,
    'title': title,
    'until': until.toUtc().toIso8601String(),
    'payload': payload.encode(),
  };

  static Snooze? fromJson(Map<String, dynamic> json) {
    final payload = NoticePayload.decode(json['payload'] as String?);
    final until = DateTime.tryParse(json['until'] as String? ?? '');
    if (payload == null || until == null) return null;
    return Snooze(
      key: json['key'] as String,
      title: json['title'] as String,
      until: until.toLocal(),
      payload: payload,
    );
  }
}

class SnoozeStore {
  SnoozeStore(this.db);

  final AppDatabase db;
  static const _key = 'snoozes';

  Stream<List<Snooze>> watch() =>
      db.watchTables({db.meta}).asyncMap((_) => load());

  Future<List<Snooze>> load() async {
    final raw = await db.readMeta(_key);
    if (raw == null) return const [];
    try {
      return (jsonDecode(raw) as List)
          .map((j) => Snooze.fromJson(j as Map<String, dynamic>))
          .nonNulls
          .toList();
    } on FormatException {
      return const [];
    }
  }

  Future<void> _save(List<Snooze> list) => db.writeMeta(
    _key,
    list.isEmpty ? null : jsonEncode([for (final s in list) s.toJson()]),
  );

  /// Adds or replaces the snooze for a reminder and drops ones that already
  /// fired.
  Future<void> add(Snooze snooze, DateTime now) => db.transaction(() async {
    final kept = [
      for (final s in await load())
        if (s.key != snooze.key && s.until.isAfter(now)) s,
    ];
    await _save([...kept, snooze]);
  });

  Future<void> removeWhere(bool Function(Snooze) test) =>
      db.transaction(() async {
        final list = await load();
        final kept = list.where((s) => !test(s)).toList();
        if (kept.length != list.length) await _save(kept);
      });
}
