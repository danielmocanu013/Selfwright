import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import '../db/app_database.dart';

class BackupFormatException implements Exception {
  const BackupFormatException(this.reason);

  final String reason;

  @override
  String toString() => 'BackupFormatException($reason)';
}

class BackupPasswordException implements Exception {
  const BackupPasswordException();
}

/// Password-protected backup files for guests.
///
/// The password protects the file only. It is unrelated to the database key
/// or to any future account password, and it cannot be recovered.
abstract final class BackupCodec {
  static const format = 'selfwright-backup';
  static const version = 2;
  static const iterations = 600000;
  static const minPasswordLength = 12;
  static const maxFileBytes = 50 * 1024 * 1024;
  static const maxRecords = 200000;

  static List<int> _random(int count) {
    final random = Random.secure();
    return List.generate(count, (_) => random.nextInt(256));
  }

  static Future<SecretKey> _key(String password, List<int> salt) => Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: iterations,
    bits: 256,
  ).deriveKey(secretKey: SecretKey(utf8.encode(password)), nonce: salt);

  /// Every synced row, tombstones included, so a restore can tell a
  /// deletion apart from a record that never existed.
  static Future<Uint8List> create(AppDatabase db, String password) async {
    if (password.length < minPasswordLength) {
      throw ArgumentError('Backup password too short.');
    }
    final rows = await db.exportRows();
    final plain = utf8.encode(
      jsonEncode({
        'createdAt': DateTime.now().toUtc().toIso8601String(),
        'tables': rows,
      }),
    );
    return Isolate.run(() => _seal(plain, password));
  }

  static Future<Uint8List> _seal(List<int> plain, String password) async {
    final salt = _random(16);
    final key = await _key(password, salt);
    final box = await AesGcm.with256bits().encrypt(plain, secretKey: key);
    return Uint8List.fromList(
      utf8.encode(
        jsonEncode({
          'format': format,
          'version': version,
          'kdf': 'pbkdf2-sha256',
          'iterations': iterations,
          'salt': base64Encode(salt),
          'nonce': base64Encode(box.nonce),
          'ciphertext': base64Encode(box.cipherText),
          'mac': base64Encode(box.mac.bytes),
        }),
      ),
    );
  }

  /// Decrypts and validates a backup. Throws [BackupFormatException] for a
  /// file that is not a backup and [BackupPasswordException] for a wrong
  /// password or a damaged file.
  static Future<Map<String, List<Map<String, dynamic>>>> open(
    Uint8List bytes,
    String password,
  ) => Isolate.run(() => _open(bytes, password));

  static Future<Map<String, List<Map<String, dynamic>>>> _open(
    Uint8List bytes,
    String password,
  ) async {
    if (bytes.length > maxFileBytes) {
      throw const BackupFormatException('too large');
    }
    final Map<String, dynamic> envelope;
    try {
      envelope = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    } on Object {
      throw const BackupFormatException('not json');
    }
    if (envelope['format'] != format ||
        envelope['version'] != version ||
        envelope['kdf'] != 'pbkdf2-sha256' ||
        envelope['iterations'] != iterations) {
      throw const BackupFormatException('unknown format');
    }
    final List<int> salt;
    final SecretBox box;
    try {
      salt = base64Decode(envelope['salt'] as String);
      box = SecretBox(
        base64Decode(envelope['ciphertext'] as String),
        nonce: base64Decode(envelope['nonce'] as String),
        mac: Mac(base64Decode(envelope['mac'] as String)),
      );
    } on Object {
      throw const BackupFormatException('damaged envelope');
    }
    if (salt.length != 16) throw const BackupFormatException('bad salt');
    final List<int> plain;
    try {
      plain = await AesGcm.with256bits().decrypt(
        box,
        secretKey: await _key(password, salt),
      );
    } on SecretBoxAuthenticationError {
      throw const BackupPasswordException();
    }
    final Map<String, dynamic> content;
    try {
      content = jsonDecode(utf8.decode(plain)) as Map<String, dynamic>;
    } on Object {
      throw const BackupFormatException('damaged content');
    }
    final tables = content['tables'];
    if (tables is! Map<String, dynamic>) {
      throw const BackupFormatException('no tables');
    }
    final result = <String, List<Map<String, dynamic>>>{};
    var total = 0;
    for (final entry in tables.entries) {
      if (!Entities.all.contains(entry.key)) continue;
      final rows = entry.value;
      if (rows is! List) throw const BackupFormatException('bad table');
      final checked = <Map<String, dynamic>>[];
      for (final row in rows) {
        if (row is! Map<String, dynamic> ||
            row['id'] is! String ||
            row['updatedAt'] is! String) {
          throw const BackupFormatException('bad record');
        }
        checked.add(row);
      }
      total += checked.length;
      result[entry.key] = checked;
    }
    if (total > maxRecords) throw const BackupFormatException('too many');
    return result;
  }

  /// Merges a decrypted backup. Newer changes on this phone are kept.
  /// Returns the number of records that changed.
  static Future<int> restore(
    AppDatabase db,
    Map<String, List<Map<String, dynamic>>> tables,
  ) async {
    var changed = 0;
    for (final entity in Entities.all) {
      final rows = tables[entity];
      if (rows == null || rows.isEmpty) continue;
      try {
        changed += await db.mergeRows(entity, rows);
      } on FormatException {
        throw const BackupFormatException('bad record');
      } on TypeError {
        throw const BackupFormatException('bad record');
      }
    }
    return changed;
  }

  /// A readable export of everything not deleted. Covers data portability.
  static Future<String> exportJson(AppDatabase db) async {
    final rows = await db.exportRows();
    return const JsonEncoder.withIndent('  ').convert({
      'format': 'selfwright-export',
      'version': 1,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      for (final entry in rows.entries)
        entry.key: [
          for (final row in entry.value)
            if (row['deleted'] != true) row,
        ],
    });
  }

  /// Plans as CSV for spreadsheets.
  static Future<String> exportEventsCsv(AppDatabase db) async {
    final events = await (db.select(
      db.events,
    )..where((t) => t.deleted.equals(false))).get();
    String cell(Object? value) {
      final text = value?.toString() ?? '';
      if (text.contains(RegExp(r'[",\n\r]'))) {
        return '"${text.replaceAll('"', '""')}"';
      }
      return text;
    }

    String time(int? minute) => minute == null
        ? ''
        : '${(minute ~/ 60).toString().padLeft(2, '0')}:'
              '${(minute % 60).toString().padLeft(2, '0')}';

    final lines = [
      'title,kind,date,deadline,time,duration_min,repeat,'
          'repeat_after_done_days,'
          'checkable,importance,tags,description',
      for (final e in events)
        [
          e.title,
          e.kind,
          e.date,
          e.deadline,
          time(e.startMinute),
          e.durationMin,
          e.recurrence,
          e.repeatAfterDoneDays,
          e.checkable,
          e.importance,
          (jsonDecode(e.tags) as List).join(' '),
          e.description,
        ].map(cell).join(','),
    ];
    return '${lines.join('\r\n')}\r\n';
  }
}
