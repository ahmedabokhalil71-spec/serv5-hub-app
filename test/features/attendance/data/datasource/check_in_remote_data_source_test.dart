import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serv5_hub/core/failure/failures.dart';
import 'package:serv5_hub/core/network/api_end_points.dart';
import 'package:serv5_hub/core/network/api_service.dart';
import 'package:serv5_hub/core/network/tocken_storage_service.dart';
import 'package:serv5_hub/core/utils/constants/storage_keys.dart';
import 'package:serv5_hub/core/utils/shared_prefrences_helper.dart';
import 'package:serv5_hub/features/attendance/data/datasource/attendance_device_service.dart';
import 'package:serv5_hub/features/attendance/data/datasource/check_in_remote_data_source.dart';
import 'package:serv5_hub/features/attendance/data/models/check_in_request_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'loads today attendance from attendance/today without query params',
    () async {
      final List<RequestOptions> sentRequests = <RequestOptions>[];
      final ApiService apiService = await _apiService(
        onRequest: (RequestOptions options, RequestInterceptorHandler handler) {
          sentRequests.add(options);
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              statusCode: 200,
              data: _todayResponse,
            ),
          );
        },
      );

      final entity = await CheckInRemoteDataSourceImpl(
        apiService,
        _FakeAttendanceDeviceService(),
      ).getTodayAttendance();

      expect(sentRequests, hasLength(1));
      expect(sentRequests.single.method, 'GET');
      expect(sentRequests.single.path, ApisEndpoints.attendanceToday);
      expect(sentRequests.single.queryParameters, isEmpty);
      expect(sentRequests.single.headers['Authorization'], 'Bearer test-token');
      expect(entity?.checkInTime, isNotNull);
      expect(entity?.checkOutTime, isNull);
      expect(entity?.status, 'in_progress');
      expect(entity?.branch?.name, 'Checked in at Serv5 Mansoura HQ');
      expect(entity?.isWorkingNow, isTrue);
      expect(entity?.isCheckedIn, isTrue);
      expect(entity?.elapsedSeconds, 13338);
      expect(entity?.formattedElapsed, '03:42:18');
      expect(entity?.canCheckOut, isFalse);
      expect(entity?.checkoutReason, 'minimum_work_duration_not_completed');
      expect(
        entity?.checkoutEligibleAt,
        DateTime.parse('2026-11-16T17:07:00Z'),
      );
      expect(entity?.remainingSeconds, 15462);
    },
  );

  test('posts the existing check-in payload unchanged', () async {
    final List<RequestOptions> sentRequests = <RequestOptions>[];
    final ApiService apiService = await _apiService(
      onRequest: (RequestOptions options, RequestInterceptorHandler handler) {
        sentRequests.add(options);
        handler.resolve(
          Response<dynamic>(
            requestOptions: options,
            statusCode: 200,
            data: _attendanceResponse('Checked in.'),
          ),
        );
      },
    );

    await CheckInRemoteDataSourceImpl(
      apiService,
      _FakeAttendanceDeviceService(),
    ).checkIn();

    expect(sentRequests.single.method, 'POST');
    expect(sentRequests.single.path, ApisEndpoints.checkIn);
    expect(sentRequests.single.data, <String, dynamic>{
      'device_id': 'test-device-id',
      'latitude': 30.04442,
      'longitude': 31.235712,
      'wifi_ssid': 'Serv5_HQ_Office',
      'wifi_bssid': '00:14:22:01:23:45',
    });
  });

  test(
    'posts the documented check-out payload including Wi-Fi fields',
    () async {
      final List<RequestOptions> sentRequests = <RequestOptions>[];
      final ApiService apiService = await _apiService(
        onRequest: (RequestOptions options, RequestInterceptorHandler handler) {
          sentRequests.add(options);
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              statusCode: 200,
              data: _attendanceResponse('Checked out.'),
            ),
          );
        },
      );

      await CheckInRemoteDataSourceImpl(
        apiService,
        _FakeAttendanceDeviceService(),
      ).checkOut();

      expect(sentRequests.single.method, 'POST');
      expect(sentRequests.single.path, ApisEndpoints.checkOut);
      expect(sentRequests.single.data, <String, dynamic>{
        'device_id': 'test-device-id',
        'latitude': 30.04442,
        'longitude': 31.235712,
        'wifi_ssid': 'Serv5_HQ_Office',
        'wifi_bssid': '00:14:22:01:23:45',
      });
    },
  );

  test(
    'throws the mapped server failure for an unsuccessful today response',
    () async {
      final ApiService apiService = await _apiService(
        onRequest: (RequestOptions options, RequestInterceptorHandler handler) {
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              statusCode: 200,
              data: <String, dynamic>{
                'success': false,
                'message': 'Session expired.',
              },
            ),
          );
        },
      );

      expect(
        () => CheckInRemoteDataSourceImpl(
          apiService,
          _FakeAttendanceDeviceService(),
        ).getTodayAttendance(),
        throwsA(
          isA<ServerFailure>().having(
            (ServerFailure failure) => failure.errorMessage,
            'message',
            'Session expired.',
          ),
        ),
      );
    },
  );
}

Future<ApiService> _apiService({
  required void Function(RequestOptions, RequestInterceptorHandler) onRequest,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    StorageKeys.locale: 'ar',
  });
  final SharedPreferences preferences = await SharedPreferences.getInstance();
  final ApiService apiService = await ApiService.create(
    SharedPrefsHelper(sharedPreferences: preferences),
    tokenStorageService: _TestTokenStorageService(),
    customDio: Dio(
      BaseOptions(
        baseUrl: ApisEndpoints.baseUrl,
        headers: <String, String>{
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    ),
    enableLogger: false,
  );
  apiService.dio.interceptors.add(InterceptorsWrapper(onRequest: onRequest));
  return apiService;
}

class _FakeAttendanceDeviceService implements AttendanceDeviceService {
  const _FakeAttendanceDeviceService();

  @override
  Future<CheckInRequestModel> createRequest() async =>
      const CheckInRequestModel(
        deviceId: 'test-device-id',
        latitude: 30.04442,
        longitude: 31.235712,
        wifiSsid: 'Serv5_HQ_Office',
        wifiBssid: '00:14:22:01:23:45',
      );
}

class _TestTokenStorageService extends TokenStorageService {
  @override
  Future<String?> getAccessToken() async => 'test-token';

  @override
  Future<bool> isAccessTokenExpired({
    Duration clockSkew = const Duration(seconds: 15),
  }) async => false;

  @override
  Future<bool> hasRefreshToken() async => false;

  @override
  Future<String?> getVisitorToken() async => null;
}

const Map<String, dynamic> _todayResponse = <String, dynamic>{
  'success': true,
  'message': 'Data retrieved successfully.',
  'data': <String, dynamic>{
    'id': 16,
    'date': '2026-11-16',
    'check_in': '09:07 AM',
    'check_out': '--:--',
    'status': 'in_progress',
    'status_label': 'قيد التنفيذ',
    'working_card': <String, dynamic>{
      'branch_info': 'Checked in at Serv5 Mansoura HQ',
      'timer_start': '2026-11-16T09:07:00Z',
      'is_working_now': true,
      'elapsed_seconds': 13338,
      'formatted_elapsed': '03:42:18',
      'can_check_out': false,
      'checkout_reason': 'minimum_work_duration_not_completed',
      'checkout_eligible_at': '2026-11-16T17:07:00Z',
      'remaining_seconds': 15462,
    },
  },
};

Map<String, dynamic> _attendanceResponse(String message) => <String, dynamic>{
  'success': true,
  'message': message,
  'data': <String, dynamic>{
    'uuid': 'attendance-uuid',
    'date': '2026-11-16',
    'check_in_time': '2026-11-16T09:07:00Z',
    'check_out_time': null,
    'status': 'present',
    'status_label': 'Present',
  },
};
