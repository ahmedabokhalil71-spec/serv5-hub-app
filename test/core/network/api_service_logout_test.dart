import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serv5_hub/core/network/api_service.dart';
import 'package:serv5_hub/core/network/auth_session_manager.dart';
import 'package:serv5_hub/core/network/tocken_storage_service.dart';
import 'package:serv5_hub/core/utils/shared_prefrences_helper.dart';
import 'package:serv5_hub/features/auth/data/datasource/auth_remote_data_source.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemoryTokenStorage extends TokenStorageService {
  String? accessToken;
  String? refreshToken;

  @override
  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
    String? accessExpiresAt,
    String? refreshExpiresAt,
  }) async {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
  }

  @override
  Future<String?> getAccessToken() async => accessToken;

  @override
  Future<String?> getRefreshToken() async => refreshToken;

  @override
  Future<bool> isAccessTokenExpired({
    Duration clockSkew = const Duration(seconds: 15),
  }) async => false;

  @override
  Future<bool> hasRefreshToken() async => refreshToken != null;

  @override
  Future<void> clearTokens() async {
    accessToken = null;
    refreshToken = null;
  }
}

class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter({this.handleRequest});

  final Future<ResponseBody> Function(RequestOptions options)? handleRequest;
  final List<RequestOptions> requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final Future<ResponseBody> Function(RequestOptions options)? handler =
        handleRequest;
    if (handler != null) return handler(options);
    return ResponseBody.fromString(
      '{"success":true}',
      200,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('logout request uses current token and later requests do not', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final SharedPrefsHelper prefsHelper = SharedPrefsHelper(
      sharedPreferences: preferences,
    );
    final _MemoryTokenStorage tokenStorage = _MemoryTokenStorage();
    int cookieClearCalls = 0;
    final AuthSessionManager sessionManager = AuthSessionManager(
      tokenStorage: tokenStorage,
      prefsHelper: prefsHelper,
      clearWebViewCookies: () async {
        cookieClearCalls++;
      },
    );
    await sessionManager.persistAuthenticatedSession(
      accessToken: 'current-access-token',
      refreshToken: 'current-refresh-token',
    );

    final _RecordingAdapter adapter = _RecordingAdapter(
      handleRequest: (RequestOptions options) async {
        if (options.path.endsWith('auth/logout')) {
          return ResponseBody.fromString('', 204);
        }
        return ResponseBody.fromString(
          '{"success":true}',
          200,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>['application/json'],
          },
        );
      },
    );
    final Dio dio = Dio(BaseOptions(baseUrl: 'https://hub.example/api/v1/'))
      ..httpClientAdapter = adapter;
    final ApiService apiService = await ApiService.create(
      prefsHelper,
      tokenStorageService: tokenStorage,
      sessionManager: sessionManager,
      customDio: dio,
      enableLogger: false,
    );
    final AuthRemoteDataSource remoteDataSource = AuthRemoteDataSourceImpl(
      apiService,
      sessionManager,
    );

    await remoteDataSource.logout();
    expect(
      adapter.requests.single.headers['Authorization'],
      'Bearer current-access-token',
    );
    expect(adapter.requests.single.data, <String, dynamic>{
      'refresh_token': 'current-refresh-token',
    });

    final int previousEpoch = sessionManager.sessionEpoch;
    await sessionManager.clearSession();
    expect(cookieClearCalls, 1);
    final bool refreshed = await sessionManager.updateRefreshedTokens(
      expectedEpoch: previousEpoch,
      accessToken: 'stale-access-token',
      refreshToken: 'stale-refresh-token',
    );
    expect(refreshed, isFalse);

    await apiService.get(urlEndPoint: 'protected/resource');

    expect(adapter.requests, hasLength(2));
    expect(adapter.requests.last.headers['Authorization'], isNull);
    expect(tokenStorage.accessToken, isNull);
    expect(tokenStorage.refreshToken, isNull);
  });

  test(
    'refresh started before logout cannot persist its late response',
    () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      final SharedPrefsHelper prefsHelper = SharedPrefsHelper(
        sharedPreferences: preferences,
      );
      final _MemoryTokenStorage tokenStorage = _MemoryTokenStorage();
      final AuthSessionManager sessionManager = AuthSessionManager(
        tokenStorage: tokenStorage,
        prefsHelper: prefsHelper,
      );
      await sessionManager.persistAuthenticatedSession(
        accessToken: 'old-access-token',
        refreshToken: 'old-refresh-token',
      );

      final Completer<void> refreshStarted = Completer<void>();
      final Completer<ResponseBody> refreshResponse = Completer<ResponseBody>();
      final _RecordingAdapter requestAdapter = _RecordingAdapter(
        handleRequest: (RequestOptions options) async =>
            ResponseBody.fromString(
              '{"message":"expired"}',
              401,
              headers: <String, List<String>>{
                Headers.contentTypeHeader: <String>['application/json'],
              },
            ),
      );
      final _RecordingAdapter refreshAdapter = _RecordingAdapter(
        handleRequest: (RequestOptions options) {
          refreshStarted.complete();
          return refreshResponse.future;
        },
      );
      final Dio dio = Dio(BaseOptions(baseUrl: 'https://hub.example/api/v1/'))
        ..httpClientAdapter = requestAdapter;
      final Dio refreshDio = Dio(
        BaseOptions(baseUrl: 'https://hub.example/api/v1/'),
      )..httpClientAdapter = refreshAdapter;
      final ApiService apiService = await ApiService.create(
        prefsHelper,
        tokenStorageService: tokenStorage,
        sessionManager: sessionManager,
        customDio: dio,
        customRefreshDio: refreshDio,
        enableLogger: false,
      );

      final Future<dynamic> failedRequest = apiService.get(
        urlEndPoint: 'protected/resource',
      );
      await refreshStarted.future;
      final int logoutEpoch = sessionManager.sessionEpoch;
      await sessionManager.clearSession();
      refreshResponse.complete(
        ResponseBody.fromString(
          '{"success":true,"data":{"access_token":"late-access",'
          '"refresh_token":"late-refresh"}}',
          200,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>['application/json'],
          },
        ),
      );

      await failedRequest;

      expect(sessionManager.sessionEpoch, logoutEpoch + 1);
      expect(sessionManager.isAuthenticated, isFalse);
      expect(tokenStorage.accessToken, isNull);
      expect(tokenStorage.refreshToken, isNull);
    },
  );
}
