import 'package:animated_theme_switcher_plus/animated_theme_switcher_plus.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart' as su;
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import 'core/di/service_locator.dart';
import 'core/navigation/app_routing.dart';
import 'core/theming/app_theme.dart';
import 'core/theming/app_theme_mode.dart';
import 'core/theming/circular_theme_clipper.dart';
import 'core/theming/theme_change_coordinator.dart';
import 'core/theming/theme_cubit.dart';
import 'core/theming/theme_reveal_area.dart';

/// Root application widget that configures theme, localization,
/// responsive sizing, and named-route navigation.
class Serv5HubApp extends StatelessWidget {
  const Serv5HubApp({super.key});

  static const Duration themeTransitionDuration = Duration(milliseconds: 400);

  @override
  Widget build(BuildContext context) {
    final ThemeCubit themeCubit = getIt<ThemeCubit>();
    final Locale locale = context.locale;

    return ScreenUtilPlusInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (BuildContext context, Widget? child) => su.ScreenUtilInit(
        designSize: const Size(390, 844),
        minTextAdapt: true,
        splitScreenMode: true,
        builder: (BuildContext context, Widget? child) =>
            BlocProvider<ThemeCubit>.value(
              value: themeCubit,
              child: BlocBuilder<ThemeCubit, AppThemeMode>(
                builder: (BuildContext context, AppThemeMode mode) {
                  final Brightness platformBrightness = WidgetsBinding
                      .instance
                      .platformDispatcher
                      .platformBrightness;

                  return ThemeProvider(
                    initTheme: AppTheme.themeFor(
                      mode,
                      platformBrightness,
                      locale,
                    ),
                    duration: themeTransitionDuration,
                    builder: (BuildContext context, ThemeData animatedTheme) {
                      final bool isDark =
                          animatedTheme.brightness == Brightness.dark;

                      final SystemUiOverlayStyle systemUiStyle =
                          SystemUiOverlayStyle(
                            statusBarColor: Colors.transparent,
                            statusBarIconBrightness: isDark
                                ? Brightness.light
                                : Brightness.dark,
                            statusBarBrightness: isDark
                                ? Brightness.dark
                                : Brightness.light,
                            systemNavigationBarColor:
                                animatedTheme.scaffoldBackgroundColor,
                            systemNavigationBarIconBrightness: isDark
                                ? Brightness.light
                                : Brightness.dark,
                            systemNavigationBarDividerColor:
                                animatedTheme.scaffoldBackgroundColor,
                            systemNavigationBarContrastEnforced: false,
                          );

                      return AnnotatedRegion<SystemUiOverlayStyle>(
                        value: systemUiStyle,
                        child: ThemeSwitcher.switcher(
                          clipper: CircularThemeClipper(
                            curve: Curves.easeInOutCubic,
                          ),
                          builder:
                              (
                                BuildContext context,
                                ThemeSwitcherState switcher,
                              ) {
                                return MaterialApp.router(
                                  title: 'appTitle'.trExists()
                                      ? 'appTitle'.tr()
                                      : 'Serv5 Hub',
                                  debugShowCheckedModeBanner: false,
                                  theme: animatedTheme,
                                  locale: context.locale,
                                  supportedLocales: context.supportedLocales,
                                  localizationsDelegates:
                                      context.localizationDelegates,
                                  routerConfig: AppRouter.router,
                                  builder:
                                      (BuildContext context, Widget? child) {
                                        return ThemeChangeCoordinator(
                                          mode: mode,
                                          locale: locale,
                                          resolveTransitionOffset:
                                              themeCubit.takeTransitionOffset,
                                          child: ThemeRevealArea(
                                            child: RepaintBoundary(
                                              child:
                                                  child ??
                                                  const SizedBox.shrink(),
                                            ),
                                          ),
                                        );
                                      },
                                );
                              },
                        ),
                      );
                    },
                  );
                },
              ),
            ),
      ),
    );
  }
}

typedef App = Serv5HubApp;
