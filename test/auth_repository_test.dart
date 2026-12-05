import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:medtrack_representative_app/core/network/api_client.dart';
import 'package:medtrack_representative_app/core/network/api_constants.dart';
import 'package:medtrack_representative_app/core/network/token_storage.dart';
import 'package:medtrack_representative_app/repositories/auth_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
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
            'refreshToken': 'refresh-token',
            'refreshExpiresIn': 2592000,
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
      expect(await tokenStorage.readRefreshToken(), 'refresh-token');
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
            'refreshToken': 'refresh-token',
            'refreshExpiresIn': 2592000,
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

  test('pending invitation accounts receive an activation message', () async {
    final apiClient = _apiClient((request) async {
      return ResponseBody.fromString(
        jsonEncode({
          'code': 'ACCOUNT_PENDING_ACTIVATION',
          'message': 'Accept your invitation before signing in.',
        }),
        403,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });
    final tokenStorage = TokenStorage();
    final repository = AuthRepository(
      apiClient: apiClient,
      tokenStorage: tokenStorage,
    );

    await expectLater(
      repository.login(email: 'rep@example.com', password: 'secret'),
      throwsA(
        isA<AuthException>().having(
          (error) => error.message,
          'message',
          'Your account is pending activation. Open the invitation link to set your password.',
        ),
      ),
    );
    expect(await tokenStorage.readValidAccessToken(), isNull);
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

  test('expired access token leaves a valid refresh token available', () async {
    final tokenStorage = TokenStorage();
    await tokenStorage.save(
      accessToken: 'expired-access-token',
      tokenType: 'Bearer',
      expiresInSeconds: 1,
      refreshToken: 'still-valid-refresh-token',
      refreshExpiresInSeconds: 3600,
    );
    await Future<void>.delayed(const Duration(milliseconds: 1100));

    expect(await tokenStorage.readValidAccessToken(), isNull);
    expect(
      await tokenStorage.readValidRefreshToken(),
      'still-valid-refresh-token',
    );
  });

  test('refresh rotates and securely stores the new token pair', () async {
    final tokenStorage = TokenStorage();
    await tokenStorage.save(
      accessToken: 'old-access-token',
      tokenType: 'Bearer',
      expiresInSeconds: 1,
      refreshToken: 'old-refresh-token',
      refreshExpiresInSeconds: 3600,
    );
    final requests = <RequestOptions>[];
    final apiClient = _apiClient((request) async {
      requests.add(request);
      expect(request.path, AuthEndpoints.refresh);
      expect(request.data, {'refreshToken': 'old-refresh-token'});
      expect(request.extra['skipAuth'], isTrue);
      expect(request.headers.containsKey('Authorization'), isFalse);
      return _jsonResponse(
        _tokenResponse(
          accessToken: 'new-access-token',
          refreshToken: 'new-refresh-token',
        ),
      );
    }, tokenStorage: tokenStorage);
    final repository = AuthRepository(
      apiClient: apiClient,
      tokenStorage: tokenStorage,
    );

    expect(await repository.refreshSession(), isTrue);
    expect(requests, hasLength(1));
    expect(await tokenStorage.readValidAccessToken(), 'new-access-token');
    expect(await tokenStorage.readRefreshToken(), 'new-refresh-token');
  });

  test('revoked refresh token clears the complete local session', () async {
    final tokenStorage = TokenStorage();
    await tokenStorage.save(
      accessToken: 'old-access-token',
      tokenType: 'Bearer',
      expiresInSeconds: 3600,
      refreshToken: 'revoked-refresh-token',
      refreshExpiresInSeconds: 3600,
    );
    final apiClient = _apiClient((request) async {
      expect(request.path, AuthEndpoints.refresh);
      return ResponseBody.fromString(
        jsonEncode({
          'code': 'INVALID_REFRESH_TOKEN',
          'message': 'The refresh token is invalid or expired.',
        }),
        401,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }, tokenStorage: tokenStorage);
    final repository = AuthRepository(
      apiClient: apiClient,
      tokenStorage: tokenStorage,
    );

    expect(await repository.refreshSession(), isFalse);
    expect(await tokenStorage.readAccessToken(), isNull);
    expect(await tokenStorage.readRefreshToken(), isNull);
  });

  test('expired refresh token is cleared without a network request', () async {
    final tokenStorage = TokenStorage();
    await tokenStorage.save(
      accessToken: 'expired-access-token',
      tokenType: 'Bearer',
      expiresInSeconds: 1,
      refreshToken: 'expired-refresh-token',
      refreshExpiresInSeconds: 1,
    );
    var requestCount = 0;
    final apiClient = _apiClient((request) async {
      requestCount++;
      return _jsonResponse({});
    }, tokenStorage: tokenStorage);
    final repository = AuthRepository(
      apiClient: apiClient,
      tokenStorage: tokenStorage,
    );
    await Future<void>.delayed(const Duration(milliseconds: 1100));

    expect(await repository.refreshSession(), isFalse);
    expect(requestCount, 0);
    expect(await tokenStorage.readAccessToken(), isNull);
    expect(await tokenStorage.readRefreshToken(), isNull);
  });

  test('concurrent 401 requests share refresh and retry once each', () async {
    final tokenStorage = TokenStorage();
    await tokenStorage.save(
      accessToken: _jwtForSubject('rep-1', 'old'),
      tokenType: 'Bearer',
      expiresInSeconds: 3600,
      refreshToken: 'old-refresh-token',
      refreshExpiresInSeconds: 7200,
    );
    var refreshCount = 0;
    final pathCounts = <String, int>{};
    final apiClient = _apiClient((request) async {
      if (request.path == AuthEndpoints.refresh) {
        refreshCount++;
        expect(request.data, {'refreshToken': 'old-refresh-token'});
        await Future<void>.delayed(const Duration(milliseconds: 10));
        return _jsonResponse(
          _tokenResponse(
            accessToken: _jwtForSubject('rep-1', 'new'),
            refreshToken: 'new-refresh-token',
          ),
        );
      }

      final requestCount = (pathCounts[request.path] ?? 0) + 1;
      pathCounts[request.path] = requestCount;
      if (requestCount == 1) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return ResponseBody.fromString(
          jsonEncode({'code': 'UNAUTHENTICATED'}),
          401,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      }
      expect(request.headers['Authorization'], startsWith('Bearer '));
      return _jsonResponse({'path': request.path});
    }, tokenStorage: tokenStorage);
    AuthRepository(apiClient: apiClient, tokenStorage: tokenStorage);

    final responses = await Future.wait([
      apiClient.dio.get('/protected/one'),
      apiClient.dio.get('/protected/two'),
    ]);

    expect(responses, hasLength(2));
    expect(refreshCount, 1);
    expect(pathCounts, {'/protected/one': 2, '/protected/two': 2});
    expect(await tokenStorage.readRefreshToken(), 'new-refresh-token');
  });

  test(
    'logout revokes the current refresh token before local cleanup',
    () async {
      final tokenStorage = TokenStorage();
      await tokenStorage.save(
        accessToken: 'active-access-token',
        tokenType: 'Bearer',
        expiresInSeconds: 3600,
        refreshToken: 'active-refresh-token',
        refreshExpiresInSeconds: 7200,
      );
      final apiClient = _apiClient((request) async {
        expect(request.path, AuthEndpoints.logout);
        expect(request.data, {'refreshToken': 'active-refresh-token'});
        expect(request.headers['Authorization'], 'Bearer active-access-token');
        expect(await tokenStorage.readRefreshToken(), 'active-refresh-token');
        return _jsonResponse({'message': 'Logged out.'});
      }, tokenStorage: tokenStorage);
      final repository = AuthRepository(
        apiClient: apiClient,
        tokenStorage: tokenStorage,
      );

      await repository.logout();

      expect(await tokenStorage.readAccessToken(), isNull);
      expect(await tokenStorage.readRefreshToken(), isNull);
    },
  );

  test('logout clears credentials when server revocation fails', () async {
    final tokenStorage = TokenStorage();
    await tokenStorage.save(
      accessToken: 'active-access-token',
      tokenType: 'Bearer',
      expiresInSeconds: 3600,
      refreshToken: 'active-refresh-token',
      refreshExpiresInSeconds: 7200,
    );
    final apiClient = _apiClient((request) async {
      expect(request.path, AuthEndpoints.logout);
      return ResponseBody.fromString(
        jsonEncode({'code': 'UNAUTHENTICATED'}),
        401,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }, tokenStorage: tokenStorage);
    final repository = AuthRepository(
      apiClient: apiClient,
      tokenStorage: tokenStorage,
    );

    await expectLater(
      repository.logout(),
      throwsA(
        isA<AuthException>().having(
          (error) => error.message,
          'message',
          'Signed out locally, but server logout could not be confirmed.',
        ),
      ),
    );
    expect(await tokenStorage.readAccessToken(), isNull);
    expect(await tokenStorage.readRefreshToken(), isNull);
  });
}

Map<String, Object> _tokenResponse({
  required String accessToken,
  required String refreshToken,
}) => {
  'accessToken': accessToken,
  'tokenType': 'Bearer',
  'expiresIn': 900,
  'refreshToken': refreshToken,
  'refreshExpiresIn': 2592000,
};

String _jwtForSubject(String subject, String signature) {
  final payload = base64Url
      .encode(utf8.encode(jsonEncode({'sub': subject})))
      .replaceAll('=', '');
  return 'header.$payload.$signature';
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
