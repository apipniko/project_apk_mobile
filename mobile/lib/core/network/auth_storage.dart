import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthStorage {
  AuthStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _accessTokenKey = 'rawan_access_token';
  static const _refreshTokenKey = 'rawan_refresh_token';
  static const _rememberKey = 'rawan_remember_login';

  Future<void> saveTokens({required String accessToken, required String refreshToken, required bool remember}) async {
    await _storage.write(key: _accessTokenKey, value: accessToken);
    await _storage.write(key: _refreshTokenKey, value: remember ? refreshToken : null);
    await _storage.write(key: _rememberKey, value: remember.toString());
  }

  Future<String?> get accessToken => _storage.read(key: _accessTokenKey);
  Future<String?> get refreshToken => _storage.read(key: _refreshTokenKey);
  Future<bool> get rememberLogin async => (await _storage.read(key: _rememberKey)) == 'true';

  Future<void> clear() async {
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _refreshTokenKey);
    await _storage.delete(key: _rememberKey);
  }
}
