import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serv5_hub/app.dart';
import 'package:serv5_hub/core/di/service_locator.dart';
import 'package:serv5_hub/core/navigation/app_routing.dart';
import 'package:serv5_hub/core/navigation/app_routes.dart';
import 'package:serv5_hub/core/network/api_service.dart';
import 'package:serv5_hub/core/network/auth_session_manager.dart';
import 'package:serv5_hub/core/network/tocken_storage_service.dart';
import 'package:serv5_hub/core/utils/shared_prefrences_helper.dart';
import 'package:serv5_hub/features/attendance/presentation/view/attendance_details_view.dart';
import 'package:serv5_hub/core/widgets/dropdowns/app_dropdown_menu.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('attendance details renders API-backed history', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await getIt.reset();
    AppRouter.resetRouter();
    addTearDown(() async {
      AppRouter.resetRouter();
      await getIt.reset();
    });
    SharedPreferences.setMockInitialValues(<String, Object>{});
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
    await sessionManager.persistAuthenticatedSession(
      accessToken: 'test-access-token',
    );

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
    apiService.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (RequestOptions options, RequestInterceptorHandler handler) {
          requests.add(options);
          if (!options.path.endsWith('attendance/history')) {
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
              data: <String, dynamic>{
                'success': true,
                'message': 'Attendance history.',
                'data': <String, dynamic>{
                  'summary': <String, dynamic>{
                    'total_days': 16,
                    'present_days': 14,
                    'late_days': 2,
                    'absent_days': 0,
                    'permission_days': 0,
                    'leave_days': 1,
                    'weekend_days': 4,
                    'total_work_hours': 85.3,
                  },
                  'records': <dynamic>[
                    <String, dynamic>{
                      'date': '2026-11-14',
                      'day_name': 'السبت',
                      'day_date_label': '14 November 2026',
                      'time_range': '08:00 - 17:00',
                      'duration_label': '9h',
                      'status': 'present',
                      'status_label': 'Present',
                      'status_color': '#1B7F5A',
                      'status_bg': '#E8F5EF',
                      'is_off': false,
                    },
                  ],
                },
              },
            ),
          );
        },
      ),
    );
    getIt.registerSingleton<ApiService>(apiService);
    registerAuthDependencies();
    ensureThemeDependencies(prefs: prefsHelper);
    ensureAttendanceDependencies();
    ensureHomeDependencies();
    AppRouter.router.go(AppRoutes.attendanceDetails);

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

    expect(find.text('Today’s attendance'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('bottom-navigation-0')),
      findsNothing,
    );
    expect(requests, isEmpty);

    await tester.tap(
      find.byKey(const ValueKey<String>('attendance-tab-History')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Past attendance'), findsOneWidget);
    expect(find.text('14 November 2026'), findsOneWidget);
    expect(find.text('08:00 - 17:00'), findsOneWidget);
    expect(find.text('Present'), findsWidgets);
    expect(
      find.byKey(const ValueKey<String>('attendance.stats.totalDays')),
      findsOneWidget,
    );
    expect(requests, hasLength(1));
    expect(requests.single.path, 'attendance/history');
    expect(requests.single.queryParameters['status'], isNull);

    await tester.tap(
      find.byKey(const ValueKey<String>('attendance-history-status-absent')),
    );
    await tester.pumpAndSettle();

    expect(requests, hasLength(2));
    expect(requests.last.path, 'attendance/history');
    expect(requests.last.queryParameters['status'], 'absent');

    tester.view.physicalSize = const Size(320, 640);
    await tester
        .element(find.byType(AttendanceDetailsView))
        .setLocale(const Locale('ar'));
    await tester.pumpAndSettle();
    expect(find.text('سجل الحضور السابق'), findsOneWidget);
    expect(
      tester
          .widget<Directionality>(
            find
                .descendant(
                  of: find.byType(AppDropdownMenu<String>),
                  matching: find.byType(Directionality),
                )
                .first,
          )
          .textDirection,
      TextDirection.rtl,
    );
    expect(tester.takeException(), isNull);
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
