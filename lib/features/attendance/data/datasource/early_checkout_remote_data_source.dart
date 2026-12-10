import 'package:dio/dio.dart';

import '../../../../core/failure/failures.dart';
import '../../../../core/network/api_end_points.dart';
import '../../../../core/network/api_service.dart';
import '../../domain/entities/early_checkout_request_entity.dart';
import '../models/early_checkout_request_model.dart';

abstract class EarlyCheckoutRemoteDataSource {
  Future<EarlyCheckoutActionResultEntity> requestEarlyCheckout({
    String? reason,
  });

  Future<List<EarlyCheckoutRequestEntity>> getEarlyCheckoutRequests({
    String status = 'pending',
    required String languageCode,
  });

  Future<EarlyCheckoutActionResultEntity> decideEarlyCheckout({
    required String attendanceId,
    required String action,
    String? reason,
    required String languageCode,
  });
}

class EarlyCheckoutRemoteDataSourceImpl
    implements EarlyCheckoutRemoteDataSource {
  const EarlyCheckoutRemoteDataSourceImpl(this._apiService);

  final ApiService _apiService;

  @override
  Future<EarlyCheckoutActionResultEntity> requestEarlyCheckout({
    String? reason,
  }) async {
    final String? trimmedReason = reason?.trim();
    final result = await _apiService.post(
      urlEndPoint: ApisEndpoints.earlyCheckoutRequest,
      data: trimmedReason != null && trimmedReason.isNotEmpty
          ? <String, dynamic>{'reason': trimmedReason}
          : const <String, dynamic>{},
    );

    return result.fold((Failure failure) => throw failure, (dynamic response) {
      if (response is! Map) {
        throw const ServerFailure('Invalid early checkout response.');
      }
      final Map<String, dynamic> json = Map<String, dynamic>.from(response);
      if (json['success'] == false) {
        throw ServerFailure(
          _message(json) ?? 'Unable to request early checkout.',
        );
      }
      final Map<String, dynamic>? data = json['data'] is Map
          ? Map<String, dynamic>.from(json['data'] as Map)
          : null;
      return EarlyCheckoutActionResultEntity(
        message: _message(json),
        status:
            data?['early_checkout_status']?.toString() ??
            data?['status']?.toString(),
      );
    });
  }

  @override
  Future<List<EarlyCheckoutRequestEntity>> getEarlyCheckoutRequests({
    String status = 'pending',
    required String languageCode,
  }) async {
    final result = await _apiService.get(
      urlEndPoint: ApisEndpoints.earlyCheckoutRequests,
      queryParameters: <String, dynamic>{
        if (status.trim().isNotEmpty && status != 'all') 'status': status,
      },
      options: Options(
        headers: <String, String>{'Accept-Language': languageCode},
      ),
    );

    return result.fold((Failure failure) => throw failure, (dynamic response) {
      if (response is! Map) {
        throw const ServerFailure('Invalid early checkout requests response.');
      }
      final Map<String, dynamic> json = Map<String, dynamic>.from(response);
      if (json['success'] == false) {
        throw ServerFailure(
          _message(json) ?? 'Unable to load early checkout requests.',
        );
      }
      return EarlyCheckoutRequestModel.listFromResponse(
        json,
        defaultStatus: status != 'all' ? status : null,
      );
    });
  }

  @override
  Future<EarlyCheckoutActionResultEntity> decideEarlyCheckout({
    required String attendanceId,
    required String action,
    String? reason,
    required String languageCode,
  }) async {
    final String? trimmedReason = reason?.trim();
    final result = await _apiService.post(
      urlEndPoint: ApisEndpoints.earlyCheckoutDecision(attendanceId),
      data: <String, dynamic>{
        'action': action,
        if (trimmedReason != null && trimmedReason.isNotEmpty)
          'reason': trimmedReason,
      },
      options: Options(
        headers: <String, String>{'Accept-Language': languageCode},
      ),
    );

    return result.fold((Failure failure) => throw failure, (dynamic response) {
      if (response is! Map) {
        throw const ServerFailure('Invalid early checkout decision response.');
      }
      final Map<String, dynamic> json = Map<String, dynamic>.from(response);
      if (json['success'] == false) {
        throw ServerFailure(
          _message(json) ?? 'Unable to update early checkout request.',
        );
      }
      final Map<String, dynamic>? data = json['data'] is Map
          ? Map<String, dynamic>.from(json['data'] as Map)
          : null;
      return EarlyCheckoutActionResultEntity(
        message: _message(json),
        status:
            data?['early_checkout_status']?.toString() ??
            data?['status']?.toString() ??
            action,
      );
    });
  }
}

String? _message(Map<String, dynamic> json) {
  final dynamic raw = json['message'];
  if (raw is! String) return null;
  final String trimmed = raw.trim();
  return trimmed.isEmpty ? null : trimmed;
}
