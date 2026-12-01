import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../core/network/api_constants.dart';
import '../core/network/token_storage.dart';
import '../models/user_model.dart';

abstract interface class AuthGateway {
  Future<UserModel> login({required String email, required String password});

  Future<void> logout();
}

class AuthRepository implements AuthGateway {
  AuthRepository({required this.apiClient, required this.tokenStorage});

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
      if (accessToken is! String ||
          tokenType is! String ||
          tokenType.toLowerCase() != 'bearer' ||
          expiresIn is! int) {
        throw const FormatException('Invalid token response.');
      }
      await tokenStorage.save(
        accessToken: accessToken,
        tokenType: tokenType,
        expiresInSeconds: expiresIn,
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
  Future<void> logout() => tokenStorage.clear();

  Map<String, dynamic> _jsonObject(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((key, value) => MapEntry(key.toString(), value));
    }
    throw const FormatException('Expected a JSON object.');
  }

  AuthException _requestError(DioException error, {required bool isLogin}) {
    final statusCode = error.response?.statusCode;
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
