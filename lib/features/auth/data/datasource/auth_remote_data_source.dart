import 'package:dio/dio.dart';
import 'package:serv5_hub/core/failure/failures.dart';
import 'package:serv5_hub/core/network/api_end_points.dart';
import 'package:serv5_hub/core/network/api_service.dart';
import 'package:serv5_hub/core/network/auth_session_manager.dart';
import 'package:serv5_hub/core/network/tocken_storage_service.dart';

import '../../domain/entities/auth_result.dart';
import '../../domain/entities/current_user.dart';
import '../models/current_user_model.dart';

abstract class AuthRemoteDataSource {
  Future<AuthResult> signIn({
    required String identifier,
    required String password,
    required bool rememberMe,
    required String deviceId,
  });

  Future<CurrentUser> getCurrentUser();

  Future<void> logout();
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  const AuthRemoteDataSourceImpl(this._apiService, this._sessionManager);

  final ApiService _apiService;
  final AuthSessionManager _sessionManager;

  @override
  Future<AuthResult> signIn({
    required String identifier,
    required String password,
    required bool rememberMe,
    required String deviceId,
  }) async {
    final result = await _apiService.post(
      urlEndPoint: ApisEndpoints.login,
      data: <String, dynamic>{
        'identifier': identifier,
        'password': password,
        'remember_me': rememberMe,
        'device_id': deviceId,
      },
      options: Options(
        headers: <String, String>{
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        extra: <String, dynamic>{ApiService.skipAuthExtraKey: true},
      ),
    );

    return result.fold((Failure failure) => throw failure, (
      dynamic response,
    ) async {
      if (response is! Map<String, dynamic>) {
        throw const ServerFailure('Invalid login response.');
      }

      final AuthResult authResult = AuthResult.fromJson(response);
      if (!authResult.isAuthenticated || authResult.accessToken == null) {
        throw ServerFailure(
          response['message']?.toString() ??
              'Your email or password may be incorrect.',
        );
      }

      final Map<String, dynamic>? cachedUserMap = authResult.user == null
          ? authResult.employee
          : CurrentUserModel.fromJson(<String, dynamic>{
              'data': <String, dynamic>{
                if (authResult.role != null) 'role': authResult.role,
                if (authResult.permissions != null)
                  'permissions': authResult.permissions,
                'user': authResult.user,
                if (authResult.profile != null) 'profile': authResult.profile,
              },
            }).toJson();

      await _sessionManager.persistAuthenticatedSession(
        accessToken: authResult.accessToken!,
        refreshToken: authResult.refreshToken,
        accessExpiresAt: TokenStorageService.resolveUtcExpiryIso(
          expiresAt: authResult.accessExpiresAt,
          expiresInSeconds: authResult.expiresInSeconds,
        ),
        refreshExpiresAt: TokenStorageService.resolveUtcExpiryIso(
          expiresAt: authResult.refreshExpiresAt,
          expiresInSeconds: authResult.refreshExpiresInSeconds,
        ),
        userRole:
            authResult.role ??
            authResult.user?['role']?.toString() ??
            AuthSessionManager.extractRoleFromUserJson(authResult.user) ??
            authResult.employee?['role']?.toString(),
        userJson: cachedUserMap,
      );
      return authResult;
    });
  }

  @override
  Future<CurrentUser> getCurrentUser() async {
    final int epochAtStart = _sessionManager.sessionEpoch;
    final result = await _apiService.get(
      urlEndPoint: ApisEndpoints.me,
      options: Options(headers: <String, String>{'Accept': 'application/json'}),
    );

    return result.fold((Failure failure) => throw failure, (
      dynamic response,
    ) async {
      if (response is! Map<String, dynamic>) {
        throw const ServerFailure('Invalid authenticated user response.');
      }

      final CurrentUserModel currentUser = CurrentUserModel.fromJson(response);
      if (currentUser.id.isEmpty || currentUser.email.isEmpty) {
        throw const ServerFailure('Authenticated user data is incomplete.');
      }
      await _sessionManager.updateCachedUser(
        userJson: currentUser.toJson(),
        userRole: currentUser.role,
        expectedEpoch: epochAtStart,
      );
      return currentUser;
    });
  }

  @override
  Future<void> logout() async {
    final String? refreshToken = await _apiService.tokenService
        .getRefreshToken();
    final String? trimmedRefreshToken = refreshToken?.trim();
    final result = await _apiService.post(
      urlEndPoint: ApisEndpoints.logout,
      data: trimmedRefreshToken != null && trimmedRefreshToken.isNotEmpty
          ? <String, dynamic>{AuthApiKey.refreshToken: trimmedRefreshToken}
          : null,
      options: Options(
        headers: <String, String>{'Accept': 'application/json'},
        extra: <String, dynamic>{ApiService.skipAuthRefreshExtraKey: true},
      ),
    );

    result.fold((Failure failure) => throw failure, (_) {});
  }
}
