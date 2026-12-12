import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serv5_hub/core/failure/failures.dart';
import 'package:serv5_hub/core/network/api_service.dart';
import 'package:serv5_hub/core/network/auth_session_manager.dart';
import 'package:serv5_hub/core/network/tocken_storage_service.dart';
import 'package:serv5_hub/core/services/persistent_device_id_service.dart';
import 'package:serv5_hub/core/utils/constants/storage_keys.dart';
import 'package:serv5_hub/core/utils/shared_prefrences_helper.dart';
import 'package:serv5_hub/features/auth/data/datasource/auth_remote_data_source.dart';
import 'package:serv5_hub/features/auth/data/models/current_user_model.dart';
import 'package:serv5_hub/features/auth/data/repo/auth_repo_impl.dart';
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
  _RecordingAdapter({required this.statusCode, required this.body});

  final int statusCode;
  final String body;
  RequestOptions? request;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    return ResponseBody.fromString(
      body,
      statusCode,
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

  test(
    'persistent device ID is a stable UUID across service instances',
    () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      final SharedPrefsHelper prefs = SharedPrefsHelper(
        sharedPreferences: preferences,
      );

      final String firstId = await PersistentDeviceIdService(prefs)
          .getDeviceId();
      final String secondId = await PersistentDeviceIdService(prefs)
          .getDeviceId();

      expect(firstId, matches(RegExp(r'^[0-9a-f-]{36}$')));
      expect(secondId, firstId);
      expect(prefs.getString(StorageKeys.loginDeviceId), firstId);
    },
  );

  test(
    'login sends exact contract and persists token and parsed user',
    () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      final SharedPrefsHelper prefs = SharedPrefsHelper(
        sharedPreferences: preferences,
      );
      final _MemoryTokenStorage tokenStorage = _MemoryTokenStorage();
      final AuthSessionManager sessionManager = AuthSessionManager(
        tokenStorage: tokenStorage,
        prefsHelper: prefs,
      );
      final _RecordingAdapter adapter = _RecordingAdapter(
        statusCode: 200,
        body:
            '{"success":true,"data":{"access_token":"access-secret",'
            '"expires_at":"2030-01-01T00:00:00Z","expires_in_seconds":3600,'
            '"refresh_token":"refresh-secret",'
            '"refresh_expires_at":"2030-02-01T00:00:00Z",'
            '"refresh_expires_in_seconds":2592000,"token_type":"Bearer",'
            '"user":{"id":"user-1","numeric_id":1,"name":"User One",'
            '"email":"user@example.com","is_active":true,'
            '"managed_teams":[],"permissions":{"attendance.read":true},'
            '"phone":null,"team":null,"team_id":null}}}',
      );
      final ApiService apiService = await ApiService.create(
        prefs,
        tokenStorageService: tokenStorage,
        sessionManager: sessionManager,
        customDio: Dio(BaseOptions(baseUrl: 'https://hub.example/api/v1/'))
          ..httpClientAdapter = adapter,
        enableLogger: false,
      );
      final AuthRepoImpl repo = AuthRepoImpl(
        AuthRemoteDataSourceImpl(apiService, sessionManager),
        deviceIdService: PersistentDeviceIdService(prefs),
      );

      final result = await repo.signIn(
        identifier: 'user@example.com',
        password: 'password',
        rememberMe: false,
      );

      expect(adapter.request?.method, 'POST');
      expect(adapter.request?.path, 'auth/login');
      expect(adapter.request?.data, <String, dynamic>{
        'identifier': 'user@example.com',
        'password': 'password',
        'remember_me': false,
        'device_id': prefs.getString(StorageKeys.loginDeviceId),
      });
      expect(result.accessToken, 'access-secret');
      expect(tokenStorage.accessToken, 'access-secret');
      expect(tokenStorage.refreshToken, 'refresh-secret');
      expect(sessionManager.isAuthenticated, isTrue);

      final Map<String, dynamic> cachedJson = sessionManager.cachedUserJson!;
      final CurrentUserModel user = CurrentUserModel.fromJson(cachedJson);
      expect(user.id, 'user-1');
      expect(user.numericId, 1);
      expect(user.email, 'user@example.com');
      expect(user.permissions['attendance.read'], isTrue);
      expect(user.managedTeams, isEmpty);
      expect(CurrentUserModel.fromJson(cachedJson).email, user.email);
    },
  );

  test('login maps invalid credentials and validation errors', () async {
    for (final (int status, String body, String code)
        in <(int, String, String)>[
          (
            401,
            '{"success":false,"error":{"code":"invalid_password",'
                '"message":"Invalid credentials"}}',
            'invalid_password',
          ),
          (
            422,
            '{"success":false,"error":{"code":"validation_error",'
                '"details":{"identifier":["Identifier is required"]}}}',
            'validation_error',
          ),
        ]) {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      final SharedPrefsHelper prefs = SharedPrefsHelper(
        sharedPreferences: preferences,
      );
      final _MemoryTokenStorage tokenStorage = _MemoryTokenStorage();
      final AuthSessionManager sessionManager = AuthSessionManager(
        tokenStorage: tokenStorage,
        prefsHelper: prefs,
      );
      final _RecordingAdapter adapter = _RecordingAdapter(
        statusCode: status,
        body: body,
      );
      final ApiService apiService = await ApiService.create(
        prefs,
        tokenStorageService: tokenStorage,
        sessionManager: sessionManager,
        customDio: Dio(BaseOptions(baseUrl: 'https://hub.example/api/v1/'))
          ..httpClientAdapter = adapter,
        enableLogger: false,
      );
      final AuthRepoImpl repo = AuthRepoImpl(
        AuthRemoteDataSourceImpl(apiService, sessionManager),
        deviceIdService: PersistentDeviceIdService(prefs),
      );

      try {
        await repo.signIn(identifier: '', password: '', rememberMe: false);
        fail('Expected login to fail');
      } on Failure catch (failure) {
        expect(failure.errorCode, code);
        expect(failure.statusCode, status);
        if (status == 422) expect(failure.fieldErrors, contains('identifier'));
      }
    }
  });

  test('CurrentUserModel parses /auth/me data.role, permissions, user, and profile.team', () {
    final CurrentUserModel model = CurrentUserModel.fromJson(<String, dynamic>{
      'success': true,
      'data': <String, dynamic>{
        'role': 'admin',
        'permissions': <String, dynamic>{'attendance.overview': true},
        'user': <String, dynamic>{
          'id': 7,
          'employee_id': 'EMP-07',
          'name': 'Heba',
          'email': 'heba@serv5.com',
          'is_active': true,
        },
        'profile': <String, dynamic>{
          'phone': '+201000000000',
          'company': <String, dynamic>{'id': 1, 'name': 'Serv5'},
          'branch': <String, dynamic>{'id': 2, 'name': 'Mansoura'},
          'team': <String, dynamic>{'id': 3, 'name': 'Operations'},
        },
      },
    });

    expect(model.role, 'admin');
    expect(model.permissions['attendance.overview'], isTrue);
    expect(model.profile.phone, '+201000000000');
    expect(model.profile.company?.name, 'Serv5');
    expect(model.profile.branch?.name, 'Mansoura');
    expect(model.profile.team?.name, 'Operations');
    expect(model.team?['name'], 'Operations');
  });
}
