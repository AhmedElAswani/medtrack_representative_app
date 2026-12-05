import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../core/network/api_constants.dart';
import '../core/network/token_storage.dart';
import '../models/user_model.dart';

abstract interface class AuthGateway {
  Future<UserModel> login({required String email, required String password});

  Future<UserModel?> restoreSession();

  Future<void> logout();
}

abstract interface class SessionExpirationAwareAuthGateway {
  void setSessionExpiredHandler(void Function() handler);
}

class AuthRepository implements AuthGateway, SessionExpirationAwareAuthGateway {
  AuthRepository({required this.apiClient, required this.tokenStorage}) {
    apiClient.setRefreshAccessToken(refreshSession);
  }

  final ApiClient apiClient;
  final TokenStorage tokenStorage;

  @override
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    late final Response<dynamic> loginResponse;
    try {
      loginResponse = await apiClient.dio.post(
        AuthEndpoints.login,
        data: {'email': email.trim(), 'password': password},
        options: Options(extra: const {'skipAuth': true}),
      );
    } on DioException catch (error) {
      throw _requestError(error, isLogin: true);
    }

    late final Map<String, dynamic> tokenData;
    try {
      tokenData = _jsonObject(loginResponse.data);
      final accessToken = tokenData['accessToken'];
      final tokenType = tokenData['tokenType'];
      final expiresIn = tokenData['expiresIn'];
      final refreshToken = tokenData['refreshToken'];
      final refreshExpiresIn = tokenData['refreshExpiresIn'];
      if (accessToken is! String ||
          tokenType is! String ||
          tokenType.toLowerCase() != 'bearer' ||
          expiresIn is! int ||
          refreshToken is! String ||
          refreshToken.isEmpty ||
          refreshExpiresIn is! int ||
          refreshExpiresIn <= 0) {
        throw const FormatException('Invalid token response.');
      }
      await tokenStorage.save(
        accessToken: accessToken,
        tokenType: tokenType,
        expiresInSeconds: expiresIn,
        refreshToken: refreshToken,
        refreshExpiresInSeconds: refreshExpiresIn,
      );
    } on FormatException {
      await tokenStorage.clear();
      throw const AuthException(
        'The server returned an invalid sign-in response.',
      );
    }

    late final Response<dynamic> profileResponse;
    try {
      profileResponse = await apiClient.dio.get(CurrentUserEndpoints.me);
    } on DioException catch (error) {
      await tokenStorage.clear();
      throw _requestError(error, isLogin: false);
    }

    late final UserModel user;
    try {
      user = UserModel.fromJson(_jsonObject(profileResponse.data));
    } on FormatException {
      await tokenStorage.clear();
      throw const AuthException(
        'The server returned an invalid account profile.',
      );
    }

    if (user.role != 'Representative' || !user.isActive) {
      await tokenStorage.clear();
      throw const AuthException(
        'This account is not an active Representative account.',
      );
    }

    return user;
  }

  @override
  void setSessionExpiredHandler(void Function() handler) {
    apiClient.setUnauthorizedHandler(handler);
  }

  @override
  Future<void> logout() async {
    var logoutFailed = false;
    try {
      var refreshToken = await tokenStorage.readRefreshToken();
      var accessToken = await tokenStorage.readValidAccessToken();
      if (refreshToken != null &&
          accessToken == null &&
          !await tokenStorage.isRefreshTokenExpired()) {
        await apiClient.refreshAccessToken();
        refreshToken = await tokenStorage.readRefreshToken();
        accessToken = await tokenStorage.readValidAccessToken();
      }

      if (refreshToken != null && accessToken != null) {
        await apiClient.dio.post(
          AuthEndpoints.logout,
          data: {'refreshToken': refreshToken},
          options: Options(extra: const {'skipRefresh': true}),
        );
      }
    } on DioException {
      logoutFailed = true;
    } finally {
      await tokenStorage.clear();
    }

    if (logoutFailed) {
      throw const AuthException(
        'Signed out locally, but server logout could not be confirmed.',
      );
    }
  }

  Future<bool> refreshSession() async {
    final refreshToken = await tokenStorage.readValidRefreshToken();
    if (refreshToken == null) {
      await tokenStorage.clear();
      return false;
    }

    try {
      final response = await apiClient.dio.post(
        AuthEndpoints.refresh,
        data: {'refreshToken': refreshToken},
        options: Options(extra: const {'skipAuth': true, 'skipRefresh': true}),
      );
      final tokenData = _jsonObject(response.data);
      final accessToken = tokenData['accessToken'];
      final tokenType = tokenData['tokenType'];
      final expiresIn = tokenData['expiresIn'];
      final rotatedRefreshToken = tokenData['refreshToken'];
      final refreshExpiresIn = tokenData['refreshExpiresIn'];
      if (accessToken is! String ||
          accessToken.isEmpty ||
          tokenType is! String ||
          tokenType.toLowerCase() != 'bearer' ||
          expiresIn is! int ||
          expiresIn <= 0 ||
          rotatedRefreshToken is! String ||
          rotatedRefreshToken.isEmpty ||
          refreshExpiresIn is! int ||
          refreshExpiresIn <= 0) {
        throw const FormatException('Invalid refresh response.');
      }

      await tokenStorage.save(
        accessToken: accessToken,
        tokenType: tokenType,
        expiresInSeconds: expiresIn,
        refreshToken: rotatedRefreshToken,
        refreshExpiresInSeconds: refreshExpiresIn,
      );
      return true;
    } on DioException {
      await tokenStorage.clear();
      return false;
    } on FormatException {
      await tokenStorage.clear();
      return false;
    }
  }

  @override
  Future<UserModel?> restoreSession() async {
    final token = await tokenStorage.readValidAccessToken();
    if (token == null && !await apiClient.refreshAccessToken()) {
      await tokenStorage.clear();
      return null;
    }

    try {
      final profileResponse = await apiClient.dio.get(CurrentUserEndpoints.me);
      final user = UserModel.fromJson(_jsonObject(profileResponse.data));
      if (user.role != 'Representative' || !user.isActive) {
        await tokenStorage.clear();
        return null;
      }
      return user;
    } on DioException catch (error) {
      if (error.response?.statusCode == 401) {
        await tokenStorage.clear();
        return null;
      }
      rethrow;
    } on FormatException {
      await tokenStorage.clear();
      rethrow;
    }
  }

  Map<String, dynamic> _jsonObject(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((key, value) => MapEntry(key.toString(), value));
    }
    throw const FormatException('Expected a JSON object.');
  }

  AuthException _requestError(DioException error, {required bool isLogin}) {
    final statusCode = error.response?.statusCode;
    final responseData = error.response?.data;
    final errorCode = responseData is Map
        ? responseData['code']?.toString()
        : null;
    if (isLogin && errorCode == 'ACCOUNT_PENDING_ACTIVATION') {
      return const AuthException(
        'Your account is pending activation. Open the invitation link to set your password.',
      );
    }
    if (isLogin && statusCode == 401) {
      return const AuthException('Invalid email or password.');
    }
    if (!isLogin && statusCode == 401) {
      return const AuthException('Your session has expired. Please sign in.');
    }
    if (statusCode == 403) {
      return const AuthException(
        'This account is not permitted to use the Representative app.',
      );
    }
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return const AuthException('The connection to MedTrack timed out.');
    }
    if (error.type == DioExceptionType.connectionError) {
      return const AuthException(
        'Could not reach MedTrack. Check your network connection.',
      );
    }
    return const AuthException('Unable to sign in. Please try again.');
  }
}

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}
