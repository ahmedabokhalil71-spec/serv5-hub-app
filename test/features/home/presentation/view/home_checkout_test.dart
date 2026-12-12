import 'package:dartz/dartz.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:serv5_hub/core/failure/failures.dart';
import 'package:serv5_hub/core/theming/app_theme.dart';
import 'package:serv5_hub/features/attendance/domain/entities/attendance_entity.dart';
import 'package:serv5_hub/features/attendance/domain/repo/check_in_repository.dart';
import 'package:serv5_hub/features/attendance/domain/usecases/check_in_usecase.dart';
import 'package:serv5_hub/features/attendance/domain/usecases/check_out_usecase.dart';
import 'package:serv5_hub/features/attendance/domain/usecases/get_today_attendance_usecase.dart';
import 'package:serv5_hub/features/attendance/presentation/manager/check_in_cubit.dart';
import 'package:serv5_hub/features/home/presentation/manager/home_cubit.dart';
import 'package:serv5_hub/features/home/presentation/view/home_view.dart';

void main() {
  testWidgets('checkout explains eligibility and only submits when allowed', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await EasyLocalization.ensureInitialized();

    final _CheckoutRepository repository = _CheckoutRepository();
    final CheckInCubit checkInCubit = CheckInCubit(
      CheckInUseCase(repository),
      CheckOutUseCase(repository),
      GetTodayAttendanceUseCase(repository),
    );
    final HomeCubit homeCubit = HomeCubit();
    addTearDown(checkInCubit.close);
    addTearDown(homeCubit.close);

    await checkInCubit.loadTodayAttendance();
    homeCubit.recordAttendance(repository.attendance);
    await tester.pumpWidget(
      _HomeTestApp(checkInCubit: checkInCubit, homeCubit: homeCubit),
    );
    await _pumpHome(tester);

    final int loadCallsBeforeRefresh = repository.loadCalls;
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, 300));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(repository.loadCalls, loadCallsBeforeRefresh + 1);

    final Finder checkoutButton = find.byKey(
      const ValueKey<String>('attendance-action'),
    );
    expect(tester.widget<ElevatedButton>(checkoutButton).onPressed, isNotNull);
    await tester.tap(checkoutButton);
    await _pumpHome(tester);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('You can check out in 2h 30m.'),
      ),
      findsOneWidget,
    );
    expect(find.text('Request early check-out'), findsOneWidget);
    expect(repository.checkOutCalls, 0);

    await tester.tap(find.text('Close'));
    await _pumpHome(tester);
    repository.canCheckOut = true;
    await checkInCubit.loadTodayAttendance();
    await _pumpHome(tester);
    await tester.tap(checkoutButton);
    await _pumpHome(tester);
    expect(find.text('You can check out now.'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Check Out'),
      ),
    );
    await _pumpHome(tester);
    expect(repository.checkOutCalls, 1);
  });
}

Future<void> _pumpHome(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

class _HomeTestApp extends StatelessWidget {
  const _HomeTestApp({required this.checkInCubit, required this.homeCubit});

  final CheckInCubit checkInCubit;
  final HomeCubit homeCubit;

  @override
  Widget build(BuildContext context) {
    return EasyLocalization(
      supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
      path: 'assets/translations',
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
            home: MultiBlocProvider(
              providers: <BlocProvider<dynamic>>[
                BlocProvider<CheckInCubit>.value(value: checkInCubit),
                BlocProvider<HomeCubit>.value(value: homeCubit),
              ],
              child: const HomeView(),
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckoutRepository implements CheckInRepository {
  bool canCheckOut = false;
  bool hasCheckedOut = false;
  int checkOutCalls = 0;
  int loadCalls = 0;

  AttendanceEntity get attendance => AttendanceEntity(
    checkInTime: DateTime.now().subtract(const Duration(hours: 5)),
    checkOutTime: hasCheckedOut ? DateTime.now() : null,
    isWorkingNow: !hasCheckedOut,
    canCheckOut: canCheckOut,
    checkoutReason: canCheckOut ? null : 'minimum_work_duration_not_completed',
    remainingSeconds: canCheckOut ? 0 : 9000,
  );

  @override
  Future<Either<Failure, AttendanceEntity>> checkIn() async =>
      Right<Failure, AttendanceEntity>(attendance);

  @override
  Future<Either<Failure, AttendanceEntity>> checkOut() async {
    checkOutCalls++;
    hasCheckedOut = true;
    return Right<Failure, AttendanceEntity>(attendance);
  }

  @override
  Future<Either<Failure, AttendanceEntity?>> getTodayAttendance() async {
    loadCalls++;
    return Right<Failure, AttendanceEntity?>(attendance);
  }
}
