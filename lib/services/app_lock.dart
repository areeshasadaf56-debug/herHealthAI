import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  // Not secret, so kept in ordinary storage. They say that a lock was set
  // even when secure storage can't be read, and keep the count of wrong
  // PINs when the app is closed.
  static const onKey = 'appLockOn';
  static const wrongTriesKey = 'appLockWrongTries';
  static const waitUntilKey = 'appLockWaitUntil';

  /// After every [triesBeforeWait] wrong PINs she has to wait this long.
  static const int triesBeforeWait = 5;
  static const Duration waitAfterWrongPins = Duration(seconds: 30);

  /// How long the app may sit in the background before it locks again.
  static const Duration relockAfter = Duration(seconds: 30);

  bool _loaded = false;
  bool _enabled = false;
  bool _biometric = false;
  bool _locked = false;
  bool _pinUnreadable = false;
  int _wrongTries = 0;
  DateTime? _waitUntil;
  DateTime? _backgroundedAt;

  /// Test hook: replaces the biometric prompt.
  @visibleForTesting
  static Future<bool> Function()? biometricOverride;

  final LocalAuthentication _auth = LocalAuthentication();

  bool get loaded => _loaded;
  bool get enabled => _enabled;
  bool get biometricEnabled => _biometric;
  bool get locked => _enabled && _locked;

  /// True when the last PIN couldn't be compared, because the phone's
  /// secure storage failed or has lost it. "Forgot PIN?" is the way out.
  bool get pinUnreadable => _pinUnreadable;

  /// How long PINs are still refused after too many wrong ones.
  Duration get waitLeft {
    final until = _waitUntil;
    if (until == null) return Duration.zero;
    final left = until.difference(DateTime.now());
    if (left.isNegative) return Duration.zero;
    // Never longer than a full wait, even if the clock was turned back.
    return left > waitAfterWrongPins ? waitAfterWrongPins : left;
  }

  /// Reads the saved settings. When a PIN is set the app starts locked,
  /// also when the PIN itself can't be read.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    // Null for a lock set with an older version of the app.
    final on = prefs.getBool(onKey);
    String? hash;
    try {
      hash = await SecureStore.readOrThrow(pinHashKey);
    } catch (e) {
      debugPrint('App lock: secure storage failed ($e).');
    }
    _enabled = on ?? (hash != null && hash.isNotEmpty);
    if (_enabled && on == null) await prefs.setBool(onKey, true);
    _wrongTries = prefs.getInt(wrongTriesKey) ?? 0;
    final wait = prefs.getInt(waitUntilKey);
    _waitUntil = wait == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(wait);
    _biometric = _enabled && (await SecureStore.read(biometricKey)) == '1';
    _locked = _enabled;
    _loaded = true;
    notifyListeners();
  }

  static String _hash(String salt, String pin) =>
      sha256.convert(utf8.encode('$salt:$pin')).toString();

  /// Saves [pin] and turns the lock on. Returns false, with the lock off,
  /// if the phone couldn't store it: she would be locked out next time.
  Future<bool> setPin(String pin) async {
    final rnd = Random.secure();
    final salt = base64Url.encode(
      List<int>.generate(16, (_) => rnd.nextInt(256)),
    );
    await SecureStore.write(saltKey, salt);
    await SecureStore.write(pinHashKey, _hash(salt, pin));
    if (!await checkPin(pin)) {
      await disable();
      return false;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(onKey, true);
    await _forgetWrongTries();
    _enabled = true;
    _locked = false;
    notifyListeners();
    return true;
  }

  @visibleForTesting
  Future<bool> checkPin(String pin) async {
    String? salt, hash;
    try {
      salt = await SecureStore.readOrThrow(saltKey);
      hash = await SecureStore.readOrThrow(pinHashKey);
    } catch (e) {
      debugPrint('App lock: secure storage failed ($e).');
    }
    _pinUnreadable = salt == null || hash == null;
    return !_pinUnreadable && _hash(salt!, pin) == hash;
  }

  /// Checks a PIN someone typed. Wrong ones are counted, and refused for a
  /// while after every [triesBeforeWait]; closing the app doesn't help.
  Future<bool> tryPin(String pin) async {
    if (waitLeft > Duration.zero) return false;
    final prefs = await SharedPreferences.getInstance();
    // Counted before the check, so closing the app right after a wrong
    // PIN doesn't make it free.
    final tries = _wrongTries + 1;
    await prefs.setInt(wrongTriesKey, tries);
    if (await checkPin(pin)) {
      await _forgetWrongTries();
      return true;
    }
    if (_pinUnreadable) {
      await prefs.setInt(wrongTriesKey, _wrongTries);
      return false;
    }
    _wrongTries = tries;
    if (tries % triesBeforeWait == 0) {
      final until = DateTime.now().add(waitAfterWrongPins);
      _waitUntil = until;
      await prefs.setInt(waitUntilKey, until.millisecondsSinceEpoch);
    }
    return false;
  }

  Future<void> _forgetWrongTries() async {
    _wrongTries = 0;
    _waitUntil = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(wrongTriesKey);
    await prefs.remove(waitUntilKey);
  }

  /// Unlocks if [pin] is right. Returns whether it was.
  Future<bool> unlockWithPin(String pin) async {
    final ok = await tryPin(pin);
    if (ok) {
      _locked = false;
      notifyListeners();
    }
    return ok;
  }

  /// Turns the lock off and forgets the PIN.
  Future<void> disable() async {
    // First, and as "off" rather than removed: if secure storage fails
    // below, a leftover PIN must not lock her out next time.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(onKey, false);
    await _forgetWrongTries();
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
    _pinUnreadable = false;
    _wrongTries = 0;
    _waitUntil = null;
    _backgroundedAt = null;
  }
}
