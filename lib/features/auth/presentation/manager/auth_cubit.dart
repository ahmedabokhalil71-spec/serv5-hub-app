import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:serv5_hub/core/failure/failures.dart';
import 'package:serv5_hub/core/network/auth_session_manager.dart';
import 'package:serv5_hub/core/utils/safe_cubit.dart';

import '../../data/models/current_user_model.dart';
import '../../domain/entities/current_user.dart';
import '../../domain/usecases/get_current_user_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/sign_in_usecase.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> with SafeEmitCubitMixin<AuthState> {
  AuthCubit({
    required this._signInUseCase,
    required this._getCurrentUserUseCase,
    required this._logoutUseCase,
    required AuthSessionManager sessionManager,
  }) : super(const AuthInitial()) {
    _sessionManager = sessionManager;
  }

  final SignInUseCase _signInUseCase;
  final GetCurrentUserUseCase _getCurrentUserUseCase;
  final LogoutUseCase _logoutUseCase;
  late final AuthSessionManager _sessionManager;
  bool _isLoggingOut = false;

  Future<({bool isAuthenticated, bool sessionExpired})> restoreSession() async {
    try {
      final bool authenticated = await _sessionManager.ensureInitialized();
      final bool expired = !authenticated && _sessionManager.sessionExpired;
      if (expired) {
        _sessionManager.acknowledgeSessionExpired();
      }
      return (isAuthenticated: authenticated, sessionExpired: expired);
    } catch (_) {
      return (isAuthenticated: false, sessionExpired: false);
    }
  }

  Future<bool> signIn({
    required String identifier,
    required String password,
    required bool rememberMe,
  }) async {
    if (isClosed) return false;
    emit(const AuthSubmitting());
    try {
      final result = await _signInUseCase(
        identifier: identifier,
        password: password,
        rememberMe: rememberMe,
      );
      if (!result.isAuthenticated) {
        if (!isClosed) {
          emit(const AuthSignInFailure('login.invalidCredentials'));
        }
        return false;
      }
      if (!isClosed) {
        emit(const AuthInitial());
      }
      return true;
    } on Failure catch (failure) {
      if (!isClosed) {
        emit(AuthSignInFailure(failure.errorMessage));
      }
      return false;
    } catch (error) {
      if (!isClosed) {
        emit(AuthSignInFailure(error.toString()));
      }
      return false;
    }
  }

  Future<CurrentUser?> loadCurrentUser({
    bool forceRefresh = false,
    bool useCachedUser = true,
  }) async {
    if (isClosed) return null;
    final CurrentUser? cached = useCachedUser ? _readCachedUser() : null;
    if (cached != null && !forceRefresh) {
      emit(AuthUserLoaded(cached));
      return cached;
    }
    if (cached != null) {
      emit(AuthUserLoaded(cached));
    } else {
      emit(const AuthUserLoading());
    }

    final int epochAtStart = _sessionManager.sessionEpoch;
    try {
      final CurrentUser user = await _getCurrentUserUseCase();
      if (isClosed ||
          _sessionManager.sessionEpoch != epochAtStart ||
          (_sessionManager.isInitialized && !_sessionManager.isAuthenticated)) {
        return user;
      }
      final bool updated = await _persistAndEmitCurrentUser(
        user,
        expectedEpoch: epochAtStart,
      );
      return updated ? user : null;
    } on Failure catch (failure) {
      if (!isClosed && _sessionManager.sessionEpoch == epochAtStart) {
        emit(AuthUserFailure(failure.errorMessage, user: cached));
      }
      return cached;
    } catch (error) {
      if (!isClosed && _sessionManager.sessionEpoch == epochAtStart) {
        emit(AuthUserFailure(error.toString(), user: cached));
      }
      return cached;
    }
  }

  Future<CurrentUser?> fetchCurrentUser() =>
      loadCurrentUser(forceRefresh: true);

  Future<CurrentUser?> refreshCurrentUser() =>
      loadCurrentUser(forceRefresh: true);

  Future<void> updateCachedUser(CurrentUser user) async {
    await _persistAndEmitCurrentUser(user);
  }

  Future<bool> _persistAndEmitCurrentUser(
    CurrentUser user, {
    int? expectedEpoch,
  }) async {
    if (isClosed) return false;
    final bool updated = await _sessionManager.updateCachedUser(
      userJson: CurrentUserModel.fromEntity(user).toJson(),
      userRole: user.role,
      expectedEpoch: expectedEpoch,
    );
    if (!updated || isClosed) return updated;
    emit(AuthUserLoaded(user));
    return true;
  }

  Future<void> updateCachedPhone(String phone) async {
    if (isClosed) return;
    final CurrentUser? current = userFromAuthState(state);
    if (current == null) return;
    final String trimmedPhone = phone.trim();
    await updateCachedUser(
      CurrentUserModel(
        id: current.id,
        employeeId: current.employeeId,
        email: current.email,
        name: current.name,
        role: current.role,
        isActive: current.isActive,
        profile: CurrentUserProfile(
          phone: trimmedPhone.isEmpty ? null : trimmedPhone,
          company: current.profile.company,
          branch: current.profile.branch,
          team: current.profile.team,
          isDeviceBound: current.profile.isDeviceBound,
        ),
        numericId: current.numericId,
        managedTeams: current.managedTeams,
        permissions: current.permissions,
        teamId: current.teamId,
        team: current.team,
      ),
    );
  }

  CurrentUser? _readCachedUser() {
    final Map<String, dynamic>? cachedJson = _sessionManager.cachedUserJson;
    if (cachedJson == null) return null;
    try {
      final CurrentUser cached = CurrentUserModel.fromJson(cachedJson);
      if (cached.id.trim().isEmpty || cached.email.trim().isEmpty) {
        return null;
      }
      return cached;
    } catch (_) {
      return null;
    }
  }

  Future<bool> logout() async {
    if (_isLoggingOut || isClosed) return false;
    _isLoggingOut = true;
    emit(AuthLoggingOut(user: userFromAuthState(state)));
    try {
      try {
        // Give server-side revocation a short opportunity to complete while
        // the current access token is still available to ApiService.
        await _logoutUseCase().timeout(const Duration(seconds: 10));
      } on TimeoutException {
        debugPrint('Remote logout timed out; continuing with local logout.');
      } catch (_) {
        // Local logout must remain possible while offline or if the server fails.
        debugPrint('Remote logout failed; continuing with local logout.');
      }

      try {
        await _clearSession();
      } catch (error, stackTrace) {
        // AuthSessionManager invalidates memory and notifies listeners even
        // when one of the persistent storage operations fails.
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stackTrace,
            library: 'auth',
            context: ErrorDescription('while clearing the local auth session'),
          ),
        );
      }
      if (!isClosed) {
        emit(const AuthLoggedOut());
      }
      return true;
    } finally {
      _isLoggingOut = false;
    }
  }

  Future<void> _clearSession() async {
    await _sessionManager.clearSession();
  }
}
