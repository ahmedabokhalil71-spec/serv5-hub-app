import 'package:serv5_hub/core/failure/failures.dart';
import 'package:serv5_hub/core/services/persistent_device_id_service.dart';

import '../../domain/entities/auth_result.dart';
import '../../domain/entities/current_user.dart';
import '../../domain/repo/auth_repo.dart';
import '../datasource/auth_remote_data_source.dart';

class AuthRepoImpl implements AuthRepo {
  const AuthRepoImpl(this._remoteDataSource, {this._deviceIdService});

  final AuthRemoteDataSource _remoteDataSource;
  final PersistentDeviceIdService? _deviceIdService;

  @override
  Future<AuthResult> signIn({
    required String identifier,
    required String password,
    required bool rememberMe,
  }) async {
    try {
      final PersistentDeviceIdService? deviceIdService = _deviceIdService;
      if (deviceIdService == null) {
        throw const ServerFailure('Login device ID service is unavailable.');
      }
      return await _remoteDataSource.signIn(
        identifier: identifier,
        password: password,
        rememberMe: rememberMe,
        deviceId: await deviceIdService.getDeviceId(),
      );
    } on Failure {
      rethrow;
    } catch (error) {
      throw ServerFailure(error.toString());
    }
  }

  @override
  Future<CurrentUser> getCurrentUser() async {
    try {
      return await _remoteDataSource.getCurrentUser();
    } on Failure {
      rethrow;
    } catch (error) {
      throw ServerFailure(error.toString());
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _remoteDataSource.logout();
    } on Failure {
      rethrow;
    } catch (error) {
      throw ServerFailure(error.toString());
    }
  }
}
