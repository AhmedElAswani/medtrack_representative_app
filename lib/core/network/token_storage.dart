import 'package:shared_preferences/shared_preferences.dart';

class TokenStorage {
  static const _accessTokenKey = 'auth.accessToken';
  static const _tokenTypeKey = 'auth.tokenType';
  static const _expiresAtKey = 'auth.expiresAtEpochMs';

  Future<void> save({
    required String accessToken,
    required String tokenType,
    required int expiresInSeconds,
  }) async {
    if (accessToken.isEmpty || tokenType.isEmpty || expiresInSeconds <= 0) {
      throw const FormatException('The authentication token is invalid.');
    }

    final preferences = await SharedPreferences.getInstance();
    final expiresAt = DateTime.now()
        .add(Duration(seconds: expiresInSeconds))
        .millisecondsSinceEpoch;
    await preferences.setString(_accessTokenKey, accessToken);
    await preferences.setString(_tokenTypeKey, tokenType);
    await preferences.setInt(_expiresAtKey, expiresAt);
  }

  Future<String?> readValidAccessToken() async {
    final preferences = await SharedPreferences.getInstance();
    final accessToken = preferences.getString(_accessTokenKey);
    final expiresAt = preferences.getInt(_expiresAtKey);

    if (accessToken == null ||
        expiresAt == null ||
        expiresAt <= DateTime.now().millisecondsSinceEpoch) {
      if (accessToken != null || expiresAt != null) {
        await clear();
      }
      return null;
    }

    return accessToken;
  }

  Future<String> readTokenType() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getString(_tokenTypeKey) ?? 'Bearer';
  }

  Future<void> clear() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_accessTokenKey);
    await preferences.remove(_tokenTypeKey);
    await preferences.remove(_expiresAtKey);
  }
}
