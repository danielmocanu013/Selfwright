import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

/// The same pragmas the app uses when it opens a profile database.
Database open(String path, String hexKey) {
  final db = sqlite3.open(path);
  if (db.select('PRAGMA cipher;').isEmpty) {
    throw StateError('Encrypted SQLite is not available.');
  }
  db.execute("PRAGMA cipher = 'sqlcipher';");
  db.execute('PRAGMA key = "x\'$hexKey\'";');
  return db;
}

void main() {
  test('profile databases are encrypted and need the right key', () {
    final dir = Directory.systemTemp.createTempSync('sw-encryption');
    addTearDown(() => dir.deleteSync(recursive: true));
    final path = '${dir.path}/guest.db';
    const key =
        '2dd29ca851e7b56e4697b0e1f08507293d761a05ce4d1b628663f411a8086d99';

    open(path, key)
      ..execute('CREATE TABLE t(secret TEXT)')
      ..execute("INSERT INTO t VALUES ('Call the dentist')")
      ..close();

    final bytes = File(path).readAsBytesSync();
    expect(String.fromCharCodes(bytes.take(15)), isNot('SQLite format 3'));
    expect(String.fromCharCodes(bytes).contains('dentist'), isFalse);

    final reopened = open(path, key);
    expect(
      reopened.select('SELECT secret FROM t').single['secret'],
      'Call the dentist',
    );
    reopened.close();

    final wrong = open(path, '0' * 64);
    expect(
      () => wrong.select('SELECT * FROM t'),
      throwsA(isA<SqliteException>()),
    );
    wrong.close();
  });
}
