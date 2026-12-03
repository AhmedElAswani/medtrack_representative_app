import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  TokenStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _accessTokenKey = 'auth.accessToken';
  static const _tokenTypeKey = 'auth.tokenType';
  static const _expiresAtKey = 'auth.expiresAtEpochMs';
  static const _refreshTokenKey = 'auth.refreshToken';
  static const _refreshExpiresAtKey = 'auth.refreshExpiresAtEpochMs';
  final FlutterSecureStorage _storage;

  Future<void> save({
    required String accessToken,
    required String tokenType,
    required int expiresInSeconds,
    String? refreshToken,
    int? refreshExpiresInSeconds,
  }) async {
    if (accessToken.isEmpty ||
        tokenType.isEmpty ||
        expiresInSeconds <= 0 ||
        (refreshToken != null &&
            refreshToken.isNotEmpty &&
            refreshExpiresInSeconds != null &&
            refreshExpiresInSeconds <= 0)) {
      throw const FormatException('The authentication token is invalid.');
    }

    final expiresAt = DateTime.now()
        .add(Duration(seconds: expiresInSeconds))
        .millisecondsSinceEpoch;
    try {
      await _storage.write(key: _accessTokenKey, value: accessToken);
      await _storage.write(key: _tokenTypeKey, value: tokenType);
      await _storage.write(key: _expiresAtKey, value: expiresAt.toString());
      if (refreshToken == null || refreshToken.isEmpty) {
        await _storage.delete(key: _refreshTokenKey);
        await _storage.delete(key: _refreshExpiresAtKey);
      } else {
        await _storage.write(key: _refreshTokenKey, value: refreshToken);
        if (refreshExpiresInSeconds != null) {
          final refreshExpiresAt = DateTime.now()
              .add(Duration(seconds: refreshExpiresInSeconds))
              .millisecondsSinceEpoch;
          await _storage.write(
            key: _refreshExpiresAtKey,
            value: refreshExpiresAt.toString(),
          );
        }
      }
    } catch (_) {
      throw const FormatException(
        'Secure storage is unavailable on this device.',
      );
    }
  }

  Future<String?> readValidAccessToken() async {
    try {
      final accessToken = await _storage.read(key: _accessTokenKey);
      final expiresAtValue = await _storage.read(key: _expiresAtKey);
      final expiresAt = expiresAtValue == null
          ? null
          : int.tryParse(expiresAtValue);

      if (accessToken == null ||
          expiresAt == null ||
          expiresAt <= DateTime.now().millisecondsSinceEpoch) {
        return null;
      }
      return accessToken;
    } catch (_) {
      return null;
    }
  }

  Future<String?> readAccessToken() async {
    try {
      return await _storage.read(key: _accessTokenKey);
    } catch (_) {
      return null;
    }
  }

  Future<String> readTokenType() async {
    try {
      return await _storage.read(key: _tokenTypeKey) ?? 'Bearer';
    } catch (_) {
      return 'Bearer';
    }
  }

  Future<String?> readRefreshToken() async {
    try {
      return await _storage.read(key: _refreshTokenKey);
    } catch (_) {
      return null;
    }
  }

  Future<String?> readValidRefreshToken() async {
    final token = await readRefreshToken();
    if (token == null || token.isEmpty) return null;
    try {
      final expiresAtValue = await _storage.read(key: _refreshExpiresAtKey);
      if (expiresAtValue == null) return token;
      final expiresAt = int.tryParse(expiresAtValue);
      if (expiresAt == null ||
          expiresAt <= DateTime.now().millisecondsSinceEpoch) {
        await _storage.delete(key: _refreshTokenKey);
        await _storage.delete(key: _refreshExpiresAtKey);
        return null;
      }
      return token;
    } catch (_) {
      return null;
    }
  }

  Future<bool> isRefreshTokenExpired() async {
    try {
      final expiresAtValue = await _storage.read(key: _refreshExpiresAtKey);
      if (expiresAtValue == null) return false;
      final expiresAt = int.tryParse(expiresAtValue);
      return expiresAt == null ||
          expiresAt <= DateTime.now().millisecondsSinceEpoch;
    } catch (_) {
      return true;
    }
  }

  Future<void> clear() async {
    try {
      await _storage.delete(key: _accessTokenKey);
      await _storage.delete(key: _tokenTypeKey);
      await _storage.delete(key: _expiresAtKey);
      await _storage.delete(key: _refreshTokenKey);
      await _storage.delete(key: _refreshExpiresAtKey);
    } catch (_) {}
  }
}
