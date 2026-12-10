import 'package:dartz/dartz.dart';

import '../../../../core/failure/failures.dart';
import '../entities/early_checkout_request_entity.dart';
import '../repo/early_checkout_repository.dart';

class RequestEarlyCheckoutUseCase {
  const RequestEarlyCheckoutUseCase(this._repository);

  final EarlyCheckoutRepository _repository;

  Future<Either<Failure, EarlyCheckoutActionResultEntity>> call({
    String? reason,
  }) => _repository.requestEarlyCheckout(reason: reason);
}
