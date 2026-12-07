import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The only place the login token is stored or read.
/// Uses encrypted storage (Android Keystore / iOS Keychain).
class TokenStore {
  static const _storage = FlutterSecureStorage();
  static const _key = 'authToken';

  static Future<String?> read() => _storage.read(key: _key);
  static Future<void> write(String token) =>
      _storage.write(key: _key, value: token);
  static Future<void> clear() => _storage.delete(key: _key);
}
