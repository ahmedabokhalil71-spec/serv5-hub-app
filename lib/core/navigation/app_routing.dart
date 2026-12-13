import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:serv5_hub/core/di/service_locator.dart';
import 'package:serv5_hub/core/navigation/app_extra_codec.dart';
import 'package:serv5_hub/core/navigation/app_routes.dart';
import 'package:serv5_hub/core/network/auth_session_manager.dart';
import 'package:serv5_hub/features/auth/presentation/manager/auth_cubit.dart';
import 'package:serv5_hub/features/auth/presentation/manager/auth_state.dart';
import 'package:serv5_hub/features/auth/presentation/view/login_view.dart';
import 'package:serv5_hub/features/auth/presentation/view/session_check_view.dart';
import 'package:serv5_hub/features/auth/presentation/view/splash_view.dart';
import 'package:serv5_hub/features/notifications/presentation/view/notifications_view.dart';
import 'package:serv5_hub/features/profile/presentation/view/employment_details_view.dart';
import 'package:serv5_hub/features/profile/presentation/view/legal_detail_view.dart';
import 'package:serv5_hub/features/profile/presentation/view/personal_information_view.dart';
import 'package:serv5_hub/features/profile/presentation/view/profile_view.dart';
import 'package:serv5_hub/features/profile/presentation/view/settings_view.dart';
import 'package:serv5_hub/features/home/presentation/view/widgets/home_bottom_navigation.dart';
import 'package:serv5_hub/features/attendance/presentation/manager/attendance_details_cubit.dart';
import 'package:serv5_hub/features/attendance/presentation/manager/attendance_details_state.dart';
import 'package:serv5_hub/features/attendance/presentation/manager/check_in_cubit.dart';
import 'package:serv5_hub/features/home/presentation/manager/home_cubit.dart';
import 'package:serv5_hub/features/attendance/presentation/view/attendance_details_view.dart';
import 'package:serv5_hub/features/attendance/presentation/view/absences_view.dart';
import 'package:serv5_hub/features/attendance/presentation/view/attendance_overview_view.dart';
import 'package:serv5_hub/features/attendance/presentation/view/early_checkout_requests_view.dart';
import 'package:serv5_hub/features/attendance/presentation/manager/absences_cubit.dart';
import 'package:serv5_hub/features/attendance/presentation/manager/attendance_overview_cubit.dart';
import 'package:serv5_hub/features/attendance/presentation/manager/early_checkout_requests_cubit.dart';
import 'package:serv5_hub/features/home/presentation/view/home_view.dart';
import 'package:serv5_hub/features/legacy_website/presentation/manager/legacy_website_cubit.dart';
import 'package:serv5_hub/features/legacy_website/presentation/view/legacy_website_view.dart';
import 'package:serv5_hub/features/requests/presentation/view/requests_screen.dart';
import 'package:serv5_hub/features/tasks/presentation/view/tasks_view.dart';
import 'package:serv5_hub/features/tasks/presentation/view/task_details_view.dart';
import 'package:serv5_hub/core/theming/app_colors_extension.dart';

/// Tracks active [Route]s on the root [Navigator] so widgets outside the
/// navigator context can be notified of declarative [GoRouter] transitions and
/// imperative [Navigator] pushes/pops.
class AppRouteObserver extends NavigatorObserver {
  final ValueNotifier<int> changeNotifier = ValueNotifier<int>(0);
  final List<Route<dynamic>> _routes = <Route<dynamic>>[];

  Route<dynamic>? get topPageRoute {
    _routes.removeWhere((Route<dynamic> r) => r.navigator == null);
    for (int i = _routes.length - 1; i >= 0; i--) {
      if (_routes[i] is PageRoute<dynamic>) {
        return _routes[i];
      }
    }
    return _routes.isNotEmpty ? _routes.last : null;
  }

  void reset() {
    _routes.clear();
  }

  void _notify() {
    changeNotifier.value++;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.add(route);
    _notify();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
    _notify();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
    _notify();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final int index = oldRoute != null ? _routes.indexOf(oldRoute) : -1;
    if (index >= 0 && newRoute != null) {
      _routes[index] = newRoute;
    } else {
      if (oldRoute != null) {
        _routes.remove(oldRoute);
      }
      if (newRoute != null) {
        _routes.add(newRoute);
      }
    }
    _notify();
  }
}

/// Centralized router configuration utilizing [GoRouter].
abstract class AppRouter {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'rootNavigator');

  static final AppRouteObserver routeObserver = AppRouteObserver();

  static GoRouter _router = createRouter();

  static GoRouter get router => _router;

  /// Rebuilds the shared [router] instance so tests can bind a fresh
  /// [AuthSessionManager] after resetting [getIt].
  static void resetRouter() {
    _router.dispose();
    routeObserver.reset();
    _router = createRouter();
  }

  static String? evaluateRedirect({
    required String matchedLocation,
    AuthSessionManager? sessionManager,
    Widget? initialWidget,
  }) {
    if (initialWidget != null && matchedLocation == AppRoutes.initialRoute) {
      return null;
    }

    final AuthSessionManager? manager =
        sessionManager ??
        (getIt.isRegistered<AuthSessionManager>()
            ? getIt<AuthSessionManager>()
            : null);

    if (manager == null) {
      return null;
    }

    if (manager.isRefreshing) {
      return null;
    }

    const Set<String> publicRoutes = <String>{
      AppRoutes.splash,
      AppRoutes.sessionCheck,
      AppRoutes.login,
    };
    if (!manager.isAuthenticated && !publicRoutes.contains(matchedLocation)) {
      return AppRoutes.login;
    }
    if (matchedLocation == AppRoutes.absences &&
        manager.isAuthenticated &&
        !AuthSessionManager.isAdminRole(manager.userRole)) {
      return AppRoutes.home;
    }
    if (matchedLocation == AppRoutes.attendanceOverview &&
        manager.isAuthenticated &&
        !AuthSessionManager.isAdminRole(manager.userRole)) {
      return AppRoutes.home;
    }
    if (matchedLocation == AppRoutes.earlyCheckoutRequests &&
        manager.isAuthenticated &&
        !AuthSessionManager.isSuperAdminRole(manager.userRole)) {
      return AppRoutes.home;
    }

    return null;
  }

  static const Duration routeTransitionDuration = Duration(milliseconds: 260);
  static const Duration routeReverseTransitionDuration = Duration(
    milliseconds: 220,
  );

  static const AnimationStyle bottomSheetAnimationStyle = AnimationStyle(
    duration: routeTransitionDuration,
    reverseDuration: routeReverseTransitionDuration,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  static CustomTransitionPage<T> buildSmoothTransitionPage<T>({
    required GoRouterState state,
    required Widget child,
  }) {
    return CustomTransitionPage<T>(
      key: state.pageKey,
      name: state.name ?? state.matchedLocation,
      arguments: state.extra,
      transitionDuration: routeTransitionDuration,
      reverseTransitionDuration: routeReverseTransitionDuration,
      child: child,
      transitionsBuilder:
          (
            BuildContext context,
            Animation<double> animation,
            Animation<double> secondaryAnimation,
            Widget child,
          ) {
            final Animation<double> fadeAnimation = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );
            final Animation<Offset> slideAnimation = Tween<Offset>(
              begin: const Offset(0.03, 0.015),
              end: Offset.zero,
            ).animate(fadeAnimation);
            return FadeTransition(
              opacity: fadeAnimation,
              child: SlideTransition(position: slideAnimation, child: child),
            );
          },
    );
  }

  static NoTransitionPage<T> buildNoTransitionPage<T>({
    required GoRouterState state,
    required Widget child,
  }) {
    return NoTransitionPage<T>(
      key: state.pageKey,
      name: state.name ?? state.matchedLocation,
      arguments: state.extra,
      child: child,
    );
  }

  static GoRouter createRouter({
    Widget? initialWidget,
    AuthSessionManager? sessionManager,
  }) {
    final AuthSessionManager? resolvedSessionManager =
        sessionManager ??
        (getIt.isRegistered<AuthSessionManager>()
            ? getIt<AuthSessionManager>()
            : null);

    return GoRouter(
      navigatorKey: initialWidget == null
          ? navigatorKey
          : GlobalKey<NavigatorState>(),
      initialLocation: AppRoutes.initialRoute,
      debugLogDiagnostics: kDebugMode,
      observers: <NavigatorObserver>[routeObserver],
      refreshListenable: resolvedSessionManager,
      extraCodec: const AppExtraCodec(),
      redirect: (BuildContext context, GoRouterState state) => evaluateRedirect(
        matchedLocation: state.matchedLocation,
        sessionManager: resolvedSessionManager,
        initialWidget: initialWidget,
      ),
      routes: <RouteBase>[
        GoRoute(
          path: AppRoutes.splash,
          builder: (BuildContext context, GoRouterState state) =>
              const SplashView(),
        ),
        GoRoute(
          path: AppRoutes.sessionCheck,
          builder: (BuildContext context, GoRouterState state) =>
              getIt.isRegistered<AuthCubit>()
              ? BlocProvider<AuthCubit>(
                  create: (_) => getIt<AuthCubit>(),
                  child: const SessionCheckView(),
                )
              : const SessionCheckView(),
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (BuildContext context, GoRouterState state) {
            final Map<Object?, Object?>? extra = state.extra is Map
                ? (state.extra! as Map).cast<Object?, Object?>()
                : null;
            final bool expiredFromSession =
                resolvedSessionManager?.sessionExpired ?? false;
            if (expiredFromSession) {
              resolvedSessionManager?.acknowledgeSessionExpired();
            }
            return BlocProvider<AuthCubit>(
              create: (_) => getIt<AuthCubit>(),
              child: LoginView(
                showSessionExpired:
                    extra?['sessionExpired'] == true || expiredFromSession,
              ),
            );
          },
        ),
        StatefulShellRoute.indexedStack(
          builder:
              (
                BuildContext context,
                GoRouterState state,
                StatefulNavigationShell navigationShell,
              ) {
                final int selectedIndex = navigationShell.currentIndex;
                return PopScope<Object?>(
                  canPop: selectedIndex == 0,
                  onPopInvokedWithResult: (bool didPop, Object? result) {
                    if (!didPop && navigationShell.currentIndex != 0) {
                      navigationShell.goBranch(0);
                    }
                  },
                  child: Scaffold(
                    // Fix: Keep the active shell branch visible.
                    body: navigationShell,
                    bottomNavigationBar: HomeBottomNavigation(
                      selectedIndex: selectedIndex,
                      colors: context.colors,
                      onSelected: (int index) {
                        navigationShell.goBranch(
                          index,
                          initialLocation: index == selectedIndex,
                        );
                      },
                    ),
                  ),
                );
              },
          branches: <StatefulShellBranch>[
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: AppRoutes.home,
                  name: AppRoutes.homeName,
                  builder: (BuildContext context, GoRouterState state) {
                    final AuthSessionManager? currentSession =
                        resolvedSessionManager ??
                        (getIt.isRegistered<AuthSessionManager>()
                            ? getIt<AuthSessionManager>()
                            : null);
                    final String? initialRole =
                        currentSession?.isAuthenticated == true
                        ? currentSession?.userRole
                        : null;
                    return MultiBlocProvider(
                      providers: <BlocProvider<dynamic>>[
                        BlocProvider<HomeCubit>(
                          create: (_) =>
                              getIt<HomeCubit>()..setUserRole(initialRole),
                        ),
                        BlocProvider<AuthCubit>(
                          create: (_) => getIt<AuthCubit>()
                            ..loadCurrentUser(
                              forceRefresh: true,
                              useCachedUser: true,
                            ),
                        ),
                        BlocProvider<CheckInCubit>(
                          create: (_) =>
                              getIt<CheckInCubit>()..loadTodayAttendance(),
                        ),
                      ],
                      child: BlocListener<AuthCubit, AuthState>(
                        listener: (BuildContext context, AuthState state) {
                          if (state is AuthUserLoaded) {
                            // Fix: Use the name returned by the API, not a cached value.
                            context.read<HomeCubit>()
                              ..setUserName(state.user.name)
                              ..setUserRole(state.user.role);
                          } else if (state is AuthUserFailure) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(state.message)),
                            );
                          }
                        },
                        child: const HomeView(),
                      ),
                    );
                  },
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: AppRoutes.requests,
                  name: AppRoutes.requestsName,
                  builder: (BuildContext context, GoRouterState state) =>
                      const RequestsScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: AppRoutes.tasks,
                  name: AppRoutes.tasksName,
                  builder: (BuildContext context, GoRouterState state) =>
                      const TasksView(),
                  routes: <RouteBase>[
                    GoRoute(
                      path: ':taskId',
                      name: AppRoutes.taskDetailsName,
                      builder: (BuildContext context, GoRouterState state) =>
                          TaskDetailsView(
                            taskId: state.pathParameters['taskId']!,
                          ),
                    ),
                  ],
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: AppRoutes.profile,
                  name: AppRoutes.profileName,
                  builder: (BuildContext context, GoRouterState state) =>
                      BlocProvider<AuthCubit>(
                        create: (_) => getIt<AuthCubit>()
                          ..loadCurrentUser(
                            forceRefresh: true,
                            useCachedUser: true,
                          ),
                        child: const ProfileView(),
                      ),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: AppRoutes.attendanceDetails,
          name: AppRoutes.attendanceDetailsName,
          builder: (BuildContext context, GoRouterState state) {
            final Map<String, String> query = state.uri.queryParameters;
            final AuthSessionManager? currentSession =
                resolvedSessionManager ??
                (getIt.isRegistered<AuthSessionManager>()
                    ? getIt<AuthSessionManager>()
                    : null);
            final AttendanceDetailsState initialState = AttendanceDetailsState(
              isCheckedIn: query['checkedIn'] == 'true',
              checkInTime: _dateTimeFromQuery(query['checkIn']),
              checkOutTime: _dateTimeFromQuery(query['checkOut']),
              workingDuration: Duration(
                seconds: int.tryParse(query['duration'] ?? '') ?? 0,
              ),
              formattedDate: query['formattedDate'],
              statusLabel: query['statusLabel'],
              delayMinutes: int.tryParse(query['delayMinutes'] ?? ''),
              isAuthenticated: currentSession?.isAuthenticated ?? false,
              userRole: currentSession?.isAuthenticated == true
                  ? currentSession?.userRole
                  : null,
            );

            return BlocProvider<AttendanceDetailsCubit>(
              create: (_) =>
                  getIt<AttendanceDetailsCubit>(param1: initialState),
              child: const AttendanceDetailsView(),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.absences,
          name: AppRoutes.absencesName,
          builder: (BuildContext context, GoRouterState state) =>
              BlocProvider<AbsencesCubit>(
                create: (_) => getIt<AbsencesCubit>(),
                child: const AbsencesView(),
              ),
        ),
        GoRoute(
          path: AppRoutes.attendanceOverview,
          name: AppRoutes.attendanceOverviewName,
          builder: (BuildContext context, GoRouterState state) =>
              BlocProvider<AttendanceOverviewCubit>(
                create: (_) => getIt<AttendanceOverviewCubit>(),
                child: const AttendanceOverviewView(),
              ),
        ),
        GoRoute(
          path: AppRoutes.earlyCheckoutRequests,
          name: AppRoutes.earlyCheckoutRequestsName,
          builder: (BuildContext context, GoRouterState state) =>
              BlocProvider<EarlyCheckoutRequestsCubit>(
                create: (_) => getIt<EarlyCheckoutRequestsCubit>(),
                child: const EarlyCheckoutRequestsView(),
              ),
        ),
        GoRoute(
          path: AppRoutes.legacyWebsiteCheckIn,
          name: AppRoutes.legacyWebsiteCheckInName,
          builder: (BuildContext context, GoRouterState state) =>
              BlocProvider<LegacyWebsiteCubit>(
                create: (_) => getIt<LegacyWebsiteCubit>()..load(),
                child: const LegacyWebsiteView(),
              ),
        ),
        GoRoute(
          path: AppRoutes.personalInformation,
          builder: (BuildContext context, GoRouterState state) =>
              BlocProvider<AuthCubit>(
                create: (_) => getIt<AuthCubit>()..fetchCurrentUser(),
                child: const PersonalInformationView(),
              ),
        ),
        GoRoute(
          path: AppRoutes.employmentDetails,
          builder: (BuildContext context, GoRouterState state) =>
              BlocProvider<AuthCubit>(
                create: (_) => getIt<AuthCubit>()..fetchCurrentUser(),
                child: const EmploymentDetailsView(),
              ),
        ),
        GoRoute(
          path: AppRoutes.settings,
          builder: (BuildContext context, GoRouterState state) =>
              const SettingsView(),
        ),
        GoRoute(
          path: AppRoutes.privacyPolicy,
          builder: (BuildContext context, GoRouterState state) =>
              const LegalDetailView(type: LegalDetailType.privacy),
        ),
        GoRoute(
          path: AppRoutes.termsAndConditions,
          builder: (BuildContext context, GoRouterState state) =>
              const LegalDetailView(type: LegalDetailType.terms),
        ),
        GoRoute(
          path: AppRoutes.notifications,
          builder: (BuildContext context, GoRouterState state) =>
              const NotificationsView(),
        ),
      ],
      errorBuilder: (BuildContext context, GoRouterState state) => Scaffold(
        appBar: AppBar(title: Text('errors.notFound'.tr())),
        body: Center(
          child: Text(
            state.error == null
                ? 'errors.pageNotFound'.tr()
                : 'errors.navigationFailed'.tr(),
          ),
        ),
      ),
    );
  }

  static DateTime? _dateTimeFromQuery(String? value) {
    final int? timestamp = value == null ? null : int.tryParse(value);
    return timestamp == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(timestamp);
  }
}
