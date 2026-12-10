import 'package:dartz/dartz.dart';

import '../../../../core/failure/failures.dart';
import '../entities/early_checkout_request_entity.dart';

abstract class EarlyCheckoutRepository {
  Future<Either<Failure, EarlyCheckoutActionResultEntity>>
  requestEarlyCheckout({String? reason});

  Future<Either<Failure, List<EarlyCheckoutRequestEntity>>>
  getEarlyCheckoutRequests({
    String status = 'pending',
    required String languageCode,
  });

  Future<Either<Failure, EarlyCheckoutActionResultEntity>> decideEarlyCheckout({
    required String attendanceId,
    required String action,
    String? reason,
    required String languageCode,
  });
}
