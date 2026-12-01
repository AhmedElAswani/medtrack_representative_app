import 'package:dio/dio.dart';

import 'api_constants.dart';
import 'token_storage.dart';

class ApiClient {
  ApiClient({required this.tokenStorage, Dio? dio}) : dio = dio ?? Dio() {
    this.dio.options
      ..baseUrl = ApiConstants.baseUrl
      ..connectTimeout = const Duration(seconds: 20)
      ..receiveTimeout = const Duration(seconds: 20)
      ..contentType = Headers.jsonContentType
      ..headers[Headers.acceptHeader] = Headers.jsonContentType;

    this.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          if (options.extra['skipAuth'] != true) {
            final token = await tokenStorage.readValidAccessToken();
            if (token != null) {
              final tokenType = await tokenStorage.readTokenType();
              options.headers['Authorization'] = '$tokenType $token';
            }
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode == 401 &&
              error.requestOptions.extra['skipAuth'] != true) {
            await tokenStorage.clear();
          }
          handler.next(error);
        },
      ),
    );
  }

  final Dio dio;
  final TokenStorage tokenStorage;
}
