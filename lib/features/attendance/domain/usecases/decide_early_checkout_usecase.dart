import 'package:dartz/dartz.dart';

import '../../../../core/failure/failures.dart';
import '../entities/early_checkout_request_entity.dart';
import '../repo/early_checkout_repository.dart';

class DecideEarlyCheckoutUseCase {
  const DecideEarlyCheckoutUseCase(this._repository);

  final EarlyCheckoutRepository _repository;

  Future<Either<Failure, EarlyCheckoutActionResultEntity>> call({
    required String attendanceId,
    required String action,
    String? reason,
    required String languageCode,
  }) => _repository.decideEarlyCheckout(
    attendanceId: attendanceId,
    action: action,
    reason: reason,
    languageCode: languageCode,
  );
}
