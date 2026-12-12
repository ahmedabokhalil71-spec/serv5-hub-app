import 'package:easy_localization/easy_localization.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serv5_hub/app.dart';
import 'package:serv5_hub/core/di/service_locator.dart';
import 'package:serv5_hub/core/navigation/app_routing.dart';
import 'package:serv5_hub/core/network/api_service.dart';
import 'package:serv5_hub/core/network/auth_session_manager.dart';
import 'package:serv5_hub/core/network/tocken_storage_service.dart';
import 'package:serv5_hub/core/utils/shared_prefrences_helper.dart';
import 'package:serv5_hub/features/attendance/data/datasource/attendance_device_service.dart';
import 'package:serv5_hub/features/attendance/data/models/check_in_request_model.dart';
import 'package:serv5_hub/features/attendance/presentation/manager/check_in_cubit.dart';
import 'package:serv5_hub/features/auth/presentation/view/login_view.dart';
import 'package:serv5_hub/features/home/presentation/view/home_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('App login and home flows work', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues(<String, Object>{});
    await getIt.reset();
    AppRouter.resetRouter();
    addTearDown(() async {
      AppRouter.resetRouter();
      await getIt.reset();
    });
    await EasyLocalization.ensureInitialized();
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final SharedPrefsHelper prefsHelper = SharedPrefsHelper(
      sharedPreferences: preferences,
    );
    final _TestTokenStorageService tokenStorage = _TestTokenStorageService();
    getIt.registerSingleton<TokenStorageService>(tokenStorage);
    final AuthSessionManager sessionManager = AuthSessionManager(
      tokenStorage: tokenStorage,
      prefsHelper: prefsHelper,
    );
    getIt.registerSingleton<AuthSessionManager>(sessionManager);
    final ApiService apiService = await ApiService.create(
      prefsHelper,
      tokenStorageService: tokenStorage,
      sessionManager: sessionManager,
      customDio: Dio(
        BaseOptions(baseUrl: 'https://hub.serv5group.com/api/v1/'),
      ),
      enableLogger: false,
    );
    final List<RequestOptions> requests = <RequestOptions>[];
    bool hasCheckedIn = false;
    bool hasCheckedOut = false;
    bool canCheckOut = false;
    apiService.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (RequestOptions options, RequestInterceptorHandler handler) {
          requests.add(options);
          final Map<String, dynamic> responseData;
          if (options.path.endsWith('auth/me')) {
            responseData = <String, dynamic>{
              'success': true,
              'message': 'Authenticated user.',
              'data': <String, dynamic>{
                'user': <String, dynamic>{
                  'id': 42,
                  'employee_id': 'EMP-42',
                  'email': 'ali@serv5.com',
                  'name': 'Ali Mohamed',
                  'role': 'employee',
                  'is_active': true,
                },
                'profile': <String, dynamic>{
                  'phone': '+966500000000',
                  'is_device_bound': false,
                },
              },
            };
          } else if (options.path.endsWith('attendance/today')) {
            responseData = <String, dynamic>{
              'success': true,
              'message': 'Attendance status.',
              'data': hasCheckedIn
                  ? _attendanceData(
                      checkedOut: hasCheckedOut,
                      canCheckOut: canCheckOut,
                    )
                  : <String, dynamic>{},
            };
          } else if (options.path.endsWith('attendance/check-in')) {
            hasCheckedIn = true;
            responseData = _attendanceResponse(
              message: 'Attendance recorded successfully.',
              checkedOut: false,
              canCheckOut: canCheckOut,
            );
          } else if (options.path.endsWith('attendance/check-out')) {
            hasCheckedOut = true;
            responseData = _attendanceResponse(
              message: 'Attendance checked out successfully.',
              checkedOut: true,
            );
          } else {
            handler.reject(
              DioException(
                requestOptions: options,
                message: 'Unexpected test request: ${options.path}',
              ),
            );
            return;
          }
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              statusCode: 200,
              data: responseData,
            ),
          );
        },
      ),
    );
    getIt.registerSingleton<ApiService>(apiService);
    final _FakeAttendanceDeviceService deviceService =
        _FakeAttendanceDeviceService();
    getIt.registerSingleton<AttendanceDeviceService>(deviceService);
    registerAuthDependencies();
    ensureThemeDependencies(prefs: prefsHelper);
    ensureAttendanceDependencies();
    ensureHomeDependencies();
    ensureLegacyWebsiteDependencies();
    ensureRequestsDependencies();

    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
        path: 'assets/translations',
        fallbackLocale: const Locale('en'),
        startLocale: const Locale('en'),
        child: const Serv5HubApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LoginView), findsOneWidget);
    expect(find.byType(Scaffold), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);

    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pump();
    expect(
      find.text('Enter your email or employee ID and password.'),
      findsOneWidget,
    );
    ScaffoldMessenger.of(tester.element(find.byType(LoginView)))
        .clearSnackBars();

    await sessionManager.persistAuthenticatedSession(
      accessToken: 'test-access-token',
      userRole: 'employee',
    );
    AppRouter.router.go('/home');
    await tester.pumpAndSettle();

    expect(find.textContaining('\nAli'), findsOneWidget);
    expect(find.textContaining('\nServ5'), findsNothing);
    expect(find.text('Not checked in'), findsOneWidget);
    expect(
      requests.where((RequestOptions request) => request.path == 'auth/me'),
      hasLength(1),
    );
    final List<RequestOptions> attendanceRequests = requests
        .where(
          (RequestOptions request) => request.path.startsWith('attendance/'),
        )
        .toList();
    expect(attendanceRequests, hasLength(1));
    expect(attendanceRequests.single.method, 'GET');
    expect(attendanceRequests.single.path, 'attendance/today');
    expect(attendanceRequests.single.queryParameters, isEmpty);

    final Finder attendanceAction = find.byKey(
      const ValueKey<String>('attendance-action'),
    );
    await tester.ensureVisible(attendanceAction);
    await tester.tap(attendanceAction);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Working now'), findsOneWidget);
    expect(
      find.descendant(of: attendanceAction, matching: find.text('Check Out')),
      findsOneWidget,
    );
    expect(
      tester.widget<ElevatedButton>(attendanceAction).onPressed,
      isNotNull,
    );
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Attendance recorded successfully.'), findsOneWidget);
    expect(find.text('Late'), findsOneWidget);
    expect(find.text('Cairo Main Branch · CAI-01'), findsOneWidget);
    expect(find.text('12 minutes'), findsOneWidget);
    expect(find.text('178798.64 m'), findsOneWidget);
    expect(
      find.text(
        'Branch coordinates are missing on the server. Please ask the backend team to review the branch location settings.',
      ),
      findsOneWidget,
    );
    final List<RequestOptions> afterCheckInRequests = requests
        .where(
          (RequestOptions request) => request.path.startsWith('attendance/'),
        )
        .toList();
    expect(afterCheckInRequests, hasLength(3));
    expect(afterCheckInRequests[1].method, 'POST');
    expect(afterCheckInRequests[1].path, 'attendance/check-in');
    expect(afterCheckInRequests[2].method, 'GET');
    expect(afterCheckInRequests[2].path, 'attendance/today');
    expect(afterCheckInRequests[2].queryParameters, isEmpty);
    expect(
      afterCheckInRequests[1].headers['Authorization'],
      'Bearer test-access-token',
    );
    expect(afterCheckInRequests[1].data, <String, dynamic>{
      'device_id': 'test-device-id',
      'latitude': 30.04442,
      'longitude': 31.235712,
      'wifi_ssid': 'Serv5_HQ_Office',
      'wifi_bssid': '00:14:22:01:23:45',
    });

    await tester.tap(attendanceAction);
    await tester.pumpAndSettle();
    expect(find.text('You can check out in 2h 30m.'), findsOneWidget);
    expect(
      requests.where(
        (RequestOptions request) => request.path.startsWith('attendance/'),
      ),
      hasLength(3),
    );
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    canCheckOut = true;
    await tester
        .element(find.byType(HomeView))
        .read<CheckInCubit>()
        .loadTodayAttendance();
    await tester.pumpAndSettle();
    expect(
      requests.where(
        (RequestOptions request) => request.path.startsWith('attendance/'),
      ),
      hasLength(4),
    );

    await tester.tap(attendanceAction);
    await tester.pumpAndSettle();
    expect(find.text('You can check out now.'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Check Out'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final List<RequestOptions> afterCheckOutRequests = requests
        .where(
          (RequestOptions request) => request.path.startsWith('attendance/'),
        )
        .toList();
    expect(afterCheckOutRequests, hasLength(6));
    expect(afterCheckOutRequests[4].path, 'attendance/check-out');
    expect(afterCheckOutRequests[4].data, <String, dynamic>{
      'device_id': 'test-device-id',
      'latitude': 31.04442,
      'longitude': 32.235712,
      'wifi_ssid': 'Serv5_HQ_Office',
      'wifi_bssid': '00:14:22:01:23:45',
    });
    expect(afterCheckOutRequests[5].method, 'GET');
    expect(afterCheckOutRequests[5].path, 'attendance/today');
    expect(afterCheckOutRequests[5].queryParameters, isEmpty);
    expect(
      find.byKey(const ValueKey<String>('attendance-action')),
      findsNothing,
    );
    expect(find.text('Checked out'), findsOneWidget);
    expect(find.text('Attendance checked out successfully.'), findsOneWidget);

    final Finder attendanceDetailsEntry = find.byKey(
      const ValueKey<String>('attendance-details-entry'),
    );
    await tester.ensureVisible(attendanceDetailsEntry);
    await tester.tap(attendanceDetailsEntry);
    await tester.pumpAndSettle();
    expect(find.text('Details'), findsOneWidget);
    expect(find.text('Verified'), findsOneWidget);
    expect(find.text('Checked in'), findsOneWidget);
    expect(find.text('Checked out'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey<String>('attendance-back')));
    await tester.pumpAndSettle();
    expect(find.textContaining('\nAli'), findsOneWidget);

    AppRouter.router.go('/login');
    await tester.pumpAndSettle();
    AppRouter.router.go('/home');
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('attendance-action')),
      findsNothing,
    );
    expect(find.text('Checked out'), findsOneWidget);
    expect(
      requests.where(
        (RequestOptions request) => request.path == 'attendance/today',
      ),
      hasLength(5),
    );
  });
}

class _TestTokenStorageService extends TokenStorageService {
  @override
  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
    String? accessExpiresAt,
    String? refreshExpiresAt,
  }) async {}

  @override
  Future<void> clearTokens() async {}

  @override
  Future<String?> getAccessToken() async => 'test-access-token';

  @override
  Future<bool> isAccessTokenExpired({
    Duration clockSkew = const Duration(seconds: 15),
  }) async => false;

  @override
  Future<String?> getVisitorToken() async => null;
}

class _FakeAttendanceDeviceService implements AttendanceDeviceService {
  int _requestCount = 0;

  @override
  Future<CheckInRequestModel> createRequest() async {
    _requestCount++;
    return CheckInRequestModel(
      deviceId: 'test-device-id',
      latitude: _requestCount == 1 ? 30.04442 : 31.04442,
      longitude: _requestCount == 1 ? 31.235712 : 32.235712,
      wifiSsid: 'Serv5_HQ_Office',
      wifiBssid: '00:14:22:01:23:45',
    );
  }
}

Map<String, dynamic> _attendanceResponse({
  required String message,
  required bool checkedOut,
  bool? canCheckOut,
}) => <String, dynamic>{
  'success': true,
  'message': message,
  'data': _attendanceData(checkedOut: checkedOut, canCheckOut: canCheckOut),
};

Map<String, dynamic> _attendanceData({
  required bool checkedOut,
  bool? canCheckOut,
}) => <String, dynamic>{
  'uuid': 'c79fbe54-954a-44fe-932d-304a434c44a2',
  'date': '2026-11-15',
  'check_in_time': '2026-11-15T09:12:00+02:00',
  'check_out_time': checkedOut ? '2026-11-15T17:00:00+02:00' : null,
  'status': 'late',
  'status_label': 'Late',
  'delay_minutes': 12,
  'check_in_location': <String, dynamic>{
    'latitude': 30.04442,
    'longitude': 31.235712,
  },
  'check_out_location': checkedOut
      ? <String, dynamic>{'latitude': 30.04442, 'longitude': 31.235712}
      : null,
  'check_in_distance_meters': 178798.64,
  'check_out_distance_meters': checkedOut ? 178798.64 : null,
  'branch': <String, dynamic>{
    'name': 'Cairo Main Branch',
    'code': 'CAI-01',
    'lat': null,
    'lng': null,
    'radius_meters': 200,
  },
  'created_at': null,
  'updated_at': null,
  if (canCheckOut case final bool value) 'can_check_out': value,
  if (!checkedOut && canCheckOut == false)
    'checkout_reason': 'minimum_work_duration_not_completed',
  if (!checkedOut && canCheckOut == false) 'remaining_seconds': 9000,
};
