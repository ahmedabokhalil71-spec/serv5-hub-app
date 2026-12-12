import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serv5_hub/core/network/api_service.dart';
import 'package:serv5_hub/core/network/auth_session_manager.dart';
import 'package:serv5_hub/core/network/tocken_storage_service.dart';
import 'package:serv5_hub/core/utils/shared_prefrences_helper.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _InMemoryTokenStorage extends TokenStorageService {
  String? accessToken;
  String? refreshToken;
  String? accessExpiresAt;
  String? refreshExpiresAt;

  @override
  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
    String? accessExpiresAt,
    String? refreshExpiresAt,
  }) async {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
    this.accessExpiresAt = accessExpiresAt;
    if (refreshExpiresAt != null) {
      this.refreshExpiresAt = refreshExpiresAt;
    } else if (refreshToken == null) {
      this.refreshExpiresAt = null;
    }
  }

  @override
  Future<String?> getAccessToken() async => accessToken;

  @override
  Future<String?> getRefreshToken() async => refreshToken;

  @override
  Future<String?> getAccessExpiresAt() async => accessExpiresAt;

  @override
  Future<String?> getRefreshExpiresAt() async => refreshExpiresAt;

  @override
  Future<bool> isAccessTokenExpired({
    Duration clockSkew = const Duration(seconds: 15),
  }) async => false;

  @override
  Future<bool> isRefreshTokenExpired() async => false;

  @override
  Future<bool> hasRefreshToken() async =>
      refreshToken != null && refreshToken!.isNotEmpty;

  @override
  Future<void> clearTokens() async {
    accessToken = null;
    refreshToken = null;
    accessExpiresAt = null;
    refreshExpiresAt = null;
  }
}

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;
  final List<RequestOptions> requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return _handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(String body, int statusCode) =>
    ResponseBody.fromString(
      body,
      statusCode,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>['application/json'],
      },
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<(SharedPrefsHelper, _InMemoryTokenStorage, AuthSessionManager)>
  createSessionHarness() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final SharedPrefsHelper prefs = SharedPrefsHelper(
      sharedPreferences: preferences,
    );
    final _InMemoryTokenStorage storage = _InMemoryTokenStorage();
    final AuthSessionManager session = AuthSessionManager(
      tokenStorage: storage,
      prefsHelper: prefs,
      clearWebViewCookies: () async {},
    );
    await session.persistAuthenticatedSession(
      accessToken: 'expired-access-token',
      refreshToken: 'valid-refresh-token',
      refreshExpiresAt: '2030-01-01T00:00:00Z',
    );
    return (prefs, storage, session);
  }

  test(
    'deduplicates concurrent 401 refreshes and retries both calls',
    () async {
      final (
        SharedPrefsHelper prefs,
        _InMemoryTokenStorage storage,
        AuthSessionManager session,
      ) = await createSessionHarness();

      int refreshCalls = 0;
      final _StubAdapter mainAdapter = _StubAdapter((
        RequestOptions options,
      ) async {
        final String? authHeader = options.headers['Authorization']?.toString();
        if (authHeader == 'Bearer fresh-access-token') {
          return _jsonResponse('{"success":true,"data":{"ok":true}}', 200);
        }
        return _jsonResponse(
          '{"success":false,"message":"Unauthenticated"}',
          401,
        );
      });

      final _StubAdapter refreshAdapter = _StubAdapter((
        RequestOptions options,
      ) async {
        refreshCalls++;
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return _jsonResponse(
          '{"success":true,"data":{"access_token":"fresh-access-token"}}',
          200,
        );
      });

      final ApiService apiService = await ApiService.create(
        prefs,
        tokenStorageService: storage,
        sessionManager: session,
        customDio: Dio(BaseOptions(baseUrl: 'https://hub.example/api/v1/'))
          ..httpClientAdapter = mainAdapter,
        customRefreshDio: Dio(
          BaseOptions(baseUrl: 'https://hub.example/api/v1/'),
        )..httpClientAdapter = refreshAdapter,
        enableLogger: false,
      );

      final results = await Future.wait([
        apiService.get(urlEndPoint: 'attendance/today'),
        apiService.get(urlEndPoint: 'tasks'),
      ]);

      expect(refreshCalls, 1);
      expect(results[0].isRight(), isTrue);
      expect(results[1].isRight(), isTrue);
      expect(storage.accessToken, 'fresh-access-token');
      // Preserves existing refresh token and refresh expiry when server reuses them.
      expect(storage.refreshToken, 'valid-refresh-token');
      expect(storage.refreshExpiresAt, '2030-01-01T00:00:00.000Z');
    },
  );

  test('caps 401 retry loop to a single retry attempt', () async {
    final (
      SharedPrefsHelper prefs,
      _InMemoryTokenStorage storage,
      AuthSessionManager session,
    ) = await createSessionHarness();

    int refreshCalls = 0;
    final _StubAdapter mainAdapter = _StubAdapter(
      (_) async => _jsonResponse(
        '{"success":false,"message":"Still unauthorized"}',
        401,
      ),
    );
    final _StubAdapter refreshAdapter = _StubAdapter((_) async {
      refreshCalls++;
      return _jsonResponse(
        '{"success":true,"data":{"access_token":"still-rejected-token"}}',
        200,
      );
    });

    final ApiService apiService = await ApiService.create(
      prefs,
      tokenStorageService: storage,
      sessionManager: session,
      customDio: Dio(BaseOptions(baseUrl: 'https://hub.example/api/v1/'))
        ..httpClientAdapter = mainAdapter,
      customRefreshDio: Dio(BaseOptions(baseUrl: 'https://hub.example/api/v1/'))
        ..httpClientAdapter = refreshAdapter,
      enableLogger: false,
    );

    final result = await apiService.get(urlEndPoint: 'attendance/today');

    expect(result.isLeft(), isTrue);
    expect(refreshCalls, 1);
    expect(mainAdapter.requests, hasLength(2));
  });

  test(
    'definitive 401 from refresh clears session and marks expired',
    () async {
      final (
        SharedPrefsHelper prefs,
        _InMemoryTokenStorage storage,
        AuthSessionManager session,
      ) = await createSessionHarness();

      final _StubAdapter mainAdapter = _StubAdapter(
        (_) async => _jsonResponse('{"message":"Expired"}', 401),
      );
      final _StubAdapter refreshAdapter = _StubAdapter(
        (_) async => _jsonResponse('{"message":"Invalid refresh token"}', 401),
      );

      final ApiService apiService = await ApiService.create(
        prefs,
        tokenStorageService: storage,
        sessionManager: session,
        customDio: Dio(BaseOptions(baseUrl: 'https://hub.example/api/v1/'))
          ..httpClientAdapter = mainAdapter,
        customRefreshDio: Dio(
          BaseOptions(baseUrl: 'https://hub.example/api/v1/'),
        )..httpClientAdapter = refreshAdapter,
        enableLogger: false,
      );

      final result = await apiService.get(urlEndPoint: 'attendance/today');

      expect(result.isLeft(), isTrue);
      expect(session.isAuthenticated, isFalse);
      expect(session.sessionExpired, isTrue);
      expect(storage.accessToken, isNull);
    },
  );

  test(
    'updateCachedUser rejects stale epoch after logout or re-login',
    () async {
      final (_, _, AuthSessionManager session) = await createSessionHarness();

      final int staleEpoch = session.sessionEpoch;
      await session.clearSession();

      final bool wroteAfterLogout = await session.updateCachedUser(
        userJson: <String, dynamic>{
          'user': <String, dynamic>{'id': 1, 'role': 'super_admin'},
        },
        expectedEpoch: staleEpoch,
      );
      expect(wroteAfterLogout, isFalse);
      expect(session.cachedUserJson, isNull);
      expect(session.userRole, isNull);
    },
  );

  test('sanitizeLogLine redacts tokens, credentials, PII, and GPS/Wi-Fi', () {
    const String raw =
        '{"access_token":"tok_abc","refresh_token":"ref_xyz",'
        '"password":"pw_value","email":"user@example.com",'
        '"phone":"+201000000000","latitude":30.0444,"longitude":31.2357,'
        '"wifi_ssid":"OfficeNet","wifi_bssid":"AA:BB:CC:DD:EE:FF"} '
        'Authorization: Bearer eyJhbGciOiJIUzI1NiJ9.payload.sig';

    final String sanitized = ApiService.sanitizeLogLine(raw);

    expect(sanitized, isNot(contains('tok_abc')));
    expect(sanitized, isNot(contains('ref_xyz')));
    expect(sanitized, isNot(contains('pw_value')));
    expect(sanitized, isNot(contains('user@example.com')));
    expect(sanitized, isNot(contains('+201000000000')));
    expect(sanitized, isNot(contains('30.0444')));
    expect(sanitized, isNot(contains('31.2357')));
    expect(sanitized, isNot(contains('OfficeNet')));
    expect(sanitized, isNot(contains('AA:BB:CC:DD:EE:FF')));
    expect(sanitized, isNot(contains('eyJhbGciOiJIUzI1NiJ9')));
    expect(sanitized, contains('Bearer [REDACTED]'));
  });
}
