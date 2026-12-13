import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serv5_hub/core/theming/app_theme.dart';
import 'package:serv5_hub/features/home/presentation/view/widgets/admin_attendance_section.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestAssetLoader extends AssetLoader {
  const _TestAssetLoader();

  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async =>
      <String, dynamic>{
        'home': <String, dynamic>{
          'adminTools': <String, dynamic>{
            'title': 'Attendance management',
            'overviewSubtitle':
                'Track daily attendance, delays & export reports',
            'absencesSubtitle': 'View absent employees by date',
            'earlyCheckoutSubtitle':
                'Review and approve early check-out requests',
          },
        },
        'attendance': <String, dynamic>{
          'overview': <String, dynamic>{
            'title': 'Company attendance overview',
          },
          'absences': <String, dynamic>{'entry': 'Employee absences'},
          'earlyCheckout': <String, dynamic>{
            'requestsEntry': 'Early check-out requests',
          },
        },
      };
}

void main() {
  Widget buildTestApp({
    required String? role,
    VoidCallback? onOpenOverview,
    VoidCallback? onOpenAbsences,
    VoidCallback? onOpenEarlyCheckoutRequests,
  }) {
    return EasyLocalization(
      supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
      path: 'assets/translations',
      assetLoader: const _TestAssetLoader(),
      fallbackLocale: const Locale('en'),
      startLocale: const Locale('en'),
      child: Builder(
        builder: (BuildContext context) => ScreenUtilPlusInit(
          designSize: const Size(390, 844),
          minTextAdapt: true,
          splitScreenMode: true,
          builder: (BuildContext context, Widget? child) => MaterialApp(
            locale: context.locale,
            supportedLocales: context.supportedLocales,
            localizationsDelegates: context.localizationDelegates,
            theme: AppTheme.lightForLocale(context.locale),
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: AdminAttendanceSection(
                  role: role,
                  onOpenOverview: onOpenOverview ?? () {},
                  onOpenAbsences: onOpenAbsences ?? () {},
                  onOpenEarlyCheckoutRequests:
                      onOpenEarlyCheckoutRequests ?? () {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> pumpSection(
    WidgetTester tester, {
    required String? role,
    VoidCallback? onOpenOverview,
    VoidCallback? onOpenAbsences,
    VoidCallback? onOpenEarlyCheckoutRequests,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
    await tester.pumpWidget(
      buildTestApp(
        role: role,
        onOpenOverview: onOpenOverview,
        onOpenAbsences: onOpenAbsences,
        onOpenEarlyCheckoutRequests: onOpenEarlyCheckoutRequests,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('hides admin section for employee and null roles', (
    WidgetTester tester,
  ) async {
    await pumpSection(tester, role: 'employee');

    expect(
      find.byKey(const ValueKey<String>('home-admin-attendance-section')),
      findsNothing,
    );

    await pumpSection(tester, role: null);

    expect(
      find.byKey(const ValueKey<String>('home-admin-attendance-section')),
      findsNothing,
    );
  });

  testWidgets('shows overview and absences for admin role', (
    WidgetTester tester,
  ) async {
    int overviewTaps = 0;
    int absencesTaps = 0;

    await pumpSection(
      tester,
      role: 'admin',
      onOpenOverview: () => overviewTaps++,
      onOpenAbsences: () => absencesTaps++,
    );

    expect(
      find.byKey(const ValueKey<String>('home-admin-attendance-section')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('home-admin-overview-tile')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('home-admin-absences-tile')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('home-admin-early-checkout-tile')),
      findsNothing,
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('home-admin-overview-tile')),
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('home-admin-absences-tile')),
    );

    expect(overviewTaps, 1);
    expect(absencesTaps, 1);
  });

  testWidgets('shows all three entries for super_admin role', (
    WidgetTester tester,
  ) async {
    int earlyCheckoutTaps = 0;

    await pumpSection(
      tester,
      role: 'super_admin',
      onOpenEarlyCheckoutRequests: () => earlyCheckoutTaps++,
    );

    expect(
      find.byKey(const ValueKey<String>('home-admin-overview-tile')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('home-admin-absences-tile')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('home-admin-early-checkout-tile')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('home-admin-early-checkout-tile')),
    );
    expect(earlyCheckoutTaps, 1);
  });
}
