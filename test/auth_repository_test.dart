import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medtrack_representative_app/core/network/api_client.dart';
import 'package:medtrack_representative_app/core/network/api_constants.dart';
import 'package:medtrack_representative_app/core/network/token_storage.dart';
import 'package:medtrack_representative_app/repositories/auth_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'login saves token and loads the active Representative profile',
    () async {
      late final String? profileAuthorization;
      final apiClient = _apiClient((request) async {
        if (request.path == AuthEndpoints.login) {
          expect(request.data, {
            'email': 'rep@example.com',
            'password': 'secret',
          });
          expect(request.headers.containsKey('Authorization'), isFalse);
          return _jsonResponse({
            'accessToken': 'test-token',
            'tokenType': 'Bearer',
            'expiresIn': 900,
          });
        }

        expect(request.path, CurrentUserEndpoints.me);
        profileAuthorization = request.headers['Authorization'] as String?;
        return _jsonResponse({
          'id': 'user-1',
          'email': 'rep@example.com',
          'fullName': 'Test Representative',
          'role': 'Representative',
          'companyId': 12,
          'isActive': true,
        });
      });
      final tokenStorage = TokenStorage();
      final repository = AuthRepository(
        apiClient: apiClient,
        tokenStorage: tokenStorage,
      );

      final user = await repository.login(
        email: ' rep@example.com ',
        password: 'secret',
      );

      expect(user.name, 'Test Representative');
      expect(user.role, 'Representative');
      expect(user.displayRole, 'Sales Representative');
      expect(profileAuthorization, 'Bearer test-token');
      expect(await tokenStorage.readValidAccessToken(), 'test-token');
    },
  );

  test(
    'login rejects and clears tokens for non-Representative profiles',
    () async {
      final apiClient = _apiClient((request) async {
        if (request.path == AuthEndpoints.login) {
          return _jsonResponse({
            'accessToken': 'test-token',
            'tokenType': 'Bearer',
            'expiresIn': 900,
          });
        }
        return _jsonResponse({
          'id': 'user-1',
          'email': 'admin@example.com',
          'fullName': 'Company Admin',
          'role': 'CompanyAdmin',
          'companyId': 12,
          'isActive': true,
        });
      });
      final tokenStorage = TokenStorage();
      final repository = AuthRepository(
        apiClient: apiClient,
        tokenStorage: tokenStorage,
      );

      await expectLater(
        repository.login(email: 'admin@example.com', password: 'secret'),
        throwsA(
          isA<AuthException>().having(
            (error) => error.message,
            'message',
            'This account is not an active Representative account.',
          ),
        ),
      );
      expect(await tokenStorage.readValidAccessToken(), isNull);
    },
  );

  test('401 login responses show a generic credentials error', () async {
    final apiClient = _apiClient((request) async {
      return ResponseBody.fromString(
        jsonEncode({'message': 'Invalid email or password.'}),
        401,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });
    final repository = AuthRepository(
      apiClient: apiClient,
      tokenStorage: TokenStorage(),
    );

    await expectLater(
      repository.login(email: 'rep@example.com', password: 'wrong'),
      throwsA(
        isA<AuthException>().having(
          (error) => error.message,
          'message',
          'Invalid email or password.',
        ),
      ),
    );
  });

  test('401 protected responses clear the saved token', () async {
    final tokenStorage = TokenStorage();
    await tokenStorage.save(
      accessToken: 'expired-token',
      tokenType: 'Bearer',
      expiresInSeconds: 900,
    );
    final apiClient = _apiClient((request) async {
      expect(request.headers['Authorization'], 'Bearer expired-token');
      return ResponseBody.fromString(
        jsonEncode({'code': 'UNAUTHENTICATED'}),
        401,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }, tokenStorage: tokenStorage);

    await expectLater(
      apiClient.dio.get(CurrentUserEndpoints.me),
      throwsA(isA<DioException>()),
    );
    expect(await tokenStorage.readValidAccessToken(), isNull);
  });
}

ApiClient _apiClient(
  Future<ResponseBody> Function(RequestOptions request) respond, {
  TokenStorage? tokenStorage,
}) {
  final dio = Dio();
  dio.httpClientAdapter = _CallbackAdapter(respond);
  return ApiClient(tokenStorage: tokenStorage ?? TokenStorage(), dio: dio);
}

ResponseBody _jsonResponse(Object body) {
  return ResponseBody.fromString(
    jsonEncode(body),
    200,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

class _CallbackAdapter implements HttpClientAdapter {
  _CallbackAdapter(this.respond);

  final Future<ResponseBody> Function(RequestOptions request) respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}
