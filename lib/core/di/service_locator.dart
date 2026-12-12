import 'package:get_it/get_it.dart';
import 'package:serv5_hub/core/network/api_service.dart';
import 'package:serv5_hub/core/network/auth_session_manager.dart';
import 'package:serv5_hub/core/network/tocken_storage_service.dart';
import 'package:serv5_hub/core/services/persistent_device_id_service.dart';
import 'package:serv5_hub/core/theming/theme_cubit.dart';
import 'package:serv5_hub/core/theming/theme_service.dart';
import 'package:serv5_hub/core/utils/shared_prefrences_helper.dart';

import '../../features/auth/data/datasource/auth_remote_data_source.dart';
import '../../features/auth/data/repo/auth_repo_impl.dart';
import '../../features/auth/domain/repo/auth_repo.dart';
import '../../features/auth/domain/usecases/sign_in_usecase.dart';
import '../../features/auth/domain/usecases/get_current_user_usecase.dart';
import '../../features/auth/domain/usecases/logout_usecase.dart';
import '../../features/auth/presentation/manager/auth_cubit.dart';
import '../../features/attendance/data/datasource/check_in_remote_data_source.dart';
import '../../features/attendance/data/datasource/attendance_device_service.dart';
import '../../features/attendance/data/datasource/attendance_history_remote_data_source.dart';
import '../../features/attendance/data/datasource/attendance_overview_remote_data_source.dart';
import '../../features/attendance/data/datasource/absences_remote_data_source.dart';
import '../../features/attendance/data/datasource/early_checkout_remote_data_source.dart';
import '../../features/attendance/data/repo/check_in_repository_impl.dart';
import '../../features/attendance/data/repo/attendance_history_repository_impl.dart';
import '../../features/attendance/data/repo/attendance_overview_repository_impl.dart';
import '../../features/attendance/data/repo/absences_repository_impl.dart';
import '../../features/attendance/data/repo/early_checkout_repository_impl.dart';
import '../../features/attendance/domain/repo/check_in_repository.dart';
import '../../features/attendance/domain/repo/attendance_history_repository.dart';
import '../../features/attendance/domain/repo/attendance_overview_repository.dart';
import '../../features/attendance/domain/repo/absences_repository.dart';
import '../../features/attendance/domain/repo/early_checkout_repository.dart';
import '../../features/attendance/domain/usecases/check_in_usecase.dart';
import '../../features/attendance/domain/usecases/check_out_usecase.dart';
import '../../features/attendance/domain/usecases/decide_early_checkout_usecase.dart';
import '../../features/attendance/domain/usecases/get_attendance_history_usecase.dart';
import '../../features/attendance/domain/usecases/get_attendance_overview_usecase.dart';
import '../../features/attendance/domain/usecases/get_absences_usecase.dart';
import '../../features/attendance/domain/usecases/get_early_checkout_requests_usecase.dart';
import '../../features/attendance/domain/usecases/get_today_attendance_usecase.dart';
import '../../features/attendance/domain/usecases/request_early_checkout_usecase.dart';
import '../../features/attendance/presentation/manager/check_in_cubit.dart';
import '../../features/attendance/presentation/manager/attendance_details_cubit.dart';
import '../../features/attendance/presentation/manager/absences_cubit.dart';
import '../../features/attendance/presentation/manager/attendance_overview_cubit.dart';
import '../../features/attendance/presentation/manager/attendance_details_state.dart';
import '../../features/attendance/presentation/manager/early_checkout_requests_cubit.dart';
import '../../features/home/presentation/manager/home_cubit.dart';
import '../../features/legacy_website/presentation/manager/legacy_website_cubit.dart';
import '../../features/requests/data/datasource/requests_remote_data_source.dart';
import '../../features/requests/data/repo/requests_repository_impl.dart';
import '../../features/requests/domain/repo/requests_repository.dart';
import '../../features/requests/domain/usecases/create_leave_request_usecase.dart';
import '../../features/requests/domain/usecases/create_permission_request_usecase.dart';
import '../../features/requests/domain/usecases/get_requests_usecase.dart';
import '../../features/requests/presentation/manager/requests_cubit.dart';
import '../../features/tasks/data/datasource/tasks_remote_data_source.dart';
import '../../features/tasks/data/repo/tasks_repository_impl.dart';
import '../../features/tasks/domain/repo/tasks_repository.dart';
import '../../features/tasks/domain/usecases/create_task_usecase.dart';
import '../../features/tasks/domain/usecases/get_task_usecase.dart';
import '../../features/tasks/domain/usecases/get_tasks_usecase.dart';
import '../../features/tasks/domain/usecases/update_task_usecase.dart';
import '../../features/tasks/domain/usecases/reassign_absent_tasks_usecase.dart';
import '../../features/tasks/presentation/manager/task_details_cubit.dart';
import '../../features/tasks/presentation/manager/tasks_cubit.dart';

final getIt = GetIt.instance;

void ensureThemeDependencies({SharedPrefsHelper? prefs}) {
  if (prefs != null && !getIt.isRegistered<SharedPrefsHelper>()) {
    getIt.registerSingleton<SharedPrefsHelper>(prefs);
  }
  if (!getIt.isRegistered<ThemeService>()) {
    getIt.registerLazySingleton<ThemeService>(
      () => ThemeService(getIt<SharedPrefsHelper>()),
    );
  }
  if (!getIt.isRegistered<ThemeCubit>()) {
    getIt.registerLazySingleton<ThemeCubit>(
      () => ThemeCubit(getIt<ThemeService>()),
    );
  }
}

void registerAuthDependencies() {
  if (!getIt.isRegistered<PersistentDeviceIdService>()) {
    getIt.registerLazySingleton<PersistentDeviceIdService>(
      () => PersistentDeviceIdService(
        getIt<SharedPrefsHelper>(),
        tokenStorage: getIt.isRegistered<TokenStorageService>()
            ? getIt<TokenStorageService>()
            : null,
      ),
    );
  }
  if (!getIt.isRegistered<AuthRemoteDataSource>()) {
    getIt.registerLazySingleton<AuthRemoteDataSource>(
      () => AuthRemoteDataSourceImpl(getIt(), getIt()),
    );
  }
  if (!getIt.isRegistered<AuthRepo>()) {
    getIt.registerLazySingleton<AuthRepo>(
      () => AuthRepoImpl(
        getIt<AuthRemoteDataSource>(),
        deviceIdService: getIt<PersistentDeviceIdService>(),
      ),
    );
  }
  if (!getIt.isRegistered<SignInUseCase>()) {
    getIt.registerLazySingleton<SignInUseCase>(
      () => SignInUseCase(getIt<AuthRepo>()),
    );
  }
  if (!getIt.isRegistered<GetCurrentUserUseCase>()) {
    getIt.registerLazySingleton<GetCurrentUserUseCase>(
      () => GetCurrentUserUseCase(getIt<AuthRepo>()),
    );
  }
  if (!getIt.isRegistered<LogoutUseCase>()) {
    getIt.registerLazySingleton<LogoutUseCase>(
      () => LogoutUseCase(getIt<AuthRepo>()),
    );
  }
  if (!getIt.isRegistered<AuthCubit>()) {
    getIt.registerFactory<AuthCubit>(
      () => AuthCubit(
        signInUseCase: getIt<SignInUseCase>(),
        getCurrentUserUseCase: getIt<GetCurrentUserUseCase>(),
        logoutUseCase: getIt<LogoutUseCase>(),
        sessionManager: getIt<AuthSessionManager>(),
      ),
    );
  }
}

void ensureAttendanceDependencies() {
  if (!getIt.isRegistered<AttendanceOverviewRemoteDataSource>()) {
    getIt.registerLazySingleton<AttendanceOverviewRemoteDataSource>(
      () => AttendanceOverviewRemoteDataSourceImpl(getIt<ApiService>()),
    );
  }
  if (!getIt.isRegistered<AttendanceOverviewRepository>()) {
    getIt.registerLazySingleton<AttendanceOverviewRepository>(
      () => AttendanceOverviewRepositoryImpl(
        getIt<AttendanceOverviewRemoteDataSource>(),
      ),
    );
  }
  if (!getIt.isRegistered<GetAttendanceOverviewUseCase>()) {
    getIt.registerLazySingleton<GetAttendanceOverviewUseCase>(
      () => GetAttendanceOverviewUseCase(getIt<AttendanceOverviewRepository>()),
    );
  }
  if (!getIt.isRegistered<AttendanceOverviewCubit>()) {
    getIt.registerFactory<AttendanceOverviewCubit>(
      () => AttendanceOverviewCubit(
        getIt<GetAttendanceOverviewUseCase>(),
        sessionManager: getIt.isRegistered<AuthSessionManager>()
            ? getIt<AuthSessionManager>()
            : null,
      ),
    );
  }
  if (!getIt.isRegistered<AbsencesRemoteDataSource>()) {
    getIt.registerLazySingleton<AbsencesRemoteDataSource>(
      () => AbsencesRemoteDataSourceImpl(getIt<ApiService>()),
    );
  }
  if (!getIt.isRegistered<AbsencesRepository>()) {
    getIt.registerLazySingleton<AbsencesRepository>(
      () => AbsencesRepositoryImpl(getIt<AbsencesRemoteDataSource>()),
    );
  }
  if (!getIt.isRegistered<GetAbsencesUseCase>()) {
    getIt.registerLazySingleton<GetAbsencesUseCase>(
      () => GetAbsencesUseCase(getIt<AbsencesRepository>()),
    );
  }
  if (!getIt.isRegistered<AbsencesCubit>()) {
    getIt.registerFactory<AbsencesCubit>(
      () => AbsencesCubit(
        getAbsencesUseCase: getIt<GetAbsencesUseCase>(),
        sessionManager: getIt.isRegistered<AuthSessionManager>()
            ? getIt<AuthSessionManager>()
            : null,
      ),
    );
  }
  if (!getIt.isRegistered<AttendanceDeviceService>()) {
    if (!getIt.isRegistered<PersistentDeviceIdService>() &&
        getIt.isRegistered<SharedPrefsHelper>()) {
      getIt.registerLazySingleton<PersistentDeviceIdService>(
        () => PersistentDeviceIdService(
          getIt<SharedPrefsHelper>(),
          tokenStorage: getIt.isRegistered<TokenStorageService>()
              ? getIt<TokenStorageService>()
              : null,
        ),
      );
    }
    getIt.registerLazySingleton<AttendanceDeviceService>(
      () => AttendanceDeviceServiceImpl(
        persistentDeviceIdService:
            getIt.isRegistered<PersistentDeviceIdService>()
            ? getIt<PersistentDeviceIdService>()
            : null,
      ),
    );
  }
  if (!getIt.isRegistered<EarlyCheckoutRemoteDataSource>()) {
    getIt.registerLazySingleton<EarlyCheckoutRemoteDataSource>(
      () => EarlyCheckoutRemoteDataSourceImpl(getIt<ApiService>()),
    );
  }
  if (!getIt.isRegistered<EarlyCheckoutRepository>()) {
    getIt.registerLazySingleton<EarlyCheckoutRepository>(
      () => EarlyCheckoutRepositoryImpl(getIt<EarlyCheckoutRemoteDataSource>()),
    );
  }
  if (!getIt.isRegistered<RequestEarlyCheckoutUseCase>()) {
    getIt.registerLazySingleton<RequestEarlyCheckoutUseCase>(
      () => RequestEarlyCheckoutUseCase(getIt<EarlyCheckoutRepository>()),
    );
  }
  if (!getIt.isRegistered<GetEarlyCheckoutRequestsUseCase>()) {
    getIt.registerLazySingleton<GetEarlyCheckoutRequestsUseCase>(
      () => GetEarlyCheckoutRequestsUseCase(getIt<EarlyCheckoutRepository>()),
    );
  }
  if (!getIt.isRegistered<DecideEarlyCheckoutUseCase>()) {
    getIt.registerLazySingleton<DecideEarlyCheckoutUseCase>(
      () => DecideEarlyCheckoutUseCase(getIt<EarlyCheckoutRepository>()),
    );
  }
  if (!getIt.isRegistered<EarlyCheckoutRequestsCubit>()) {
    getIt.registerFactory<EarlyCheckoutRequestsCubit>(
      () => EarlyCheckoutRequestsCubit(
        getEarlyCheckoutRequestsUseCase:
            getIt<GetEarlyCheckoutRequestsUseCase>(),
        decideEarlyCheckoutUseCase: getIt<DecideEarlyCheckoutUseCase>(),
        sessionManager: getIt.isRegistered<AuthSessionManager>()
            ? getIt<AuthSessionManager>()
            : null,
      ),
    );
  }
  if (!getIt.isRegistered<CheckInRemoteDataSource>()) {
    getIt.registerLazySingleton<CheckInRemoteDataSource>(
      () => CheckInRemoteDataSourceImpl(getIt(), getIt()),
    );
  }
  if (!getIt.isRegistered<CheckInRepository>()) {
    getIt.registerLazySingleton<CheckInRepository>(
      () => CheckInRepositoryImpl(getIt<CheckInRemoteDataSource>()),
    );
  }
  if (!getIt.isRegistered<CheckInUseCase>()) {
    getIt.registerLazySingleton<CheckInUseCase>(
      () => CheckInUseCase(getIt<CheckInRepository>()),
    );
  }
  if (!getIt.isRegistered<CheckOutUseCase>()) {
    getIt.registerLazySingleton<CheckOutUseCase>(
      () => CheckOutUseCase(getIt<CheckInRepository>()),
    );
  }
  if (!getIt.isRegistered<GetTodayAttendanceUseCase>()) {
    getIt.registerLazySingleton<GetTodayAttendanceUseCase>(
      () => GetTodayAttendanceUseCase(getIt<CheckInRepository>()),
    );
  }
  if (!getIt.isRegistered<AttendanceHistoryRemoteDataSource>()) {
    getIt.registerLazySingleton<AttendanceHistoryRemoteDataSource>(
      () => AttendanceHistoryRemoteDataSourceImpl(getIt()),
    );
  }
  if (!getIt.isRegistered<AttendanceHistoryRepository>()) {
    getIt.registerLazySingleton<AttendanceHistoryRepository>(
      () => AttendanceHistoryRepositoryImpl(
        getIt<AttendanceHistoryRemoteDataSource>(),
      ),
    );
  }
  if (!getIt.isRegistered<GetAttendanceHistoryUseCase>()) {
    getIt.registerLazySingleton<GetAttendanceHistoryUseCase>(
      () => GetAttendanceHistoryUseCase(getIt<AttendanceHistoryRepository>()),
    );
  }
  if (!getIt.isRegistered<CheckInCubit>()) {
    getIt.registerFactory<CheckInCubit>(
      () => CheckInCubit(
        getIt<CheckInUseCase>(),
        getIt<CheckOutUseCase>(),
        getIt<GetTodayAttendanceUseCase>(),
        requestEarlyCheckoutUseCase: getIt<RequestEarlyCheckoutUseCase>(),
      ),
    );
  }
  if (!getIt.isRegistered<AttendanceDetailsCubit>()) {
    getIt.registerFactoryParam<
      AttendanceDetailsCubit,
      AttendanceDetailsState,
      void
    >(
      (AttendanceDetailsState initialState, _) => AttendanceDetailsCubit(
        initialState: initialState,
        getAttendanceHistoryUseCase: getIt<GetAttendanceHistoryUseCase>(),
      ),
    );
  }
}

void ensureHomeDependencies() {
  if (!getIt.isRegistered<HomeCubit>()) {
    getIt.registerFactory<HomeCubit>(HomeCubit.new);
  }
}

void ensureLegacyWebsiteDependencies() {
  if (!getIt.isRegistered<LegacyWebsiteCubit>()) {
    getIt.registerFactory<LegacyWebsiteCubit>(LegacyWebsiteCubit.new);
  }
}

void ensureRequestsDependencies() {
  if (!getIt.isRegistered<RequestsRemoteDataSource>()) {
    getIt.registerLazySingleton<RequestsRemoteDataSource>(
      () => RequestsRemoteDataSourceImpl(getIt()),
    );
  }
  if (!getIt.isRegistered<RequestsRepository>()) {
    getIt.registerLazySingleton<RequestsRepository>(
      () => RequestsRepositoryImpl(getIt<RequestsRemoteDataSource>()),
    );
  }
  if (!getIt.isRegistered<GetRequestsUseCase>()) {
    getIt.registerLazySingleton<GetRequestsUseCase>(
      () => GetRequestsUseCase(getIt<RequestsRepository>()),
    );
  }
  if (!getIt.isRegistered<CreateLeaveRequestUseCase>()) {
    getIt.registerLazySingleton<CreateLeaveRequestUseCase>(
      () => CreateLeaveRequestUseCase(getIt<RequestsRepository>()),
    );
  }
  if (!getIt.isRegistered<CreatePermissionRequestUseCase>()) {
    getIt.registerLazySingleton<CreatePermissionRequestUseCase>(
      () => CreatePermissionRequestUseCase(getIt<RequestsRepository>()),
    );
  }
  if (!getIt.isRegistered<RequestsCubit>()) {
    getIt.registerFactory<RequestsCubit>(
      () => RequestsCubit(
        getIt<GetRequestsUseCase>(),
        getIt<CreateLeaveRequestUseCase>(),
        getIt<CreatePermissionRequestUseCase>(),
      ),
    );
  }
}

void ensureTasksDependencies() {
  if (!getIt.isRegistered<TasksRemoteDataSource>()) {
    getIt.registerLazySingleton<TasksRemoteDataSource>(
      () => TasksRemoteDataSourceImpl(getIt<ApiService>()),
    );
  }
  if (!getIt.isRegistered<TasksRepository>()) {
    getIt.registerLazySingleton<TasksRepository>(
      () => TasksRepositoryImpl(getIt<TasksRemoteDataSource>()),
    );
  }
  if (!getIt.isRegistered<GetTasksUseCase>()) {
    getIt.registerLazySingleton<GetTasksUseCase>(
      () => GetTasksUseCase(getIt<TasksRepository>()),
    );
  }
  if (!getIt.isRegistered<GetTaskUseCase>()) {
    getIt.registerLazySingleton<GetTaskUseCase>(
      () => GetTaskUseCase(getIt<TasksRepository>()),
    );
  }
  if (!getIt.isRegistered<CreateTaskUseCase>()) {
    getIt.registerLazySingleton<CreateTaskUseCase>(
      () => CreateTaskUseCase(getIt<TasksRepository>()),
    );
  }
  if (!getIt.isRegistered<UpdateTaskUseCase>()) {
    getIt.registerLazySingleton<UpdateTaskUseCase>(
      () => UpdateTaskUseCase(getIt<TasksRepository>()),
    );
  }
  if (!getIt.isRegistered<ReassignAbsentTasksUseCase>()) {
    getIt.registerLazySingleton<ReassignAbsentTasksUseCase>(
      () => ReassignAbsentTasksUseCase(getIt<TasksRepository>()),
    );
  }
  if (!getIt.isRegistered<TasksCubit>()) {
    getIt.registerFactory<TasksCubit>(
      () => TasksCubit(
        getTasksUseCase: getIt<GetTasksUseCase>(),
        createTaskUseCase: getIt<CreateTaskUseCase>(),
        canCreateTasksResolver: () => getIt.isRegistered<AuthSessionManager>()
            ? getIt<AuthSessionManager>().hasPermission('can_create_task')
            : false,
      ),
    );
  }
  if (!getIt.isRegistered<TaskDetailsCubit>()) {
    getIt.registerFactory<TaskDetailsCubit>(
      () => TaskDetailsCubit(
        getTaskUseCase: getIt<GetTaskUseCase>(),
        updateTaskUseCase: getIt<UpdateTaskUseCase>(),
      ),
    );
  }
}
