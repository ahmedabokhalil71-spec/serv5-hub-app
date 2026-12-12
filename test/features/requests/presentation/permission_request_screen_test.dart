import 'package:dartz/dartz.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart' as su;
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serv5_hub/core/failure/failures.dart';
import 'package:serv5_hub/core/theming/app_theme.dart';
import 'package:serv5_hub/features/requests/domain/entities/requests_entity.dart';
import 'package:serv5_hub/features/requests/domain/repo/requests_repository.dart';
import 'package:serv5_hub/features/requests/domain/usecases/create_leave_request_usecase.dart';
import 'package:serv5_hub/features/requests/domain/usecases/create_permission_request_usecase.dart';
import 'package:serv5_hub/features/requests/domain/usecases/get_requests_usecase.dart';
import 'package:serv5_hub/features/requests/presentation/manager/requests_cubit.dart';
import 'package:serv5_hub/features/requests/presentation/view/permission_request_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _pastTimeEn = 'This time has already passed. Choose a later time.';
const String _clearedTimeEn =
    'The selected time has already passed on the new date. '
    'Choose the time again.';
const String _midnightEn =
    'The permission must end by midnight. '
    'Shorten the duration or choose an earlier time.';
const String _pastTimeAr = 'هذا الوقت قد مضى بالفعل. اختر وقتًا لاحقًا.';
const String _midnightAr =
    'يجب أن ينتهي الإذن قبل منتصف الليل. قلّل المدة أو اختر وقتًا أبكر.';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
  });

  late DateTime now;
  late _FakeRequestsRepository repository;

  setUp(() {
    // Saturday 12 Dec 2026, 10:00.
    now = DateTime(2026, 12, 12, 10);
    repository = _FakeRequestsRepository();
  });

  Future<void> openScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final RequestsCubit cubit = RequestsCubit(
      GetRequestsUseCase(repository),
      CreateLeaveRequestUseCase(repository),
      CreatePermissionRequestUseCase(repository),
    );
    addTearDown(cubit.close);
    addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));

    await _pumpWithTranslations(
      tester,
      _TestApp(
        child: _Launcher(
          builder: (_) => BlocProvider<RequestsCubit>.value(
            value: cubit,
            child: PermissionRequestScreen(now: () => now),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(PermissionRequestScreen), findsOneWidget);
  }

  testWidgets('accepts a future time today and submits HH:mm payload', (
    WidgetTester tester,
  ) async {
    await openScreen(tester);

    await _pickDay(tester, 12);
    await _pickTime(tester, hour: 11, minute: 30, period: 'AM');

    expect(find.text('11:30 AM'), findsOneWidget);
    expect(find.text(_pastTimeEn), findsNothing);

    await _enterDuration(tester, '2');
    await _submit(tester);

    expect(repository.permissionRequests, hasLength(1));
    final CreatePermissionRequestEntity request =
        repository.permissionRequests.single;
    expect(request.date, '2026-12-12');
    expect(request.requestedTime, '11:30');
    expect(request.duration, 2);
    expect(find.byType(PermissionRequestScreen), findsNothing);
  });

  testWidgets('rejects a past time when the selected date is today', (
    WidgetTester tester,
  ) async {
    await openScreen(tester);

    await _pickDay(tester, 12);
    await _pickTime(tester, hour: 9, minute: 15, period: 'AM');

    expect(find.text(_pastTimeEn), findsOneWidget);
    expect(find.text('9:15 AM'), findsNothing);
    expect(find.text('Select time'), findsOneWidget);

    await _enterDuration(tester, '1');
    await _submit(tester);
    expect(repository.permissionRequests, isEmpty);
    expect(find.text(_pastTimeEn), findsOneWidget);
  });

  testWidgets('clears a selected time that becomes past after a date change', (
    WidgetTester tester,
  ) async {
    await openScreen(tester);

    await _pickDay(tester, 13);
    await _pickTime(tester, hour: 9, minute: 0, period: 'AM');
    expect(find.text('9:00 AM'), findsOneWidget);

    await _pickDay(tester, 12);

    expect(find.text('9:00 AM'), findsNothing);
    expect(find.text('Select time'), findsOneWidget);
    expect(find.text(_clearedTimeEn), findsOneWidget);

    await _enterDuration(tester, '1');
    await _submit(tester);
    expect(repository.permissionRequests, isEmpty);

    await _pickTime(tester, hour: 10, minute: 30, period: 'AM');
    expect(find.text(_clearedTimeEn), findsNothing);
    expect(find.text('10:30 AM'), findsOneWidget);
  });

  testWidgets('keeps a selected time that is still valid after a date change', (
    WidgetTester tester,
  ) async {
    await openScreen(tester);

    await _pickDay(tester, 12);
    await _pickTime(tester, hour: 11, minute: 0, period: 'AM');
    await _pickDay(tester, 13);

    expect(find.text('11:00 AM'), findsOneWidget);
    expect(find.text(_clearedTimeEn), findsNothing);
  });

  testWidgets('re-validates the time against the clock before submitting', (
    WidgetTester tester,
  ) async {
    await openScreen(tester);

    await _pickDay(tester, 12);
    await _pickTime(tester, hour: 10, minute: 30, period: 'AM');
    await _enterDuration(tester, '1');

    now = DateTime(2026, 12, 12, 10, 45);
    await _submit(tester);

    expect(repository.permissionRequests, isEmpty);
    expect(find.text(_pastTimeEn), findsOneWidget);
  });

  testWidgets('prevents a permission from crossing midnight', (
    WidgetTester tester,
  ) async {
    await openScreen(tester);

    await _pickDay(tester, 13);
    await _pickTime(tester, hour: 10, minute: 0, period: 'PM');
    await _enterDuration(tester, '3');
    await _submit(tester);

    expect(find.text(_midnightEn), findsOneWidget);
    expect(repository.permissionRequests, isEmpty);

    // Ending exactly at midnight is allowed.
    await _enterDuration(tester, '2');
    await tester.pumpAndSettle();
    expect(find.text(_midnightEn), findsNothing);
    await _submit(tester);

    expect(repository.permissionRequests, hasLength(1));
    expect(repository.permissionRequests.single.requestedTime, '22:00');
  });

  testWidgets('re-checks the duration when the time changes', (
    WidgetTester tester,
  ) async {
    await openScreen(tester);

    await _pickDay(tester, 13);
    await _enterDuration(tester, '3');
    await _pickTime(tester, hour: 11, minute: 0, period: 'PM');
    expect(find.text(_midnightEn), findsOneWidget);

    await _pickTime(tester, hour: 8, minute: 0, period: 'PM');
    expect(find.text(_midnightEn), findsNothing);
  });

  testWidgets('shows the validation messages in Arabic', (
    WidgetTester tester,
  ) async {
    await openScreen(tester);

    await _pickDay(tester, 12);
    await _pickTime(tester, hour: 11, minute: 0, period: 'PM');
    await _enterDuration(tester, '3');
    now = DateTime(2026, 12, 12, 23, 30);

    await tester.runAsync(
      () => tester
          .element(find.byType(PermissionRequestScreen))
          .setLocale(const Locale('ar')),
    );
    await tester.pumpAndSettle();
    final Finder submit = find.text('إرسال الطلب');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(find.text(_pastTimeAr), findsOneWidget);
    expect(find.text(_midnightAr), findsOneWidget);
    expect(find.text('11:00 م'), findsOneWidget);
    expect(repository.permissionRequests, isEmpty);
  });
}

Future<void> _pickDay(WidgetTester tester, int day) async {
  final Finder field = find.byIcon(Icons.calendar_today_rounded);
  await tester.ensureVisible(field);
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.tap(find.text('$day'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

Future<void> _pickTime(
  WidgetTester tester, {
  required int hour,
  required int minute,
  required String period,
}) async {
  final Finder field = find.byIcon(Icons.access_time_rounded);
  await tester.ensureVisible(field);
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.keyboard_outlined));
  await tester.pumpAndSettle();

  final Finder inputs = find.descendant(
    of: find.byType(Dialog),
    matching: find.byType(TextField),
  );
  await tester.enterText(inputs.at(0), '$hour');
  await tester.enterText(inputs.at(1), minute.toString().padLeft(2, '0'));
  await tester.tap(
    find.descendant(of: find.byType(Dialog), matching: find.text(period)),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

Future<void> _enterDuration(WidgetTester tester, String value) async {
  final Finder durationField = find.byType(TextFormField).first;
  await tester.ensureVisible(durationField);
  await tester.enterText(durationField, value);
  await tester.pump();
}

Future<void> _submit(WidgetTester tester) async {
  final Finder submitButton = find.text('Submit request');
  await tester.ensureVisible(submitButton);
  await tester.tap(submitButton);
  await tester.pumpAndSettle();
}

/// EasyLocalization reads its JSON assets with real async work, so pump inside
/// `runAsync` and give the load a moment before settling.
Future<void> _pumpWithTranslations(WidgetTester tester, Widget app) async {
  await tester.runAsync(() async {
    await tester.pumpWidget(app);
    await Future<void>.delayed(const Duration(milliseconds: 300));
  });
  await tester.pumpAndSettle();
}

class _TestApp extends StatelessWidget {
  const _TestApp({required this.child});

  final Widget child;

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
          builder: (BuildContext context, Widget? _) => su.ScreenUtilInit(
            designSize: const Size(390, 844),
            minTextAdapt: true,
            splitScreenMode: true,
            builder: (BuildContext context, Widget? _) => MaterialApp(
              locale: context.locale,
              supportedLocales: context.supportedLocales,
              localizationsDelegates: context.localizationDelegates,
              theme: AppTheme.lightForLocale(context.locale),
              home: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _Launcher extends StatelessWidget {
  const _Launcher({required this.builder});

  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () =>
              Navigator.of(context)
                  .push<bool>(MaterialPageRoute<bool>(builder: builder)),
          child: const Text('open'),
        ),
      ),
    );
  }
}

class _FakeRequestsRepository implements RequestsRepository {
  final List<CreatePermissionRequestEntity> permissionRequests =
      <CreatePermissionRequestEntity>[];

  @override
  Future<Either<Failure, RequestSubmissionEntity>> createPermissionRequest(
    CreatePermissionRequestEntity request, {
    required String languageCode,
  }) async {
    permissionRequests.add(request);
    return const Right<Failure, RequestSubmissionEntity>(
      RequestSubmissionEntity(message: 'ok'),
    );
  }

  @override
  Future<Either<Failure, RequestSubmissionEntity>> createLeaveRequest(
    CreateLeaveRequestEntity request, {
    required String languageCode,
  }) => throw UnimplementedError();

  @override
  Future<Either<Failure, RequestsPageEntity>> getRequests({
    String? status,
    String? requestType,
    required int page,
    required String languageCode,
  }) => throw UnimplementedError();
}
