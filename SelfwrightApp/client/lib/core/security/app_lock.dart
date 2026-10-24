import 'package:local_auth/local_auth.dart';

/// Biometrics or the device PIN, behind an interface for tests.
abstract interface class AppLockAuthenticator {
  /// Whether the phone has a screen lock to authenticate against.
  Future<bool> isAvailable();

  Future<bool> authenticate(String reason);
}

class DeviceAuthenticator implements AppLockAuthenticator {
  DeviceAuthenticator();

  final _auth = LocalAuthentication();

  @override
  Future<bool> isAvailable() async {
    try {
      return await _auth.isDeviceSupported();
    } on Object {
      return false;
    }
  }

  @override
  Future<bool> authenticate(String reason) async {
    try {
      // Not biometric-only, so the device PIN works as a fallback.
      return await _auth.authenticate(
        localizedReason: reason,
        persistAcrossBackgrounding: true,
      );
    } on Object {
      return false;
    }
  }
}

class FakeAuthenticator implements AppLockAuthenticator {
  FakeAuthenticator({this.available = true, this.succeeds = true});

  bool available;
  bool succeeds;
  int attempts = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> authenticate(String reason) async {
    attempts++;
    return succeeds;
  }
}
