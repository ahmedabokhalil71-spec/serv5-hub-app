import 'package:animated_theme_switcher_plus/animated_theme_switcher_plus.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart' as su;
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serv5_hub/core/network/auth_session_manager.dart';
import 'package:serv5_hub/core/network/tocken_storage_service.dart';
import 'package:serv5_hub/core/theming/app_theme.dart';
import 'package:serv5_hub/core/theming/app_theme_mode.dart';
import 'package:serv5_hub/core/theming/theme_change_coordinator.dart';
import 'package:serv5_hub/core/theming/theme_cubit.dart';
import 'package:serv5_hub/core/theming/theme_service.dart';
import 'package:serv5_hub/core/theming/top_down_theme_clipper.dart';
import 'package:serv5_hub/core/utils/constants/storage_keys.dart';
import 'package:serv5_hub/core/utils/shared_prefrences_helper.dart';
import 'package:serv5_hub/features/auth/domain/entities/auth_result.dart';
import 'package:serv5_hub/features/auth/domain/entities/current_user.dart';
import 'package:serv5_hub/features/auth/domain/repo/auth_repo.dart';
import 'package:serv5_hub/features/auth/domain/usecases/get_current_user_usecase.dart';
import 'package:serv5_hub/features/auth/domain/usecases/logout_usecase.dart';
import 'package:serv5_hub/features/auth/domain/usecases/sign_in_usecase.dart';
import 'package:serv5_hub/features/auth/presentation/manager/auth_cubit.dart';
import 'package:serv5_hub/features/profile/presentation/view/profile_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuthRepo implements AuthRepo {
  @override
  Future<AuthResult> signIn({
    required String identifier,
    required String password,
    required bool rememberMe,
  }) async => const AuthResult();

  @override
  Future<CurrentUser> getCurrentUser() async => throw UnimplementedError();

  @override
  Future<void> logout() async {}
}

class _FakeTokenStorage extends TokenStorageService {
  @override
  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
    String? accessExpiresAt,
    String? refreshExpiresAt,
  }) async {}

  @override
  Future<void> clearTokens() async {}
}

void main() {
  Future<(ThemeCubit, AuthCubit)> createCubits(AppThemeMode initialMode) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      StorageKeys.themeMode: initialMode.storageValue,
    });
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final SharedPrefsHelper prefs = SharedPrefsHelper(
      sharedPreferences: preferences,
    );
    final ThemeCubit themeCubit = ThemeCubit(ThemeService(prefs));
    final _FakeAuthRepo repo = _FakeAuthRepo();
    final AuthCubit authCubit = AuthCubit(
      signInUseCase: SignInUseCase(repo),
      getCurrentUserUseCase: GetCurrentUserUseCase(repo),
      logoutUseCase: LogoutUseCase(repo),
      sessionManager: AuthSessionManager(
        tokenStorage: _FakeTokenStorage(),
        prefsHelper: prefs,
      ),
    );
    return (themeCubit, authCubit);
  }

  Widget buildHarness(
    ThemeCubit themeCubit,
    AuthCubit authCubit,
    Brightness platform,
  ) => ScreenUtilPlusInit(
    designSize: const Size(390, 844),
    minTextAdapt: true,
    splitScreenMode: true,
    builder: (BuildContext context, Widget? child) => su.ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (BuildContext context, Widget? child) => EasyLocalization(
        supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
        path: 'assets/translations',
        fallbackLocale: const Locale('en'),
        startLocale: const Locale('en'),
        child: ThemeProvider(
          initTheme: AppTheme.themeFor(
            themeCubit.state,
            platform,
            const Locale('en'),
          ),
          duration: const Duration(milliseconds: 100),
          builder: (BuildContext context, ThemeData theme) =>
              ThemeSwitcher.switcher(
                clipper: const TopDownThemeClipper(),
                builder: (BuildContext context, ThemeSwitcherState switcher) =>
                    MaterialApp(
                      theme: theme,
                      home: ThemeSwitchingArea(
                        child: MultiBlocProvider(
                          providers: <BlocProvider<dynamic>>[
                            BlocProvider<ThemeCubit>.value(value: themeCubit),
                            BlocProvider<AuthCubit>.value(value: authCubit),
                          ],
                          child: BlocBuilder<ThemeCubit, AppThemeMode>(
                            builder:
                                (BuildContext context, AppThemeMode mode) =>
                                    ThemeChangeCoordinator(
                                      mode: mode,
                                      locale: const Locale('en'),
                                      child: const ProfileView(),
                                    ),
                          ),
                        ),
                      ),
                    ),
              ),
        ),
      ),
    ),
  );

  Future<void> assertSingleTap(
    WidgetTester tester, {
    required AppThemeMode initialMode,
    required Brightness platform,
    required IconData initialIcon,
    required IconData expectedIcon,
    required AppThemeMode expectedState,
  }) async {
    final (ThemeCubit themeCubit, AuthCubit authCubit) = await createCubits(
      initialMode,
    );
    addTearDown(themeCubit.close);
    addTearDown(authCubit.close);
    tester.binding.platformDispatcher.platformBrightnessTestValue = platform;
    addTearDown(() {
      tester.binding.platformDispatcher.platformBrightnessTestValue =
          Brightness.light;
    });
    await EasyLocalization.ensureInitialized();
    await tester.pumpWidget(buildHarness(themeCubit, authCubit, platform));
    await tester.pumpAndSettle();

    expect(themeCubit.state, initialMode);
    expect(find.byIcon(initialIcon), findsOneWidget);

    await tester.tap(find.byIcon(initialIcon));
    await tester.pump();
    final AppThemeMode stateAfterOnePump = themeCubit.state;
    final bool iconUpdatedAfterOnePump = find
        .byIcon(expectedIcon)
        .evaluate()
        .isNotEmpty;
    await tester.pumpAndSettle();

    expect(stateAfterOnePump, expectedState);
    expect(iconUpdatedAfterOnePump, isTrue);
  }

  testWidgets('light mode shows light icon and updates on first tap', (
    WidgetTester tester,
  ) async {
    await assertSingleTap(
      tester,
      initialMode: AppThemeMode.light,
      platform: Brightness.light,
      initialIcon: Icons.light_mode_rounded,
      expectedIcon: Icons.dark_mode_rounded,
      expectedState: AppThemeMode.dark,
    );
  });

  testWidgets('dark mode shows dark icon and updates on first tap', (
    WidgetTester tester,
  ) async {
    await assertSingleTap(
      tester,
      initialMode: AppThemeMode.dark,
      platform: Brightness.light,
      initialIcon: Icons.dark_mode_rounded,
      expectedIcon: Icons.light_mode_rounded,
      expectedState: AppThemeMode.light,
    );
  });

  testWidgets('system mode with light device shows light icon on first tap', (
    WidgetTester tester,
  ) async {
    await assertSingleTap(
      tester,
      initialMode: AppThemeMode.system,
      platform: Brightness.light,
      initialIcon: Icons.light_mode_rounded,
      expectedIcon: Icons.dark_mode_rounded,
      expectedState: AppThemeMode.dark,
    );
  });

  testWidgets('system mode with dark device shows dark icon on first tap', (
    WidgetTester tester,
  ) async {
    await assertSingleTap(
      tester,
      initialMode: AppThemeMode.system,
      platform: Brightness.dark,
      initialIcon: Icons.dark_mode_rounded,
      expectedIcon: Icons.light_mode_rounded,
      expectedState: AppThemeMode.light,
    );
  });
}
