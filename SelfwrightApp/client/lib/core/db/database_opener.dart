import 'dart:io';
import 'dart:math';

import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import '../storage/secret_store.dart';
import 'app_database.dart';

/// The guest profile. Signed-in accounts will use their account id.
const guestProfile = 'guest';

final _profileId = RegExp(r'^[A-Za-z0-9_-]{1,128}$');

/// Opens the encrypted database for [profileId], creating it and its key
/// on first use.
///
/// The 256-bit key lives in the Keychain or Keystore, never in the database
/// file. Opening fails if the encrypted SQLite build is missing, so the app
/// can never silently fall back to a plaintext file.
Future<AppDatabase> openProfileDatabase(
  String profileId, {
  required SecretStore secrets,
  bool inBackground = true,
}) async {
  if (!_profileId.hasMatch(profileId)) {
    throw ArgumentError.value(profileId, 'profileId');
  }
  final keyName = 'selfwright.v2.profile.$profileId.dbkey';
  var key = await secrets.read(keyName);
  if (key == null) {
    final random = Random.secure();
    key = List.generate(
      32,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    await secrets.write(keyName, key);
  }
  if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(key)) {
    throw StateError('The database key is damaged.');
  }
  final directory = Directory(
    p.join((await getApplicationSupportDirectory()).path, 'profiles'),
  );
  await directory.create(recursive: true);
  final file = File(p.join(directory.path, '$profileId.db'));
  final passphrase = key;

  void setup(Database database) {
    if (database.select('PRAGMA cipher;').isEmpty) {
      throw StateError('Encrypted SQLite is not available.');
    }
    database.execute("PRAGMA cipher = 'sqlcipher';");
    // A raw key: the key is already 256 random bits, so SQLCipher's slow
    // passphrase derivation would only delay every launch.
    database.execute("PRAGMA key = \"x'$passphrase'\";");
    // Reminder actions may write from a second isolate.
    database.execute('PRAGMA busy_timeout = 5000;');
    database.execute('PRAGMA journal_mode = WAL;');
  }

  final executor = inBackground
      ? NativeDatabase.createInBackground(file, setup: setup)
      : NativeDatabase(file, setup: setup);
  return AppDatabase(executor);
}
