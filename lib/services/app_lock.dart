import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

import 'secure_store.dart';

/// Optional PIN (and fingerprint / face) lock for the whole app, so a
/// family member who picks up the phone can't open her cycle, diary or
/// chats. Lives on the device only; the server never sees the PIN.
///
/// The PIN is stored as a salted SHA-256 hash in secure storage (Android
/// Keystore / iOS Keychain), never as the digits themselves.
class AppLock extends ChangeNotifier {
  AppLock._();
  static final AppLock instance = AppLock._();

  static const pinHashKey = 'appLockPinHash';
  static const saltKey = 'appLockSalt';
  static const biometricKey = 'appLockBiometric';

  /// How long the app may sit in the background before it locks again.
  static const Duration relockAfter = Duration(seconds: 30);

  bool _loaded = false;
  bool _enabled = false;
  bool _biometric = false;
  bool _locked = false;
  DateTime? _backgroundedAt;

  /// Test hook: replaces the biometric prompt.
  @visibleForTesting
  static Future<bool> Function()? biometricOverride;

  final LocalAuthentication _auth = LocalAuthentication();

  bool get loaded => _loaded;
  bool get enabled => _enabled;
  bool get biometricEnabled => _biometric;
  bool get locked => _enabled && _locked;

  /// Reads the saved settings. When a PIN is set the app starts locked.
  Future<void> load() async {
    final hash = await SecureStore.read(pinHashKey);
    _enabled = hash != null && hash.isNotEmpty;
    _biometric = _enabled && (await SecureStore.read(biometricKey)) == '1';
    _locked = _enabled;
    _loaded = true;
    notifyListeners();
  }

  static String _hash(String salt, String pin) =>
      sha256.convert(utf8.encode('$salt:$pin')).toString();

  Future<void> setPin(String pin) async {
    final rnd = Random.secure();
    final salt = base64Url.encode(
      List<int>.generate(16, (_) => rnd.nextInt(256)),
    );
    await SecureStore.write(saltKey, salt);
    await SecureStore.write(pinHashKey, _hash(salt, pin));
    _enabled = true;
    _locked = false;
    notifyListeners();
  }

  Future<bool> checkPin(String pin) async {
    final salt = await SecureStore.read(saltKey);
    final hash = await SecureStore.read(pinHashKey);
    if (salt == null || hash == null) return false;
    return _hash(salt, pin) == hash;
  }

  /// Unlocks if [pin] is right. Returns whether it was.
  Future<bool> unlockWithPin(String pin) async {
    final ok = await checkPin(pin);
    if (ok) {
      _locked = false;
      notifyListeners();
    }
    return ok;
  }

  /// Turns the lock off and forgets the PIN.
  Future<void> disable() async {
    await SecureStore.delete(pinHashKey);
    await SecureStore.delete(saltKey);
    await SecureStore.delete(biometricKey);
    _enabled = false;
    _biometric = false;
    _locked = false;
    notifyListeners();
  }

  /// Whether this device can offer fingerprint / face unlock at all.
  Future<bool> biometricsAvailable() async {
    if (biometricOverride != null) return true;
    if (kIsWeb) return false;
    try {
      return await _auth.canCheckBiometrics &&
          (await _auth.getAvailableBiometrics()).isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<void> setBiometric(bool on) async {
    if (on) {
      await SecureStore.write(biometricKey, '1');
    } else {
      await SecureStore.delete(biometricKey);
    }
    _biometric = on && _enabled;
    notifyListeners();
  }

  /// Shows the system fingerprint / face prompt. Unlocks on success.
  Future<bool> unlockWithBiometrics() async {
    if (!_biometric) return false;
    bool ok;
    try {
      ok = biometricOverride != null
          ? await biometricOverride!()
          : await _auth.authenticate(
              localizedReason: 'Unlock Wellness Saheli',
              biometricOnly: true,
              persistAcrossBackgrounding: true,
            );
    } catch (_) {
      ok = false;
    }
    if (ok) {
      _locked = false;
      notifyListeners();
    }
    return ok;
  }

  /// Called from the app lifecycle observer.
  void onBackgrounded() {
    if (_enabled && !_locked) _backgroundedAt = DateTime.now();
  }

  void onResumed() {
    final since = _backgroundedAt;
    _backgroundedAt = null;
    if (_enabled &&
        !_locked &&
        since != null &&
        DateTime.now().difference(since) >= relockAfter) {
      _locked = true;
      notifyListeners();
    }
  }

  /// Locks straight away (used by tests and the "Lock now" action).
  void lockNow() {
    if (!_enabled) return;
    _locked = true;
    notifyListeners();
  }

  @visibleForTesting
  void resetForTest() {
    _loaded = false;
    _enabled = false;
    _biometric = false;
    _locked = false;
    _backgroundedAt = null;
  }
}
