import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serv5_hub/core/failure/failures.dart';
import 'package:serv5_hub/core/network/auth_session_manager.dart';
import 'package:serv5_hub/core/network/tocken_storage_service.dart';
import 'package:serv5_hub/core/utils/shared_prefrences_helper.dart';
import 'package:serv5_hub/features/auth/data/models/current_user_model.dart';
import 'package:serv5_hub/features/auth/domain/entities/auth_result.dart';
import 'package:serv5_hub/features/auth/domain/entities/current_user.dart';
import 'package:serv5_hub/features/auth/domain/repo/auth_repo.dart';
import 'package:serv5_hub/features/auth/domain/usecases/get_current_user_usecase.dart';
import 'package:serv5_hub/features/auth/domain/usecases/logout_usecase.dart';
import 'package:serv5_hub/features/auth/domain/usecases/sign_in_usecase.dart';
import 'package:serv5_hub/features/auth/presentation/manager/auth_cubit.dart';
import 'package:serv5_hub/features/auth/presentation/manager/auth_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeTokenStorage extends TokenStorageService {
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
  Future<void> clearTokens() async {
    accessToken = null;
    refreshToken = null;
  }
}

class _FakeAuthRepo implements AuthRepo {
  _FakeAuthRepo({this.currentUser, this.error});

  CurrentUser? currentUser;
  Object? error;
  Object? logoutError;
  Completer<void>? logoutCompleter;
  int getCurrentUserCalls = 0;
  int logoutCalls = 0;

  @override
  Future<AuthResult> signIn({
    required String identifier,
    required String password,
    required bool rememberMe,
  }) async => const AuthResult();

  @override
  Future<CurrentUser> getCurrentUser() async {
    getCurrentUserCalls++;
    final Object? failure = error;
    if (failure != null) throw failure;
    final CurrentUser? user = currentUser;
    if (user != null) return user;
    throw const ServerFailure('No user');
  }

  @override
  Future<void> logout() async {
    logoutCalls++;
    await logoutCompleter?.future;
    final Object? failure = logoutError;
    if (failure != null) throw failure;
  }
}

class _FailingSharedPrefsHelper extends SharedPrefsHelper {
  _FailingSharedPrefsHelper({required super.sharedPreferences});

  int removeCalls = 0;
  bool failWrites = false;
  bool failRemoves = false;

  @override
  Future<void> setBool(String key, bool value) async {
    if (failWrites) throw StateError('SharedPreferences write failed');
    await super.setBool(key, value);
  }

  @override
  Future<void> remove(String key) async {
    removeCalls++;
    if (failRemoves && removeCalls == 1) {
      throw StateError('SharedPreferences remove failed');
    }
    await super.remove(key);
  }
}

CurrentUserModel _user({
  String id = '1',
  String email = 'ali@serv5.com',
  String name = 'Ali Mohamed',
  String? phone = '+966 50 000 0000',
}) => CurrentUserModel(
  id: id,
  employeeId: 'EMP-1',
  email: email,
  name: name,
  role: 'employee',
  isActive: true,
  profile: CurrentUserProfile(phone: phone, isDeviceBound: false),
);

Map<String, dynamic> _flatUserJson({
  String id = '1',
  String email = 'ali@serv5.com',
  String name = 'Cached User',
  String? phone = '+966 50 111 1111',
}) => <String, dynamic>{
  'id': id,
  'name': name,
  'email': email,
  'role': 'employee',
  'phone': phone,
  'is_active': true,
  'is_device_bound': false,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPrefsHelper prefsHelper;
  late AuthSessionManager sessionManager;
  late _FakeTokenStorage tokenStorage;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    prefsHelper = SharedPrefsHelper(sharedPreferences: preferences);
    tokenStorage = _FakeTokenStorage();
    sessionManager = AuthSessionManager(
      tokenStorage: tokenStorage,
      prefsHelper: prefsHelper,
    );
  });

  AuthCubit buildCubit(_FakeAuthRepo repo) => AuthCubit(
    signInUseCase: SignInUseCase(repo),
    getCurrentUserUseCase: GetCurrentUserUseCase(repo),
    logoutUseCase: LogoutUseCase(repo),
    sessionManager: sessionManager,
  );

  test('displays cached profile immediately without an API call', () async {
    await sessionManager.updateCachedUser(
      userJson: _flatUserJson(name: 'Cached User'),
      userRole: 'employee',
    );
    final _FakeAuthRepo repo = _FakeAuthRepo();
    final AuthCubit cubit = buildCubit(repo);
    addTearDown(cubit.close);

    final CurrentUser? user = await cubit.loadCurrentUser();

    expect(repo.getCurrentUserCalls, 0);
    expect(user?.name, 'Cached User');
    expect(cubit.state, isA<AuthUserLoaded>());
  });

  test('loads profile from API without using a cached user', () async {
    await sessionManager.updateCachedUser(
      userJson: _flatUserJson(name: 'Cached User'),
      userRole: 'employee',
    );
    final _FakeAuthRepo repo = _FakeAuthRepo(
      currentUser: _user(name: 'API User'),
    );
    final AuthCubit cubit = buildCubit(repo);
    addTearDown(cubit.close);

    final CurrentUser? user = await cubit.loadCurrentUser(useCachedUser: false);

    expect(repo.getCurrentUserCalls, 1);
    expect(user?.name, 'API User');
    expect(cubit.state, isA<AuthUserLoaded>());
  });

  test('does not expose cached profile when API-only loading fails', () async {
    await sessionManager.updateCachedUser(
      userJson: _flatUserJson(name: 'Cached User'),
      userRole: 'employee',
    );
    final _FakeAuthRepo repo = _FakeAuthRepo(
      error: const ServerFailure('Server unavailable'),
    );
    final AuthCubit cubit = buildCubit(repo);
    addTearDown(cubit.close);

    final CurrentUser? user = await cubit.loadCurrentUser(useCachedUser: false);

    expect(repo.getCurrentUserCalls, 1);
    expect(user, isNull);
    expect(cubit.state, isA<AuthUserFailure>());
    expect((cubit.state as AuthUserFailure).user, isNull);
  });

  test(
    'fetches from the API when no cache exists and stores fresh data',
    () async {
      final CurrentUserModel fresh = _user(name: 'Fresh User');
      final _FakeAuthRepo repo = _FakeAuthRepo(currentUser: fresh);
      final AuthCubit cubit = buildCubit(repo);
      addTearDown(cubit.close);

      await cubit.loadCurrentUser();

      expect(repo.getCurrentUserCalls, 1);
      expect(cubit.state, isA<AuthUserLoaded>());
      expect(sessionManager.cachedUserJson?['user']?['name'], 'Fresh User');
    },
  );

  test('explicit refresh fetches fresh data and updates the cache', () async {
    await sessionManager.updateCachedUser(
      userJson: _flatUserJson(name: 'Old User', phone: '+100'),
      userRole: 'employee',
    );
    final CurrentUserModel fresh = _user(name: 'New User', phone: '+200');
    final _FakeAuthRepo repo = _FakeAuthRepo(currentUser: fresh);
    final AuthCubit cubit = buildCubit(repo);
    addTearDown(cubit.close);

    await cubit.refreshCurrentUser();

    expect(repo.getCurrentUserCalls, 1);
    expect(cubit.state, isA<AuthUserLoaded>());
    expect(sessionManager.cachedUserJson?['user']?['name'], 'New User');
    expect(sessionManager.cachedUserJson?['profile']?['phone'], '+200');
  });

  test('API failure preserves cached profile data', () async {
    await sessionManager.updateCachedUser(
      userJson: _flatUserJson(name: 'Cached User'),
      userRole: 'employee',
    );
    final Map<String, dynamic>? cacheBefore =
        sessionManager.cachedUserJson == null
        ? null
        : Map<String, dynamic>.from(sessionManager.cachedUserJson!);
    final _FakeAuthRepo repo = _FakeAuthRepo(
      error: const ServerFailure('Server unavailable'),
    );
    final AuthCubit cubit = buildCubit(repo);
    addTearDown(cubit.close);

    final CurrentUser? user = await cubit.loadCurrentUser(forceRefresh: true);

    expect(repo.getCurrentUserCalls, 1);
    expect(user?.name, 'Cached User');
    expect(cubit.state, isA<AuthUserFailure>());
    expect((cubit.state as AuthUserFailure).user?.name, 'Cached User');
    expect(sessionManager.cachedUserJson, cacheBefore);
  });

  test(
    'successful profile update refreshes cached data and UI state',
    () async {
      await sessionManager.updateCachedUser(
        userJson: _flatUserJson(name: 'Ali Mohamed'),
        userRole: 'employee',
      );
      final _FakeAuthRepo repo = _FakeAuthRepo();
      final AuthCubit cubit = buildCubit(repo);
      addTearDown(cubit.close);
      await cubit.loadCurrentUser();

      await cubit.updateCachedPhone('+966 55 222 2222');

      expect(repo.getCurrentUserCalls, 0);
      expect(cubit.state, isA<AuthUserLoaded>());
      expect(
        (cubit.state as AuthUserLoaded).user.profile.phone,
        '+966 55 222 2222',
      );
      expect(
        sessionManager.cachedUserJson?['profile']?['phone'],
        '+966 55 222 2222',
      );
    },
  );

  test('logout clears the cached profile', () async {
    await sessionManager.persistAuthenticatedSession(
      accessToken: 'access-token',
      refreshToken: 'refresh-token',
      userJson: _flatUserJson(),
    );
    final _FakeAuthRepo repo = _FakeAuthRepo();
    final AuthCubit cubit = buildCubit(repo);
    addTearDown(cubit.close);

    final bool loggedOut = await cubit.logout();

    expect(loggedOut, isTrue);
    expect(repo.logoutCalls, 1);
    expect(tokenStorage.accessToken, isNull);
    expect(tokenStorage.refreshToken, isNull);
    expect(sessionManager.cachedUserJson, isNull);
    expect(sessionManager.isAuthenticated, isFalse);
    expect(cubit.state, isA<AuthLoggedOut>());
  });

  test(
    'logout clears local session when remote logout returns a failure',
    () async {
      await sessionManager.persistAuthenticatedSession(
        accessToken: 'access-token',
        refreshToken: 'refresh-token',
        userJson: _flatUserJson(),
      );
      final _FakeAuthRepo repo = _FakeAuthRepo()
        ..logoutError = const ServerFailure('Server unavailable');
      final AuthCubit cubit = buildCubit(repo);
      addTearDown(cubit.close);

      final bool loggedOut = await cubit.logout();

      expect(loggedOut, isTrue);
      expect(repo.logoutCalls, 1);
      expect(sessionManager.isAuthenticated, isFalse);
      expect(sessionManager.cachedUserJson, isNull);
      expect(cubit.state, isA<AuthLoggedOut>());
    },
  );

  test('logout clears local session when remote logout throws', () async {
    await sessionManager.persistAuthenticatedSession(
      accessToken: 'access-token',
      refreshToken: 'refresh-token',
      userJson: _flatUserJson(),
    );
    final _FakeAuthRepo repo = _FakeAuthRepo()
      ..logoutError = StateError('Network unavailable');
    final AuthCubit cubit = buildCubit(repo);
    addTearDown(cubit.close);

    final bool loggedOut = await cubit.logout();

    expect(loggedOut, isTrue);
    expect(sessionManager.isAuthenticated, isFalse);
    expect(sessionManager.cachedUserJson, isNull);
    expect(cubit.state, isA<AuthLoggedOut>());
  });

  test('duplicate logout calls only make one remote request', () async {
    final Completer<void> remoteLogout = Completer<void>();
    final _FakeAuthRepo repo = _FakeAuthRepo()..logoutCompleter = remoteLogout;
    final AuthCubit cubit = buildCubit(repo);
    addTearDown(cubit.close);

    final Future<bool> firstLogout = cubit.logout();
    await Future<void>.delayed(Duration.zero);
    final bool secondLogout = await cubit.logout();
    remoteLogout.complete();
    final bool firstResult = await firstLogout;

    expect(firstResult, isTrue);
    expect(secondLogout, isFalse);
    expect(repo.logoutCalls, 1);
    expect(cubit.state, isA<AuthLoggedOut>());
  });

  test(
    'logout notifies listeners and continues cleanup after preference errors',
    () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      final _FailingSharedPrefsHelper failingPrefs = _FailingSharedPrefsHelper(
        sharedPreferences: preferences,
      );
      tokenStorage = _FakeTokenStorage();
      sessionManager = AuthSessionManager(
        tokenStorage: tokenStorage,
        prefsHelper: failingPrefs,
      );
      await sessionManager.persistAuthenticatedSession(
        accessToken: 'access-token',
        refreshToken: 'refresh-token',
        userJson: _flatUserJson(),
      );
      failingPrefs.failWrites = true;
      failingPrefs.failRemoves = true;
      failingPrefs.removeCalls = 0;
      final _FakeAuthRepo repo = _FakeAuthRepo();
      final AuthCubit cubit = buildCubit(repo);
      addTearDown(cubit.close);
      int notifications = 0;
      sessionManager.addListener(() => notifications++);
      final List<FlutterErrorDetails> reportedErrors = <FlutterErrorDetails>[];
      final FlutterExceptionHandler? previousErrorHandler =
          FlutterError.onError;
      FlutterError.onError = reportedErrors.add;
      addTearDown(() => FlutterError.onError = previousErrorHandler);

      await cubit.logout();

      expect(sessionManager.isAuthenticated, isFalse);
      expect(sessionManager.cachedUserJson, isNull);
      expect(notifications, 1);
      expect(failingPrefs.removeCalls, 3);
      expect(reportedErrors, hasLength(1));
      expect(cubit.state, isA<AuthLoggedOut>());
    },
  );

  test(
    'new authenticated session overwrites the previous user cache',
    () async {
      await sessionManager.updateCachedUser(
        userJson: _flatUserJson(id: '1', email: 'old@serv5.com'),
        userRole: 'employee',
      );

      await sessionManager.persistAuthenticatedSession(
        accessToken: 'new-token',
        userJson: _flatUserJson(
          id: '2',
          email: 'new@serv5.com',
          name: 'New User',
        ),
      );

      expect(sessionManager.cachedUserJson?['email'], 'new@serv5.com');
      expect(prefsHelper.getUserJson(), contains('new@serv5.com'));
    },
  );
}
