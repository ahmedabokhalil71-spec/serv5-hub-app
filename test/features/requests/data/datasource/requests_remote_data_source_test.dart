import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serv5_hub/core/failure/failures.dart';
import 'package:serv5_hub/core/network/api_end_points.dart';
import 'package:serv5_hub/core/network/api_service.dart';
import 'package:serv5_hub/core/network/tocken_storage_service.dart';
import 'package:serv5_hub/core/utils/constants/storage_keys.dart';
import 'package:serv5_hub/core/utils/shared_prefrences_helper.dart';
import 'package:serv5_hub/features/requests/data/datasource/requests_remote_data_source.dart';
import 'package:serv5_hub/features/requests/domain/entities/requests_entity.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'loads request rows and all metadata with server query filters',
    () async {
      final List<RequestOptions> sentRequests = <RequestOptions>[];
      final ApiService apiService = await _apiService(
        onRequest: (RequestOptions options, RequestInterceptorHandler handler) {
          sentRequests.add(options);
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              statusCode: 200,
              data: _requestsResponse,
            ),
          );
        },
      );

      final RequestsPageEntity page =
          await RequestsRemoteDataSourceImpl(apiService).getRequests(
            status: 'pending',
            requestType: 'permission',
            page: 2,
            languageCode: 'ar',
          );

      expect(sentRequests, hasLength(1));
      expect(sentRequests.single.method, 'GET');
      expect(sentRequests.single.path, ApisEndpoints.leaves);
      expect(sentRequests.single.queryParameters, <String, dynamic>{
        'page': 2,
        'status': 'pending',
        'request_type': 'permission',
      });
      expect(sentRequests.single.headers['Authorization'], 'Bearer test-token');
      expect(sentRequests.single.headers['Accept-Language'], 'ar');
      expect(page.requests, hasLength(1));
      expect(page.requests.single.requestType, 'permission');
      expect(page.requests.single.statusLabelAr, 'قيد الانتظار');
      expect(page.requests.single.statusLabelEn, 'Pending');
      expect(page.requests.single.startTime, '11:30');
      expect(page.requests.single.endTime, '13:30');
      expect(page.requests.single.reason, 'Dental appointment');
      expect(page.balanceCard?.availableDays, 14);
      expect(page.balances, hasLength(2));
      expect(page.filterOptions.statuses.map((option) => option.key), <String>[
        'all',
        'pending',
      ]);
      expect(page.filterOptions.requestTypes, hasLength(2));
      expect(page.filterOptions.leaveTypes, hasLength(2));
      expect(page.pagination.currentPage, 2);
      expect(page.pagination.lastPage, 3);
      expect(page.pagination.hasMore, isTrue);
    },
  );

  test(
    'posts leave and permission payloads without conflating response shapes',
    () async {
      final List<RequestOptions> sentRequests = <RequestOptions>[];
      final ApiService apiService = await _apiService(
        onRequest: (RequestOptions options, RequestInterceptorHandler handler) {
          sentRequests.add(options);
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              statusCode: 201,
              data: <String, dynamic>{
                'success': true,
                'message': 'Request submitted.',
                'data': <String, dynamic>{
                  'id':
                      options.data is Map &&
                          (options.data as Map).containsKey('requested_time')
                      ? 15
                      : 14,
                  'request_type':
                      options.data is Map &&
                          (options.data as Map).containsKey('requested_time')
                      ? 'permission'
                      : 'leave',
                  'status': 'pending',
                  'status_label_ar': 'قيد الانتظار',
                  'status_label_en': 'Pending',
                  'start_time': '11:30',
                  'end_time': '13:30',
                },
                'meta': <String, dynamic>{},
              },
            ),
          );
        },
      );
      final RequestsRemoteDataSource dataSource = RequestsRemoteDataSourceImpl(
        apiService,
      );

      final RequestSubmissionEntity leave = await dataSource.createLeaveRequest(
        const CreateLeaveRequestEntity(
          leaveTypeId: 1,
          startDate: '2026-06-01',
          endDate: '2026-06-03',
          reason: 'ظرف عائلي طارئ',
        ),
        languageCode: 'en',
      );
      final RequestSubmissionEntity permission = await dataSource
          .createPermissionRequest(
            const CreatePermissionRequestEntity(
              date: '2026-05-25',
              requestedTime: '11:30',
              duration: 2,
              reason: 'استئذان لموعد عيادة الأسنان',
            ),
            languageCode: 'ar',
          );

      expect(sentRequests, hasLength(2));
      expect(sentRequests.every((request) => request.method == 'POST'), isTrue);
      expect(
        sentRequests.every((request) => request.path == ApisEndpoints.leaves),
        isTrue,
      );
      expect(sentRequests[0].data, <String, dynamic>{
        'leave_type_id': 1,
        'start_date': '2026-06-01',
        'end_date': '2026-06-03',
        'reason': 'ظرف عائلي طارئ',
      });
      expect(sentRequests[1].data, <String, dynamic>{
        'request_type': 'permission',
        'date': '2026-05-25',
        'requested_time': '11:30',
        'duration': 2,
        'reason': 'استئذان لموعد عيادة الأسنان',
      });
      expect(sentRequests[0].headers['Accept-Language'], 'en');
      expect(sentRequests[1].headers['Accept-Language'], 'ar');
      expect(
        (sentRequests[1].data as Map).containsKey('leave_type_id'),
        isFalse,
      );
      expect(leave.request?.requestType, 'leave');
      expect(permission.request?.requestType, 'permission');
      expect(permission.request?.startTime, '11:30');
      expect(permission.request?.endTime, '13:30');
      expect(permission.message, 'Request submitted.');
    },
  );

  test('keeps validation messages and field errors from the API', () async {
    final ApiService apiService = await _apiService(
      onRequest: (RequestOptions options, RequestInterceptorHandler handler) {
        final Response<dynamic> response = Response<dynamic>(
          requestOptions: options,
          statusCode: 422,
          data: <String, dynamic>{
            'message': 'Invalid leave dates.',
            'errors': <String, dynamic>{
              'start_date': <String>['The start date is invalid.'],
            },
          },
        );
        handler.reject(
          DioException(
            requestOptions: options,
            response: response,
            type: DioExceptionType.badResponse,
          ),
        );
      },
    );

    await expectLater(
      RequestsRemoteDataSourceImpl(apiService).createLeaveRequest(
        const CreateLeaveRequestEntity(
          leaveTypeId: 1,
          startDate: '2026-06-01',
          endDate: '2026-06-03',
        ),
        languageCode: 'ar',
      ),
      throwsA(
        isA<ServerFailure>()
            .having((failure) => failure.errorMessage, 'message', isNotEmpty)
            .having(
              (failure) => failure.fieldErrors['start_date']?.first,
              'start_date error',
              'The start date is invalid.',
            ),
      ),
    );
  });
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

const Map<String, dynamic> _requestsResponse = <String, dynamic>{
  'status': true,
  'data': <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 15,
      'uuid': 'request-15',
      'title_ar': 'استئذان',
      'title_en': 'Permission',
      'type_name': 'Permission',
      'request_type': 'permission',
      'start_date': '2026-05-25',
      'start_time': '11:30',
      'end_time': '13:30',
      'duration': 2,
      'duration_unit': 'hours',
      'duration_label': '2 hours',
      'duration_label_ar': 'ساعتان',
      'status': 'pending',
      'status_label_ar': 'قيد الانتظار',
      'status_label_en': 'Pending',
      'reason': 'Dental appointment',
    },
  ],
  'meta': <String, dynamic>{
    'balance_card': <String, dynamic>{
      'leave_type_id': 1,
      'leave_type_name': 'Annual leave',
      'available_days': 14,
      'used_days': 6,
      'total_allowance': 20,
      'progress': 0.3,
    },
    'balances': <Map<String, dynamic>>[
      <String, dynamic>{
        'leave_type_id': 1,
        'leave_type_name': 'Annual leave',
        'available_days': 14,
        'used_days': 6,
        'total_allowance': 20,
      },
      <String, dynamic>{
        'leave_type_id': 2,
        'leave_type_name': 'Sick leave',
        'available_days': 10,
        'used_days': 0,
        'total_allowance': 10,
        'banner_message_ar': 'لديك 10 أيام إجازة مرضية.',
        'banner_message_en': 'You have 10 sick leave days.',
      },
    ],
    'filter_options': <String, dynamic>{
      'statuses': <Map<String, dynamic>>[
        <String, dynamic>{'key': 'all', 'label': 'All', 'label_ar': 'الكل'},
        <String, dynamic>{
          'key': 'pending',
          'label': 'Pending',
          'label_ar': 'قيد الانتظار',
        },
      ],
      'request_types': <Map<String, dynamic>>[
        <String, dynamic>{'key': 'all', 'label': 'All', 'label_ar': 'الكل'},
        <String, dynamic>{
          'key': 'permission',
          'label': 'Permission',
          'label_ar': 'استئذان',
        },
      ],
      'leave_types': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 1,
          'name': 'Annual leave',
          'type': 'daily',
          'is_hourly': false,
        },
        <String, dynamic>{
          'id': 4,
          'name': 'Permission',
          'type': 'hourly',
          'is_hourly': true,
        },
      ],
    },
    'pagination': <String, dynamic>{
      'current_page': 2,
      'last_page': 3,
      'per_page': 15,
      'total': 31,
    },
  },
};
