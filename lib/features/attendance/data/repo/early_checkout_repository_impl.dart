import 'package:dartz/dartz.dart';

import '../../../../core/failure/failures.dart';
import '../../domain/entities/early_checkout_request_entity.dart';
import '../../domain/repo/early_checkout_repository.dart';
import '../datasource/early_checkout_remote_data_source.dart';

class EarlyCheckoutRepositoryImpl implements EarlyCheckoutRepository {
  const EarlyCheckoutRepositoryImpl(this._remoteDataSource);

  final EarlyCheckoutRemoteDataSource _remoteDataSource;

  @override
  Future<Either<Failure, EarlyCheckoutActionResultEntity>>
  requestEarlyCheckout({String? reason}) async {
    try {
      return Right<Failure, EarlyCheckoutActionResultEntity>(
        await _remoteDataSource.requestEarlyCheckout(reason: reason),
      );
    } on Failure catch (failure) {
      return Left<Failure, EarlyCheckoutActionResultEntity>(failure);
    } catch (error) {
      return Left<Failure, EarlyCheckoutActionResultEntity>(
        ServerFailure(error.toString()),
      );
    }
  }

  @override
  Future<Either<Failure, List<EarlyCheckoutRequestEntity>>>
  getEarlyCheckoutRequests({
    String status = 'pending',
    required String languageCode,
  }) async {
    try {
      return Right<Failure, List<EarlyCheckoutRequestEntity>>(
        await _remoteDataSource.getEarlyCheckoutRequests(
          status: status,
          languageCode: languageCode,
        ),
      );
    } on Failure catch (failure) {
      return Left<Failure, List<EarlyCheckoutRequestEntity>>(failure);
    } catch (error) {
      return Left<Failure, List<EarlyCheckoutRequestEntity>>(
        ServerFailure(error.toString()),
      );
    }
  }

  @override
  Future<Either<Failure, EarlyCheckoutActionResultEntity>> decideEarlyCheckout({
    required String attendanceId,
    required String action,
    String? reason,
    required String languageCode,
  }) async {
    try {
      return Right<Failure, EarlyCheckoutActionResultEntity>(
        await _remoteDataSource.decideEarlyCheckout(
          attendanceId: attendanceId,
          action: action,
          reason: reason,
          languageCode: languageCode,
        ),
      );
    } on Failure catch (failure) {
      return Left<Failure, EarlyCheckoutActionResultEntity>(failure);
    } catch (error) {
      return Left<Failure, EarlyCheckoutActionResultEntity>(
        ServerFailure(error.toString()),
      );
    }
  }
}
