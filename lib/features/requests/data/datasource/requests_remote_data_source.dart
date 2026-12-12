import 'package:dio/dio.dart';

import '../../../../core/failure/failures.dart';
import '../../../../core/network/api_end_points.dart';
import '../../../../core/network/api_service.dart';
import '../../domain/entities/requests_entity.dart';
import '../models/requests_response_model.dart';

abstract class RequestsRemoteDataSource {
  Future<RequestsPageEntity> getRequests({
    String? status,
    String? requestType,
    required int page,
    required String languageCode,
  });

  Future<RequestSubmissionEntity> createLeaveRequest(
    CreateLeaveRequestEntity request, {
    required String languageCode,
  });

  Future<RequestSubmissionEntity> createPermissionRequest(
    CreatePermissionRequestEntity request, {
    required String languageCode,
  });
}

class RequestsRemoteDataSourceImpl implements RequestsRemoteDataSource {
  const RequestsRemoteDataSourceImpl(this._apiService);

  final ApiService _apiService;

  @override
  Future<RequestsPageEntity> getRequests({
    String? status,
    String? requestType,
    required int page,
    required String languageCode,
  }) async {
    final Map<String, dynamic> queryParameters = <String, dynamic>{
      'page': page,
      if (status != null && status != 'all') 'status': status,
      if (requestType != null && requestType != 'all')
        'request_type': requestType,
    };
    final result = await _apiService.get(
      urlEndPoint: ApisEndpoints.leaves,
      queryParameters: queryParameters,
      options: Options(
        headers: <String, String>{'Accept-Language': languageCode},
      ),
    );

    return result.fold((Failure failure) => throw failure, (dynamic response) {
      if (response is! Map) {
        throw const ServerFailure('Invalid leave requests response.');
      }
      final Map<String, dynamic> json = Map<String, dynamic>.from(response);
      if (json['status'] == false || json['success'] == false) {
        throw ServerFailure(
          _responseMessage(json) ?? 'Unable to load requests.',
        );
      }
      if (json['data'] is! List && _map(json['data'])['data'] is! List) {
        throw const ServerFailure('Invalid leave requests response.');
      }
      return RequestsPageModel.fromJson(json).toEntity();
    });
  }

  @override
  Future<RequestSubmissionEntity> createLeaveRequest(
    CreateLeaveRequestEntity request, {
    required String languageCode,
  }) {
    return _createRequest(<String, dynamic>{
      'leave_type_id': request.leaveTypeId,
      'start_date': request.startDate,
      'end_date': request.endDate,
      if (request.reason?.trim().isNotEmpty == true)
        'reason': request.reason!.trim(),
    }, languageCode: languageCode);
  }

  @override
  Future<RequestSubmissionEntity> createPermissionRequest(
    CreatePermissionRequestEntity request, {
    required String languageCode,
  }) {
    return _createRequest(<String, dynamic>{
      'request_type': 'permission',
      'date': request.date,
      'requested_time': request.requestedTime,
      'duration': request.duration,
      if (request.reason?.trim().isNotEmpty == true)
        'reason': request.reason!.trim(),
    }, languageCode: languageCode);
  }

  Future<RequestSubmissionEntity> _createRequest(
    Map<String, dynamic> payload, {
    required String languageCode,
  }) async {
    final result = await _apiService.post(
      urlEndPoint: ApisEndpoints.leaves,
      data: payload,
      options: Options(
        headers: <String, String>{'Accept-Language': languageCode},
      ),
    );

    return result.fold((Failure failure) => throw failure, (dynamic response) {
      if (response is! Map) {
        throw const ServerFailure('Invalid leave request response.');
      }
      final Map<String, dynamic> json = Map<String, dynamic>.from(response);
      if (json['success'] == false || json['status'] == false) {
        throw ServerFailure(
          _responseMessage(json) ?? 'Unable to submit request.',
        );
      }
      final RequestSubmissionModel model = RequestSubmissionModel.fromJson(
        json,
      );
      if (model.request == null && model.message == null) {
        throw const ServerFailure('Invalid leave request response.');
      }
      return model.toEntity();
    });
  }
}

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

String? _responseMessage(Map<String, dynamic> json) {
  final dynamic message = json['message'];
  return message is String && message.trim().isNotEmpty ? message.trim() : null;
}
