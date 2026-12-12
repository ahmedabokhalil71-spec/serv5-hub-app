import 'package:dartz/dartz.dart';

import '../../../../core/failure/failures.dart';
import '../entities/early_checkout_request_entity.dart';
import '../repo/early_checkout_repository.dart';

class GetEarlyCheckoutRequestsUseCase {
  const GetEarlyCheckoutRequestsUseCase(this._repository);

  final EarlyCheckoutRepository _repository;

  Future<Either<Failure, List<EarlyCheckoutRequestEntity>>> call({
    String status = 'pending',
    required String languageCode,
  }) => _repository.getEarlyCheckoutRequests(
    status: status,
    languageCode: languageCode,
  );
}
