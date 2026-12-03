import 'dart:convert';

import 'package:dio/dio.dart';

import 'api_constants.dart';
import 'token_storage.dart';

typedef RefreshAccessToken = Future<bool> Function();
typedef UnauthorizedHandler = void Function();

class ApiClient {
  ApiClient({
    required this.tokenStorage,
    Dio? dio,
    this._refreshAccessToken,
    this._onUnauthorized,
  }) {
    this.dio = dio ?? Dio();
    this.dio.options
      ..baseUrl = ApiConstants.baseUrl
      ..connectTimeout = const Duration(seconds: 20)
      ..receiveTimeout = const Duration(seconds: 20)
      ..contentType = Headers.jsonContentType
      ..headers[Headers.acceptHeader] = Headers.jsonContentType;

    this.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          if (options.extra['skipAuth'] == true) {
            handler.next(options);
            return;
          }

          options.extra['accessTokenUsed'] = await tokenStorage
              .readAccessToken();
          final token = await tokenStorage.readValidAccessToken();
          if (token != null) {
            final tokenType = await tokenStorage.readTokenType();
            options.headers['Authorization'] = '$tokenType $token';
          } else {
            options.headers.remove('Authorization');
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode != 401 ||
              error.requestOptions.extra['skipAuth'] == true ||
              error.requestOptions.extra['skipRefresh'] == true) {
            handler.next(error);
            return;
          }

          final requestOptions = error.requestOptions;
          final requestToken =
              requestOptions.extra['accessTokenUsed'] as String?;
          final currentToken = await tokenStorage.readAccessToken();
          if (requestToken != currentToken) {
            if (requestToken != null &&
                currentToken != null &&
                _hasSameSubject(requestToken, currentToken)) {
              await _retryWithToken(requestOptions, currentToken, handler);
            } else {
              handler.next(error);
            }
            return;
          }

          final refreshed = await refreshAccessToken();
          if (!refreshed) {
            await _expireSession();
            handler.next(error);
            return;
          }

          final token = await tokenStorage.readValidAccessToken();
          if (token == null) {
            await _expireSession();
            handler.next(error);
            return;
          }
          await _retryWithToken(requestOptions, token, handler);
        },
      ),
    );
  }

  late final Dio dio;
  final TokenStorage tokenStorage;
  RefreshAccessToken? _refreshAccessToken;
  UnauthorizedHandler? _onUnauthorized;
  Future<bool>? _refreshFuture;

  void setRefreshAccessToken(RefreshAccessToken refreshAccessToken) {
    _refreshAccessToken = refreshAccessToken;
  }

  void setUnauthorizedHandler(UnauthorizedHandler handler) {
    _onUnauthorized = handler;
  }

  Future<bool> refreshAccessToken() async {
    final inFlight = _refreshFuture;
    if (inFlight != null) return inFlight;

    final refresh = _refreshAccessToken;
    if (refresh == null) return false;

    final future = Future<bool>.sync(refresh);
    _refreshFuture = future;
    try {
      return await future;
    } finally {
      if (identical(_refreshFuture, future)) {
        _refreshFuture = null;
      }
    }
  }

  Future<void> _retryWithToken(
    RequestOptions requestOptions,
    String token,
    ErrorInterceptorHandler handler,
  ) async {
    final tokenType = await tokenStorage.readTokenType();
    requestOptions
      ..extra['skipRefresh'] = true
      ..extra['accessTokenUsed'] = token
      ..headers['Authorization'] = '$tokenType $token';
    try {
      final response = await dio.fetch<dynamic>(requestOptions);
      handler.resolve(response);
    } on DioException catch (retryError) {
      if (retryError.response?.statusCode == 401) {
        await _expireSession();
      }
      handler.next(retryError);
    }
  }

  Future<void> _expireSession() async {
    await tokenStorage.clear();
    _onUnauthorized?.call();
  }

  bool _hasSameSubject(String firstToken, String secondToken) {
    final firstSubject = _subject(firstToken);
    return firstSubject != null && firstSubject == _subject(secondToken);
  }

  String? _subject(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return null;
    try {
      final payload = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );
      final claims = jsonDecode(payload);
      return claims is Map && claims['sub'] is String
          ? claims['sub'] as String
          : null;
    } on FormatException {
      return null;
    }
  }
}
