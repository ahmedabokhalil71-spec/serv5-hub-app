import '../../../../core/failure/failures.dart';
import '../../../../core/network/api_end_points.dart';
import '../../../../core/network/api_service.dart';
import '../../domain/entities/attendance_entity.dart';
import 'attendance_device_service.dart';
import '../models/check_in_request_model.dart';
import '../models/check_in_response_model.dart';

abstract class CheckInRemoteDataSource {
  Future<AttendanceEntity> checkIn();
  Future<AttendanceEntity> checkOut();
  Future<AttendanceEntity?> getTodayAttendance();
}

class CheckInRemoteDataSourceImpl implements CheckInRemoteDataSource {
  const CheckInRemoteDataSourceImpl(this._apiService, this._deviceService);

  final ApiService _apiService;
  final AttendanceDeviceService _deviceService;

  @override
  Future<AttendanceEntity> checkIn() async {
    return _submitAttendance(
      endpoint: ApisEndpoints.checkIn,
      defaultFailureMessage: 'Check-in failed.',
      includeWifi: true,
    );
  }

  @override
  Future<AttendanceEntity> checkOut() async {
    return _submitAttendance(
      endpoint: ApisEndpoints.checkOut,
      defaultFailureMessage: 'Check-out failed.',
      includeWifi: true,
    );
  }

  Future<AttendanceEntity> _submitAttendance({
    required String endpoint,
    required String defaultFailureMessage,
    required bool includeWifi,
  }) async {
    final CheckInRequestModel request = await _deviceService.createRequest();
    final result = await _apiService.post(
      urlEndPoint: endpoint,
      data: includeWifi ? request.toJson() : request.toCheckOutJson(),
    );

    return result.fold((Failure failure) => throw failure, (
      dynamic response,
    ) async {
      if (response is! Map) {
        throw const ServerFailure('Invalid attendance response.');
      }

      final CheckInResponseModel model = CheckInResponseModel.fromJson(
        Map<String, dynamic>.from(response),
      );
      if (model.success != true) {
        throw ServerFailure(
          model.message?.trim().isNotEmpty == true
              ? model.message!
              : defaultFailureMessage,
        );
      }
      final attendance = model.attendance;
      if (attendance == null) {
        final AttendanceEntity? refreshed = await getTodayAttendance();
        if (refreshed != null) {
          return refreshed;
        }
        throw const ServerFailure('Invalid attendance response.');
      }

      return attendance.toEntity(message: model.message);
    });
  }

  @override
  Future<AttendanceEntity?> getTodayAttendance() async {
    final result = await _apiService.get(
      urlEndPoint: ApisEndpoints.attendanceToday,
    );

    return result.fold((Failure failure) => throw failure, (dynamic response) {
      if (response is! Map) {
        throw const ServerFailure('Invalid attendance response.');
      }

      final CheckInResponseModel model = CheckInResponseModel.fromJson(
        Map<String, dynamic>.from(response),
      );
      if (model.success != true) {
        throw ServerFailure(
          model.message?.trim().isNotEmpty == true
              ? model.message!
              : 'Unable to load today attendance.',
        );
      }

      return model.attendance?.toEntity(message: model.message);
    });
  }
}
