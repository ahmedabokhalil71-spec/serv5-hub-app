import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serv5_hub/core/network/api_end_points.dart';
import 'package:serv5_hub/core/network/api_service.dart';
import 'package:serv5_hub/core/network/tocken_storage_service.dart';
import 'package:serv5_hub/core/utils/constants/storage_keys.dart';
import 'package:serv5_hub/core/utils/shared_prefrences_helper.dart';
import 'package:serv5_hub/features/attendance/data/datasource/early_checkout_remote_data_source.dart';
import 'package:serv5_hub/features/attendance/data/models/attendance_model.dart';
import 'package:serv5_hub/features/attendance/data/models/early_checkout_request_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'supports early checkout request, listing, and super admin decision',
    () async {
      final List<RequestOptions> requests = <RequestOptions>[];
      SharedPreferences.setMockInitialValues(<String, Object>{
        StorageKeys.locale: 'ar',
      });
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      final ApiService apiService = await ApiService.create(
        SharedPrefsHelper(sharedPreferences: preferences),
        tokenStorageService: _TokenStorage(),
        customDio: Dio(BaseOptions(baseUrl: ApisEndpoints.baseUrl)),
        enableLogger: false,
      );
      apiService.dio.interceptors.add(
        InterceptorsWrapper(
          onRequest:
              (RequestOptions options, RequestInterceptorHandler handler) {
                requests.add(options);
                if (options.path == ApisEndpoints.earlyCheckoutRequest) {
                  handler.resolve(
                    Response<dynamic>(
                      requestOptions: options,
                      statusCode: 200,
                      data: <String, dynamic>{
                        'success': true,
                        'message': 'تم تقديم طلب الانصراف المبكر.',
                        'data': <String, dynamic>{'status': 'pending'},
                      },
                    ),
                  );
                  return;
                }
                if (options.path == ApisEndpoints.earlyCheckoutRequests) {
                  handler.resolve(
                    Response<dynamic>(
                      requestOptions: options,
                      statusCode: 200,
                      data: <String, dynamic>{
                        'success': true,
                        'data': <Map<String, dynamic>>[
                          <String, dynamic>{
                            'id': 42,
                            'date': '2026-12-10',
                            'check_in': '09:00 AM',
                            'early_checkout_reason': 'ظرف طارئ',
                            'early_checkout_status': 'pending',
                            'employee': <String, dynamic>{
                              'name': 'Shahd',
                              'employee_code': 'EMP-01',
                              'branch': <String, dynamic>{
                                'name': 'Mansoura HQ',
                              },
                            },
                          },
                        ],
                      },
                    ),
                  );
                  return;
                }
                if (options.path == ApisEndpoints.earlyCheckoutDecision('42')) {
                  handler.resolve(
                    Response<dynamic>(
                      requestOptions: options,
                      statusCode: 200,
                      data: <String, dynamic>{
                        'success': true,
                        'message': 'تمت الموافقة على الانصراف المبكر.',
                        'data': <String, dynamic>{'status': 'approved'},
                      },
                    ),
                  );
                  return;
                }
                handler.reject(DioException(requestOptions: options));
              },
        ),
      );

      final EarlyCheckoutRemoteDataSource dataSource =
          EarlyCheckoutRemoteDataSourceImpl(apiService);

      final requestResult = await dataSource.requestEarlyCheckout(
        reason: 'ظرف طارئ',
      );
      expect(requests[0].method, 'POST');
      expect(requests[0].path, ApisEndpoints.earlyCheckoutRequest);
      expect(requests[0].data, <String, dynamic>{'reason': 'ظرف طارئ'});
      expect(requestResult.status, 'pending');

      final items = await dataSource.getEarlyCheckoutRequests(
        status: 'pending',
        languageCode: 'ar',
      );
      expect(requests[1].method, 'GET');
      expect(requests[1].path, ApisEndpoints.earlyCheckoutRequests);
      expect(requests[1].queryParameters, <String, dynamic>{
        'status': 'pending',
      });
      expect(items, hasLength(1));
      expect(items.single.attendanceId, '42');
      expect(items.single.employeeName, 'Shahd');
      expect(items.single.reason, 'ظرف طارئ');

      final decision = await dataSource.decideEarlyCheckout(
        attendanceId: '42',
        action: 'approve',
        reason: 'موافقة السوبر أدمن',
        languageCode: 'ar',
      );
      expect(requests[2].method, 'POST');
      expect(requests[2].path, 'attendance/42/early-checkout-decision');
      expect(requests[2].data, <String, dynamic>{
        'action': 'approve',
        'reason': 'موافقة السوبر أدمن',
      });
      expect(decision.status, 'approved');
    },
  );

  test('AttendanceModel parses delay_formatted, delay_details, full dates, and approved early checkout', () {
    final AttendanceModel model = AttendanceModel.fromJson(<String, dynamic>{
      'id': 42,
      'date': '2026-12-10',
      'delay_minutes': 143,
      'delay_formatted': '2 س 23 د',
      'delay_details': <String, dynamic>{
        'total_minutes': 143,
        'hours': 2,
        'minutes': 23,
        'formatted': '2 س 23 د',
        'formatted_en': '2h 23m',
        'formatted_ar': '2 س 23 د',
      },
      'header': <String, dynamic>{
        'formatted_date': 'Thursday, 10 December 2026',
        'formatted_date_ar': 'الخميس، 10 ديسمبر 2026',
      },
      'attendance_details': <String, dynamic>{
        'date': '2026-12-10',
        'formatted_date_ar': 'الخميس، 10 ديسمبر 2026',
        'formatted_date_en': 'Thursday, 10 December 2026',
        'day_name_ar': 'الخميس',
        'day_name_en': 'Thursday',
      },
      'working_card': <String, dynamic>{
        'is_working_now': true,
        'can_check_out': true,
        'checkout_reason': 'super_admin_approved_early_checkout',
      },
    });

    final entity = model.toEntity();
    expect(entity.id, 42);
    expect(entity.delayMinutes, 143);
    expect(entity.delayFormatted, '2 س 23 د');
    expect(entity.delayDetails?.hours, 2);
    expect(entity.delayDetails?.minutes, 23);
    expect(entity.localizedDelay('en'), '2h 23m');
    expect(entity.localizedDelay('ar'), '2 س 23 د');
    expect(entity.localizedFormattedDate('ar'), 'الخميس، 10 ديسمبر 2026');
    expect(entity.localizedFormattedDate('en'), 'Thursday, 10 December 2026');
    expect(entity.dayNameAr, 'الخميس');
    expect(entity.dayNameEn, 'Thursday');
    expect(entity.canCheckOut, isTrue);
    expect(entity.isEarlyCheckoutApproved, isTrue);
  });

  test('EarlyCheckoutRequestModel ignores attendance status in_progress and keeps request pending', () {
    final items = EarlyCheckoutRequestModel.listFromResponse(<String, dynamic>{
      'success': true,
      'data': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 99,
          'status': 'in_progress',
          'date': '2026-12-10',
          'check_in': '01:38 م',
          'employee': <String, dynamic>{
            'name': 'System Administrator',
            'employee_code': 'EMP-0000',
          },
          'early_checkout': <String, dynamic>{
            'status': 'pending',
            'reason': 'ظرف طارئ',
          },
        },
        <String, dynamic>{
          'id': 100,
          'status': 'in_progress',
          'date': '2026-12-10',
          'employee': <String, dynamic>{'name': 'Ali'},
        },
      ],
    }, defaultStatus: 'pending');

    expect(items, hasLength(2));
    expect(items[0].isPending, isTrue);
    expect(items[0].status, 'pending');
    expect(items[0].reason, 'ظرف طارئ');
    expect(items[1].isPending, isTrue);
    expect(items[1].status, 'pending');
  });

  test(
    'EarlyCheckoutRequestModel ignores attendance status in_progress and keeps request pending',
    () {
      final items = EarlyCheckoutRequestModel.listFromResponse(
        <String, dynamic>{
          'success': true,
          'data': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 99,
              'status': 'in_progress',
              'date': '2026-12-10',
              'check_in': '01:38 م',
              'employee': <String, dynamic>{
                'name': 'System Administrator',
                'employee_code': 'EMP-0000',
              },
              'early_checkout': <String, dynamic>{
                'status': 'pending',
                'reason': 'ظرف طارئ',
              },
            },
            <String, dynamic>{
              'id': 100,
              'status': 'in_progress',
              'date': '2026-12-10',
              'employee': <String, dynamic>{'name': 'Ali'},
            },
          ],
        },
        defaultStatus: 'pending',
      );

      expect(items, hasLength(2));
      expect(items[0].isPending, isTrue);
      expect(items[0].status, 'pending');
      expect(items[0].reason, 'ظرف طارئ');
      expect(items[1].isPending, isTrue);
      expect(items[1].status, 'pending');
    },
  );
}

class _TokenStorage extends TokenStorageService {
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
