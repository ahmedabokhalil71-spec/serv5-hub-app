import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart' as su;
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:serv5_hub/core/navigation/app_routes.dart';
import 'package:serv5_hub/core/network/auth_session_manager.dart';
import 'package:serv5_hub/core/network/tocken_storage_service.dart';
import 'package:serv5_hub/core/theming/app_theme.dart';
import 'package:serv5_hub/core/theming/app_theme_mode.dart';
import 'package:serv5_hub/core/theming/theme_cubit.dart';
import 'package:serv5_hub/core/theming/theme_service.dart';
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

class _LogoutRepo implements AuthRepo {
  @override
  Future<AuthResult> signIn({
    required String identifier,
    required String password,
    required bool rememberMe,
  }) async => const AuthResult();

  @override
  Future<CurrentUser> getCurrentUser() async =>
      throw UnimplementedError('Profile loading is not used in this test.');

  @override
  Future<void> logout() async {}
}

class _EmptyTokenStorage extends TokenStorageService {
  @override
  Future<void> clearTokens() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('profile navigates to login after local logout', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final SharedPrefsHelper prefs = SharedPrefsHelper(
      sharedPreferences: preferences,
    );
    final ThemeCubit themeCubit = ThemeCubit(ThemeService(prefs));
    final _LogoutRepo repository = _LogoutRepo();
    final AuthCubit authCubit = AuthCubit(
      signInUseCase: SignInUseCase(repository),
      getCurrentUserUseCase: GetCurrentUserUseCase(repository),
      logoutUseCase: LogoutUseCase(repository),
      sessionManager: AuthSessionManager(
        tokenStorage: _EmptyTokenStorage(),
        prefsHelper: prefs,
      ),
    );
    addTearDown(themeCubit.close);
    addTearDown(authCubit.close);

    final GoRouter router = GoRouter(
      initialLocation: AppRoutes.profile,
      routes: <RouteBase>[
        GoRoute(
          path: AppRoutes.profile,
          builder: (context, state) => MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<ThemeCubit>.value(value: themeCubit),
              BlocProvider<AuthCubit>.value(value: authCubit),
            ],
            child: const ProfileView(),
          ),
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (context, state) => const Scaffold(body: Text('Login page')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ScreenUtilPlusInit(
        designSize: const Size(390, 844),
        minTextAdapt: true,
        splitScreenMode: true,
        builder: (context, child) => su.ScreenUtilInit(
          designSize: const Size(390, 844),
          minTextAdapt: true,
          splitScreenMode: true,
          builder: (context, child) => EasyLocalization(
            supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
            path: 'assets/translations',
            fallbackLocale: const Locale('en'),
            startLocale: const Locale('en'),
            child: Builder(
              builder: (context) => MaterialApp.router(
                theme: AppTheme.themeFor(
                  AppThemeMode.light,
                  Brightness.light,
                  const Locale('en'),
                ),
                locale: context.locale,
                supportedLocales: context.supportedLocales,
                localizationsDelegates: context.localizationDelegates,
                routerConfig: router,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Logout'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Logout'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(find.text('Login page'), findsOneWidget);
  });
}
