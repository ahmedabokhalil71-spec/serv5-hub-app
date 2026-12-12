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
  Completer<void>? clearTokensStarted;
  Completer<void>? clearTokensCompleter;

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
    if (clearTokensStarted != null && !clearTokensStarted!.isCompleted) {
      clearTokensStarted!.complete();
    }
    await clearTokensCompleter?.future;
    accessToken = null;
    refreshToken = null;
  }
}

class _FakeAuthRepo implements AuthRepo {
  _FakeAuthRepo({
    this.currentUser,
    this.error,
    this.signInResult = const AuthResult(),
    this.signInError,
  });

  CurrentUser? currentUser;
  Object? error;
  AuthResult signInResult;
  Object? signInError;
  Object? logoutError;
  Completer<void>? signInStarted;
  Completer<void>? signInCompleter;
  Completer<void>? getCurrentUserStarted;
  Completer<void>? getCurrentUserCompleter;
  Completer<void>? logoutStarted;
  Completer<void>? logoutCompleter;
  int signInCalls = 0;
  int getCurrentUserCalls = 0;
  int logoutCalls = 0;

  @override
  Future<AuthResult> signIn({
    required String identifier,
    required String password,
    required bool rememberMe,
  }) async {
    signInCalls++;
    if (signInStarted != null && !signInStarted!.isCompleted) {
      signInStarted!.complete();
    }
    await signInCompleter?.future;
    final Object? failure = signInError;
    if (failure != null) throw failure;
    return signInResult;
  }

  @override
  Future<CurrentUser> getCurrentUser() async {
    getCurrentUserCalls++;
    if (getCurrentUserStarted != null && !getCurrentUserStarted!.isCompleted) {
      getCurrentUserStarted!.complete();
    }
    await getCurrentUserCompleter?.future;
    final Object? failure = error;
    if (failure != null) throw failure;
    final CurrentUser? user = currentUser;
    if (user != null) return user;
    throw const ServerFailure('No user');
  }

  @override
  Future<void> logout() async {
    logoutCalls++;
    if (logoutStarted != null && !logoutStarted!.isCompleted) {
      logoutStarted!.complete();
    }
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
  Completer<void>? saveUserJsonStarted;
  Completer<void>? saveUserJsonCompleter;

  @override
  Future<void> saveUserJson(String userJson) async {
    if (saveUserJsonStarted != null && !saveUserJsonStarted!.isCompleted) {
      saveUserJsonStarted!.complete();
    }
    await saveUserJsonCompleter?.future;
    await super.saveUserJson(userJson);
  }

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

  group('signIn state transitions', () {
    test(
      'emits AuthSubmitting then AuthInitial on successful signIn',
      () async {
        final _FakeAuthRepo repo = _FakeAuthRepo(
          signInResult: const AuthResult(
            isAuthenticated: true,
            accessToken: 'access-token',
          ),
        );
        final AuthCubit cubit = buildCubit(repo);
        addTearDown(cubit.close);
        final List<AuthState> states = <AuthState>[];
        final StreamSubscription<AuthState> sub = cubit.stream.listen(
          states.add,
        );
        addTearDown(sub.cancel);

        final bool signedIn = await cubit.signIn(
          identifier: 'ali@serv5.com',
          password: 'secret',
          rememberMe: true,
        );
        await sub.cancel();

        expect(signedIn, isTrue);
        expect(repo.signInCalls, 1);
        expect(states, hasLength(2));
        expect(states[0], isA<AuthSubmitting>());
        expect(states[1], isA<AuthInitial>());
      },
    );

    test('emits AuthSubmitting then AuthSignInFailure on unauthenticated result and Failure', () async {
      final _FakeAuthRepo unauthRepo = _FakeAuthRepo(
        signInResult: const AuthResult(isAuthenticated: false),
      );
      final AuthCubit unauthCubit = buildCubit(unauthRepo);
      addTearDown(unauthCubit.close);
      final List<AuthState> unauthStates = <AuthState>[];
      final StreamSubscription<AuthState> unauthSub = unauthCubit.stream.listen(
        unauthStates.add,
      );
      addTearDown(unauthSub.cancel);

      final bool unauthResult = await unauthCubit.signIn(
        identifier: 'ali@serv5.com',
        password: 'wrong',
        rememberMe: false,
      );
      await unauthSub.cancel();

      expect(unauthResult, isFalse);
      expect(unauthStates, hasLength(2));
      expect(unauthStates[0], isA<AuthSubmitting>());
      expect(
        unauthStates[1],
        isA<AuthSignInFailure>().having(
          (AuthSignInFailure s) => s.message,
          'message',
          'login.invalidCredentials',
        ),
      );

      final _FakeAuthRepo failingRepo = _FakeAuthRepo(
        signInError: const ServerFailure('Invalid credentials'),
      );
      final AuthCubit failingCubit = buildCubit(failingRepo);
      addTearDown(failingCubit.close);
      final List<AuthState> failingStates = <AuthState>[];
      final StreamSubscription<AuthState> failingSub = failingCubit.stream
          .listen(failingStates.add);
      addTearDown(failingSub.cancel);

      final bool failedResult = await failingCubit.signIn(
        identifier: 'ali@serv5.com',
        password: 'wrong',
        rememberMe: false,
      );
      await failingSub.cancel();

      expect(failedResult, isFalse);
      expect(failingStates, hasLength(2));
      expect(failingStates[0], isA<AuthSubmitting>());
      expect(
        failingStates[1],
        isA<AuthSignInFailure>().having(
          (AuthSignInFailure s) => s.message,
          'message',
          'Invalid credentials',
        ),
      );
    });
  });

  group('emit-after-close safety (P1-B1)', () {
    test('closing AuthCubit while loadCurrentUser is waiting does not emit after close', () async {
      final Completer<void> started = Completer<void>();
      final Completer<void> gate = Completer<void>();
      final _FakeAuthRepo repo = _FakeAuthRepo(currentUser: _user())
        ..getCurrentUserStarted = started
        ..getCurrentUserCompleter = gate;
      final AuthCubit cubit = buildCubit(repo);
      final List<AuthState> states = <AuthState>[];
      final StreamSubscription<AuthState> sub = cubit.stream.listen(states.add);
      addTearDown(sub.cancel);

      final Future<CurrentUser?> loadFuture = cubit.loadCurrentUser(
        useCachedUser: false,
      );
      await started.future;
      await cubit.close();
      gate.complete();

      final CurrentUser? user = await loadFuture;

      expect(user?.name, 'Ali Mohamed');
      expect(cubit.isClosed, isTrue);
      expect(states, hasLength(1));
      expect(states.single, isA<AuthUserLoading>());
      expect(cubit.state, isA<AuthUserLoading>());

      // Failure path while loadCurrentUser is waiting:
      final Completer<void> failStarted = Completer<void>();
      final Completer<void> failGate = Completer<void>();
      final _FakeAuthRepo failingRepo =
          _FakeAuthRepo(error: const ServerFailure('Timeout'))
            ..getCurrentUserStarted = failStarted
            ..getCurrentUserCompleter = failGate;
      final AuthCubit failingCubit = buildCubit(failingRepo);

      final Future<CurrentUser?> failLoadFuture = failingCubit.loadCurrentUser(
        useCachedUser: false,
      );
      await failStarted.future;
      await failingCubit.close();
      failGate.complete();

      final CurrentUser? failedUser = await failLoadFuture;

      expect(failedUser, isNull);
      expect(failingCubit.isClosed, isTrue);
      expect(failingCubit.state, isA<AuthUserLoading>());
    });

    test(
      'closing AuthCubit while signIn is waiting does not emit after close',
      () async {
        final Completer<void> started = Completer<void>();
        final Completer<void> gate = Completer<void>();
        final _FakeAuthRepo repo =
            _FakeAuthRepo(
                signInResult: const AuthResult(
                  isAuthenticated: true,
                  accessToken: 'token',
                ),
              )
              ..signInStarted = started
              ..signInCompleter = gate;
        final AuthCubit cubit = buildCubit(repo);
        final List<AuthState> states = <AuthState>[];
        final StreamSubscription<AuthState> sub = cubit.stream.listen(
          states.add,
        );
        addTearDown(sub.cancel);

        final Future<bool> signInFuture = cubit.signIn(
          identifier: 'ali@serv5.com',
          password: 'secret',
          rememberMe: true,
        );
        await started.future;
        await cubit.close();
        gate.complete();

        final bool result = await signInFuture;

        expect(result, isTrue);
        expect(cubit.isClosed, isTrue);
        expect(states, hasLength(1));
        expect(states.single, isA<AuthSubmitting>());
        expect(cubit.state, isA<AuthSubmitting>());

        // Failure path while signIn is waiting:
        final Completer<void> failStarted = Completer<void>();
        final Completer<void> failGate = Completer<void>();
        final _FakeAuthRepo failingRepo =
            _FakeAuthRepo(signInError: const ServerFailure('Unauthorized'))
              ..signInStarted = failStarted
              ..signInCompleter = failGate;
        final AuthCubit failingCubit = buildCubit(failingRepo);

        final Future<bool> failFuture = failingCubit.signIn(
          identifier: 'ali@serv5.com',
          password: 'wrong',
          rememberMe: false,
        );
        await failStarted.future;
        await failingCubit.close();
        failGate.complete();

        expect(await failFuture, isFalse);
        expect(failingCubit.isClosed, isTrue);
        expect(failingCubit.state, isA<AuthSubmitting>());
      },
    );

    test('closing AuthCubit while updateCachedUser is waiting does not emit after close', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      final Completer<void> saveStarted = Completer<void>();
      final Completer<void> saveGate = Completer<void>();
      final _FailingSharedPrefsHelper controlledPrefs =
          _FailingSharedPrefsHelper(sharedPreferences: preferences)
            ..saveUserJsonStarted = saveStarted
            ..saveUserJsonCompleter = saveGate;
      sessionManager = AuthSessionManager(
        tokenStorage: tokenStorage,
        prefsHelper: controlledPrefs,
      );
      final AuthCubit cubit = buildCubit(_FakeAuthRepo());
      final List<AuthState> states = <AuthState>[];
      final StreamSubscription<AuthState> sub = cubit.stream.listen(states.add);
      addTearDown(sub.cancel);

      final Future<void> updateFuture = cubit.updateCachedUser(
        _user(name: 'Updated Name'),
      );
      await saveStarted.future;
      await cubit.close();
      saveGate.complete();

      await updateFuture;

      expect(cubit.isClosed, isTrue);
      expect(states, isEmpty);
      expect(cubit.state, isA<AuthInitial>());
      expect(sessionManager.cachedUserJson?['user']?['name'], 'Updated Name');
    });

    test('closing AuthCubit while logout is waiting completes cleanup without emitting after close', () async {
      await sessionManager.persistAuthenticatedSession(
        accessToken: 'access-token',
        refreshToken: 'refresh-token',
        userJson: _flatUserJson(),
      );
      final Completer<void> remoteStarted = Completer<void>();
      final Completer<void> remoteGate = Completer<void>();
      final _FakeAuthRepo repo = _FakeAuthRepo()
        ..logoutStarted = remoteStarted
        ..logoutCompleter = remoteGate;
      final AuthCubit cubit = buildCubit(repo);
      final List<AuthState> states = <AuthState>[];
      final StreamSubscription<AuthState> sub = cubit.stream.listen(states.add);
      addTearDown(sub.cancel);

      final Future<bool> logoutFuture = cubit.logout();
      await remoteStarted.future;
      await cubit.close();
      remoteGate.complete();

      final bool loggedOut = await logoutFuture;

      expect(loggedOut, isTrue);
      expect(cubit.isClosed, isTrue);
      expect(sessionManager.isAuthenticated, isFalse);
      expect(tokenStorage.accessToken, isNull);
      expect(states, hasLength(1));
      expect(states.single, isA<AuthLoggingOut>());
      expect(cubit.state, isA<AuthLoggingOut>());

      // Closing during the second step (_clearSession) also does not throw:
      await sessionManager.persistAuthenticatedSession(
        accessToken: 'access-token-2',
        refreshToken: 'refresh-token-2',
        userJson: _flatUserJson(),
      );
      final Completer<void> clearStarted = Completer<void>();
      final Completer<void> clearGate = Completer<void>();
      tokenStorage
        ..clearTokensStarted = clearStarted
        ..clearTokensCompleter = clearGate;
      final AuthCubit secondCubit = buildCubit(_FakeAuthRepo());

      final Future<bool> secondLogoutFuture = secondCubit.logout();
      await clearStarted.future;
      await secondCubit.close();
      clearGate.complete();

      expect(await secondLogoutFuture, isTrue);
      expect(secondCubit.isClosed, isTrue);
      expect(sessionManager.isAuthenticated, isFalse);
      expect(tokenStorage.accessToken, isNull);
      expect(secondCubit.state, isA<AuthLoggingOut>());
    });
  });

  group('signIn state transitions', () {
    test(
      'emits AuthSubmitting then AuthInitial on successful signIn',
      () async {
        final _FakeAuthRepo repo = _FakeAuthRepo(
          signInResult: const AuthResult(
            isAuthenticated: true,
            accessToken: 'access-token',
          ),
        );
        final AuthCubit cubit = buildCubit(repo);
        addTearDown(cubit.close);
        final List<AuthState> states = <AuthState>[];
        final StreamSubscription<AuthState> sub = cubit.stream.listen(
          states.add,
        );
        addTearDown(sub.cancel);

        final bool signedIn = await cubit.signIn(
          identifier: 'ali@serv5.com',
          password: 'secret',
          rememberMe: true,
        );
        await sub.cancel();

        expect(signedIn, isTrue);
        expect(repo.signInCalls, 1);
        expect(states, hasLength(2));
        expect(states[0], isA<AuthSubmitting>());
        expect(states[1], isA<AuthInitial>());
      },
    );

    test('emits AuthSubmitting then AuthSignInFailure on unauthenticated result and Failure', () async {
      final _FakeAuthRepo unauthRepo = _FakeAuthRepo(
        signInResult: const AuthResult(isAuthenticated: false),
      );
      final AuthCubit unauthCubit = buildCubit(unauthRepo);
      addTearDown(unauthCubit.close);
      final List<AuthState> unauthStates = <AuthState>[];
      final StreamSubscription<AuthState> unauthSub = unauthCubit.stream.listen(
        unauthStates.add,
      );
      addTearDown(unauthSub.cancel);

      final bool unauthResult = await unauthCubit.signIn(
        identifier: 'ali@serv5.com',
        password: 'wrong',
        rememberMe: false,
      );
      await unauthSub.cancel();

      expect(unauthResult, isFalse);
      expect(unauthStates, hasLength(2));
      expect(unauthStates[0], isA<AuthSubmitting>());
      expect(
        unauthStates[1],
        isA<AuthSignInFailure>().having(
          (AuthSignInFailure s) => s.message,
          'message',
          'login.invalidCredentials',
        ),
      );

      final _FakeAuthRepo failingRepo = _FakeAuthRepo(
        signInError: const ServerFailure('Invalid credentials'),
      );
      final AuthCubit failingCubit = buildCubit(failingRepo);
      addTearDown(failingCubit.close);
      final List<AuthState> failingStates = <AuthState>[];
      final StreamSubscription<AuthState> failingSub = failingCubit.stream
          .listen(failingStates.add);
      addTearDown(failingSub.cancel);

      final bool failedResult = await failingCubit.signIn(
        identifier: 'ali@serv5.com',
        password: 'wrong',
        rememberMe: false,
      );
      await failingSub.cancel();

      expect(failedResult, isFalse);
      expect(failingStates, hasLength(2));
      expect(failingStates[0], isA<AuthSubmitting>());
      expect(
        failingStates[1],
        isA<AuthSignInFailure>().having(
          (AuthSignInFailure s) => s.message,
          'message',
          'Invalid credentials',
        ),
      );
    });
  });

  group('emit-after-close safety (P1-B1)', () {
    test('closing AuthCubit while loadCurrentUser is waiting does not emit after close', () async {
      final Completer<void> started = Completer<void>();
      final Completer<void> gate = Completer<void>();
      final _FakeAuthRepo repo = _FakeAuthRepo(currentUser: _user())
        ..getCurrentUserStarted = started
        ..getCurrentUserCompleter = gate;
      final AuthCubit cubit = buildCubit(repo);
      final List<AuthState> states = <AuthState>[];
      final StreamSubscription<AuthState> sub = cubit.stream.listen(states.add);
      addTearDown(sub.cancel);

      final Future<CurrentUser?> loadFuture = cubit.loadCurrentUser(
        useCachedUser: false,
      );
      await started.future;
      await cubit.close();
      gate.complete();

      final CurrentUser? user = await loadFuture;

      expect(user?.name, 'Ali Mohamed');
      expect(cubit.isClosed, isTrue);
      expect(states, hasLength(1));
      expect(states.single, isA<AuthUserLoading>());
      expect(cubit.state, isA<AuthUserLoading>());

      // Failure path while loadCurrentUser is waiting:
      final Completer<void> failStarted = Completer<void>();
      final Completer<void> failGate = Completer<void>();
      final _FakeAuthRepo failingRepo =
          _FakeAuthRepo(error: const ServerFailure('Timeout'))
            ..getCurrentUserStarted = failStarted
            ..getCurrentUserCompleter = failGate;
      final AuthCubit failingCubit = buildCubit(failingRepo);

      final Future<CurrentUser?> failLoadFuture = failingCubit.loadCurrentUser(
        useCachedUser: false,
      );
      await failStarted.future;
      await failingCubit.close();
      failGate.complete();

      final CurrentUser? failedUser = await failLoadFuture;

      expect(failedUser, isNull);
      expect(failingCubit.isClosed, isTrue);
      expect(failingCubit.state, isA<AuthUserLoading>());
    });

    test(
      'closing AuthCubit while signIn is waiting does not emit after close',
      () async {
        final Completer<void> started = Completer<void>();
        final Completer<void> gate = Completer<void>();
        final _FakeAuthRepo repo =
            _FakeAuthRepo(
                signInResult: const AuthResult(
                  isAuthenticated: true,
                  accessToken: 'token',
                ),
              )
              ..signInStarted = started
              ..signInCompleter = gate;
        final AuthCubit cubit = buildCubit(repo);
        final List<AuthState> states = <AuthState>[];
        final StreamSubscription<AuthState> sub = cubit.stream.listen(
          states.add,
        );
        addTearDown(sub.cancel);

        final Future<bool> signInFuture = cubit.signIn(
          identifier: 'ali@serv5.com',
          password: 'secret',
          rememberMe: true,
        );
        await started.future;
        await cubit.close();
        gate.complete();

        final bool result = await signInFuture;

        expect(result, isTrue);
        expect(cubit.isClosed, isTrue);
        expect(states, hasLength(1));
        expect(states.single, isA<AuthSubmitting>());
        expect(cubit.state, isA<AuthSubmitting>());

        // Failure path while signIn is waiting:
        final Completer<void> failStarted = Completer<void>();
        final Completer<void> failGate = Completer<void>();
        final _FakeAuthRepo failingRepo =
            _FakeAuthRepo(signInError: const ServerFailure('Unauthorized'))
              ..signInStarted = failStarted
              ..signInCompleter = failGate;
        final AuthCubit failingCubit = buildCubit(failingRepo);

        final Future<bool> failFuture = failingCubit.signIn(
          identifier: 'ali@serv5.com',
          password: 'wrong',
          rememberMe: false,
        );
        await failStarted.future;
        await failingCubit.close();
        failGate.complete();

        expect(await failFuture, isFalse);
        expect(failingCubit.isClosed, isTrue);
        expect(failingCubit.state, isA<AuthSubmitting>());
      },
    );

    test('closing AuthCubit while updateCachedUser is waiting does not emit after close', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      final Completer<void> saveStarted = Completer<void>();
      final Completer<void> saveGate = Completer<void>();
      final _FailingSharedPrefsHelper controlledPrefs =
          _FailingSharedPrefsHelper(sharedPreferences: preferences)
            ..saveUserJsonStarted = saveStarted
            ..saveUserJsonCompleter = saveGate;
      sessionManager = AuthSessionManager(
        tokenStorage: tokenStorage,
        prefsHelper: controlledPrefs,
      );
      final AuthCubit cubit = buildCubit(_FakeAuthRepo());
      final List<AuthState> states = <AuthState>[];
      final StreamSubscription<AuthState> sub = cubit.stream.listen(states.add);
      addTearDown(sub.cancel);

      final Future<void> updateFuture = cubit.updateCachedUser(
        _user(name: 'Updated Name'),
      );
      await saveStarted.future;
      await cubit.close();
      saveGate.complete();

      await updateFuture;

      expect(cubit.isClosed, isTrue);
      expect(states, isEmpty);
      expect(cubit.state, isA<AuthInitial>());
      expect(sessionManager.cachedUserJson?['user']?['name'], 'Updated Name');
    });

    test('closing AuthCubit while logout is waiting completes cleanup without emitting after close', () async {
      await sessionManager.persistAuthenticatedSession(
        accessToken: 'access-token',
        refreshToken: 'refresh-token',
        userJson: _flatUserJson(),
      );
      final Completer<void> remoteStarted = Completer<void>();
      final Completer<void> remoteGate = Completer<void>();
      final _FakeAuthRepo repo = _FakeAuthRepo()
        ..logoutStarted = remoteStarted
        ..logoutCompleter = remoteGate;
      final AuthCubit cubit = buildCubit(repo);
      final List<AuthState> states = <AuthState>[];
      final StreamSubscription<AuthState> sub = cubit.stream.listen(states.add);
      addTearDown(sub.cancel);

      final Future<bool> logoutFuture = cubit.logout();
      await remoteStarted.future;
      await cubit.close();
      remoteGate.complete();

      final bool loggedOut = await logoutFuture;

      expect(loggedOut, isTrue);
      expect(cubit.isClosed, isTrue);
      expect(sessionManager.isAuthenticated, isFalse);
      expect(tokenStorage.accessToken, isNull);
      expect(states, hasLength(1));
      expect(states.single, isA<AuthLoggingOut>());
      expect(cubit.state, isA<AuthLoggingOut>());

      // Closing during the second step (_clearSession) also does not throw:
      await sessionManager.persistAuthenticatedSession(
        accessToken: 'access-token-2',
        refreshToken: 'refresh-token-2',
        userJson: _flatUserJson(),
      );
      final Completer<void> clearStarted = Completer<void>();
      final Completer<void> clearGate = Completer<void>();
      tokenStorage
        ..clearTokensStarted = clearStarted
        ..clearTokensCompleter = clearGate;
      final AuthCubit secondCubit = buildCubit(_FakeAuthRepo());

      final Future<bool> secondLogoutFuture = secondCubit.logout();
      await clearStarted.future;
      await secondCubit.close();
      clearGate.complete();

      expect(await secondLogoutFuture, isTrue);
      expect(secondCubit.isClosed, isTrue);
      expect(sessionManager.isAuthenticated, isFalse);
      expect(tokenStorage.accessToken, isNull);
      expect(secondCubit.state, isA<AuthLoggingOut>());
    });
  });
}
