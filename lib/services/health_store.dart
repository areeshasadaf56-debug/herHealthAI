import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// SharedPreferences, with her health data encrypted (AES-256-GCM).
///
/// Use this instead of SharedPreferences for anything in [_healthKeys];
/// other keys pass straight through. The encryption key is kept in the
/// Android Keystore / iOS Keychain, never next to the data.
///
/// Values saved as plain text by older versions are encrypted the first
/// time the store opens. Nothing is ever dropped:
///  * a plain value is replaced only by a copy proven to decrypt;
///  * if the phone won't hand over the key, the app keeps working and
///    saves plain text, which is encrypted at the next successful start;
///  * a value that can't be decrypted is set aside, not overwritten.
class HealthStore {
  HealthStore._(this._prefs, this._key);

  static const _healthKeys = {
    // cycle_provider.dart
    'lastPeriodStart',
    'cycleLength',
    'periodDuration',
    'dailyLogs',
    'periodStarts',
    'cycleSync',
    'remindersEnabled',
    'userName',
    // reminder_service.dart (includes pill reminders)
    'reminderSettings',
    // pcos_comfort.dart
    'pcosDoctorNotes',
    'pcosDoctorQuestions',
    'pcosPrefFemaleDoctor',
    'pcosPrefExternalScan',
  };
  static const _healthKeyPrefixes = [
    'health_profile_cache_', // health_profile_service.dart
    'weekly_insights_', // insights_service.dart
  ];

  static const _marker = 'enc1:';
  static const _asidePrefix = 'locked:';
  static const _nonceLength = 12;
  static const _macLength = 16;

  static const _keyName = 'healthDataKey';

  // Its own namespace, and no reset on error: the plugin's default is to
  // erase everything it holds when one read fails, which here would mean
  // losing every encrypted value.
  static const _keyStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      resetOnError: false,
      storageNamespace: 'saheli_health',
    ),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  static final _cipher = DartAesGcm();
  static final _random = Random.secure();

  static HealthStore? _open;
  static ({SharedPreferences prefs, Future<HealthStore> store})? _opening;

  final SharedPreferences _prefs;

  /// Null when the phone's secure storage isn't available.
  final SecretKeyData? _key;

  static Future<HealthStore> getInstance() async {
    final prefs = await SharedPreferences.getInstance();
    final open = _open;
    if (open != null && identical(open._prefs, prefs)) return open;
    var opening = _opening;
    if (opening == null || !identical(opening.prefs, prefs)) {
      opening = (prefs: prefs, store: _openStore(prefs));
      _opening = opening;
    }
    return opening.store;
  }

  static Future<HealthStore> _openStore(SharedPreferences prefs) async {
    final store = HealthStore._(prefs, await _loadKey());
    if (store._key != null) {
      await store._recoverSetAside();
      await store._encryptPlainValues();
    }
    return _open = store;
  }

  static Future<SecretKeyData?> _loadKey() async {
    try {
      var saved = await _readKey();
      if (saved == null) {
        await _keyStorage.write(
          key: _keyName,
          value: base64Encode(_randomBytes(32)),
        );
        // Only use a key that is certain to be there next time.
        saved = await _keyStorage.read(key: _keyName);
      }
      if (saved == null) return null;
      final bytes = base64Decode(saved);
      return bytes.length == 32 ? SecretKeyData(bytes) : null;
    } catch (e) {
      debugPrint('HealthStore: secure storage unavailable ($e).');
      return null;
    }
  }

  /// Some phones' keystores fail now and then, so an error is tried again.
  static Future<String?> _readKey() async {
    for (var attempt = 1; ; attempt++) {
      try {
        return await _keyStorage.read(key: _keyName);
      } on Exception catch (e) {
        // No plugin at all (unit tests): trying again can't help.
        if (e is MissingPluginException || attempt == 3) rethrow;
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
    }
  }

  static Uint8List _randomBytes(int length) =>
      Uint8List.fromList(List.generate(length, (_) => _random.nextInt(256)));

  /// Whether [key] holds health data. Per-account keys look like
  /// "dailyLogs:userId".
  static bool _isHealthKey(String key) =>
      _healthKeys.contains(key.split(':').first) ||
      _healthKeyPrefixes.any(key.startsWith);

  static bool _isEncrypted(Object? raw) =>
      raw is String && raw.startsWith(_marker);

  // The key's name is authenticated too, so a value only opens under the
  // key (and account) it was saved for.
  String _encrypt(String key, Object value) {
    final nonce = _randomBytes(_nonceLength);
    final box = _cipher.encryptSync(
      utf8.encode(jsonEncode(value)),
      secretKeyData: _key!,
      nonce: nonce,
      aad: utf8.encode(key),
    );
    return _marker + base64Encode(box.concatenation());
  }

  /// The value in [raw], or null if it can't be decrypted.
  Object? _decrypt(String key, String raw) {
    final secret = _key;
    if (secret == null) return null;
    try {
      final box = SecretBox.fromConcatenation(
        base64Decode(raw.substring(_marker.length)),
        nonceLength: _nonceLength,
        macLength: _macLength,
      );
      final plain = _cipher.decryptSync(
        box,
        secretKeyData: secret,
        aad: utf8.encode(key),
      );
      return jsonDecode(utf8.decode(plain));
    } catch (_) {
      debugPrint('HealthStore: a saved value could not be decrypted.');
      return null;
    }
  }

  Future<void> _encryptPlainValues() async {
    for (final key in _prefs.getKeys().toList()) {
      if (!_isHealthKey(key)) continue;
      final value = _prefs.get(key);
      if (value == null || _isEncrypted(value)) continue;
      try {
        final sealed = _encrypt(key, value);
        if (jsonEncode(_decrypt(key, sealed)) != jsonEncode(value)) continue;
        await _prefs.setString(key, sealed);
      } catch (e) {
        debugPrint('HealthStore: a value stays unencrypted for now ($e).');
      }
    }
  }

  /// Brings back values set aside while the phone withheld the key.
  Future<void> _recoverSetAside() async {
    for (final asideKey in _prefs.getKeys().toList()) {
      if (!asideKey.startsWith(_asidePrefix)) continue;
      final key = asideKey.substring(_asidePrefix.length);
      final raw = _prefs.getString(asideKey);
      final old = raw == null ? null : _decrypt(key, raw);
      if (old == null) continue;
      final now = _get(key);
      if (now == null) {
        await _set(key, old);
      } else if (key.split(':').first == 'dailyLogs') {
        // One entry per day, kept only on this phone: join both, and
        // what she logged last wins.
        try {
          final joined = {
            ...jsonDecode(old as String) as Map<String, dynamic>,
            ...jsonDecode(now as String) as Map<String, dynamic>,
          };
          await _set(key, jsonEncode(joined));
        } catch (_) {
          continue;
        }
      }
      await _prefs.remove(asideKey);
    }
  }

  // ---- The parts of SharedPreferences the app uses ----------------------

  Object? _get(String key) {
    final raw = _prefs.get(key);
    return _isHealthKey(key) && _isEncrypted(raw)
        ? _decrypt(key, raw! as String)
        : raw;
  }

  Future<bool> _set(String key, Object value) async {
    if (_isHealthKey(key)) {
      final old = _prefs.get(key);
      final aside = '$_asidePrefix$key';
      if (_isEncrypted(old) &&
          !_prefs.containsKey(aside) &&
          _decrypt(key, old! as String) == null) {
        // Not awaited: writes must reach SharedPreferences in the order
        // they were made.
        unawaited(_prefs.setString(aside, old as String));
      }
      if (_key != null) return _prefs.setString(key, _encrypt(key, value));
    }
    return switch (value) {
      final String v => _prefs.setString(key, v),
      final int v => _prefs.setInt(key, v),
      final bool v => _prefs.setBool(key, v),
      final List<String> v => _prefs.setStringList(key, v),
      _ => throw ArgumentError.value(value, key, 'unsupported type'),
    };
  }

  String? getString(String key) => switch (_get(key)) {
    final String v => v,
    _ => null,
  };

  int? getInt(String key) => switch (_get(key)) {
    final int v => v,
    _ => null,
  };

  bool? getBool(String key) => switch (_get(key)) {
    final bool v => v,
    _ => null,
  };

  List<String>? getStringList(String key) => switch (_get(key)) {
    final List<Object?> v => v.whereType<String>().toList(),
    _ => null,
  };

  Future<bool> setString(String key, String value) => _set(key, value);
  Future<bool> setInt(String key, int value) => _set(key, value);
  Future<bool> setBool(String key, bool value) => _set(key, value);
  Future<bool> setStringList(String key, List<String> value) =>
      _set(key, value);

  bool containsKey(String key) => _prefs.containsKey(key);
  Set<String> getKeys() => _prefs.getKeys();

  Future<bool> remove(String key) {
    unawaited(_prefs.remove('$_asidePrefix$key'));
    return _prefs.remove(key);
  }
}
