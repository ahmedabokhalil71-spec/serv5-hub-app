import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serv5_hub/core/failure/failures.dart';
import 'package:serv5_hub/core/network/auth_session_manager.dart';
import 'package:serv5_hub/core/network/tocken_storage_service.dart';
import 'package:serv5_hub/core/utils/shared_prefrences_helper.dart';
import 'package:serv5_hub/features/attendance/domain/entities/absence_entity.dart';
import 'package:serv5_hub/features/attendance/domain/repo/absences_repository.dart';
import 'package:serv5_hub/features/attendance/domain/usecases/get_absences_usecase.dart';
import 'package:serv5_hub/features/attendance/presentation/manager/absences_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AuthSessionManager session;
  late _MemoryTokenStorage tokenStorage;
  late SharedPrefsHelper prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = SharedPrefsHelper(
      sharedPreferences: await SharedPreferences.getInstance(),
    );
    tokenStorage = _MemoryTokenStorage();
    session = AuthSessionManager(
      tokenStorage: tokenStorage,
      prefsHelper: prefs,
    );
    await session.persistAuthenticatedSession(accessToken: 'token');
  });

  test('paginates and preserves selected date and branch', () async {
    final _RecordingRepository repository = _RecordingRepository()
      ..pages.add(_page(currentPage: 1, lastPage: 2, total: 20))
      ..pages.add(_page(currentPage: 2, lastPage: 2, total: 20));
    final AbsencesCubit cubit = AbsencesCubit(
      getAbsencesUseCase: GetAbsencesUseCase(repository),
      sessionManager: session,
      now: () => DateTime(2026, 11, 19),
    );
    addTearDown(cubit.close);

    await cubit.load(languageCode: 'en');
    await cubit.load(languageCode: 'en', reset: false);

    expect(repository.calls.map((Map<String, Object?> call) => call['page']), [
      1,
      2,
    ]);
    expect(
      repository.calls.every((call) => call['date'] == '2026-11-19'),
      isTrue,
    );
    expect(repository.calls.every((call) => call['branchId'] == 1), isTrue);
    expect(cubit.state.absences, hasLength(2));
    expect(cubit.state.totalAbsences, 20);
  });

  test('changing date resets pagination and reloads page one', () async {
    final _RecordingRepository repository = _RecordingRepository()
      ..pages.add(_page(currentPage: 1, lastPage: 3, total: 30))
      ..pages.add(_page(currentPage: 1, lastPage: 1, total: 1));
    final AbsencesCubit cubit = AbsencesCubit(
      getAbsencesUseCase: GetAbsencesUseCase(repository),
      sessionManager: session,
      now: () => DateTime(2026, 11, 19),
    );
    addTearDown(cubit.close);

    await cubit.load(languageCode: 'en');
    await cubit.selectDate(DateTime(2026, 11, 20), languageCode: 'en');

    expect(repository.calls.last['date'], '2026-11-20');
    expect(repository.calls.last['page'], 1);
    expect(cubit.state.currentPage, 1);
    expect(cubit.state.totalAbsences, 1);
  });

  test(
    '401 exposes unauthorized state without destroying local session',
    () async {
      final _RecordingRepository repository = _RecordingRepository()
        ..failures.add(
          const UnauthorizedFailure(
            'Please login to continue.',
            errorCode: 'unauthenticated',
          ),
        );
      final AbsencesCubit cubit = AbsencesCubit(
        getAbsencesUseCase: GetAbsencesUseCase(repository),
        sessionManager: session,
        now: () => DateTime(2026, 11, 19),
      );
      addTearDown(cubit.close);

      await cubit.load(languageCode: 'en');

      expect(cubit.state.isUnauthorized, isTrue);
      expect(session.isAuthenticated, isTrue);
      expect(session.sessionExpired, isFalse);
    },
  );

  test('403 is exposed as forbidden without clearing session', () async {
    final _RecordingRepository repository = _RecordingRepository()
      ..failures.add(
        const ServerFailure(
          'Forbidden.',
          statusCode: 403,
          errorCode: 'FORBIDDEN',
        ),
      );
    final AbsencesCubit cubit = AbsencesCubit(
      getAbsencesUseCase: GetAbsencesUseCase(repository),
      sessionManager: session,
      now: () => DateTime(2026, 11, 19),
    );
    addTearDown(cubit.close);

    await cubit.load(languageCode: 'en');

    expect(cubit.state.isForbidden, isTrue);
    expect(session.isAuthenticated, isTrue);
  });
}

class _RecordingRepository implements AbsencesRepository {
  final List<AbsencePageEntity> pages = <AbsencePageEntity>[];
  final List<Failure> failures = <Failure>[];
  final List<Map<String, Object?>> calls = <Map<String, Object?>>[];

  @override
  Future<Either<Failure, AbsencePageEntity>> getAbsences({
    required String date,
    required int branchId,
    required int page,
    required int perPage,
    required String languageCode,
  }) async {
    calls.add(<String, Object?>{
      'date': date,
      'branchId': branchId,
      'page': page,
    });
    if (failures.isNotEmpty) {
      return Left<Failure, AbsencePageEntity>(failures.removeAt(0));
    }
    return Right<Failure, AbsencePageEntity>(pages.removeAt(0));
  }
}

class _MemoryTokenStorage extends TokenStorageService {
  String? token;

  @override
  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
    String? accessExpiresAt,
    String? refreshExpiresAt,
  }) async => token = accessToken;

  @override
  Future<void> clearTokens() async => token = null;
}

AbsencePageEntity _page({
  required int currentPage,
  required int lastPage,
  required int total,
}) => AbsencePageEntity(
  absences: <AbsenceEntity>[
    AbsenceEntity(
      id: currentPage,
      date: '2026-11-19',
      status: 'absent',
      employee: const AbsenceEmployeeEntity(
        id: 2,
        name: 'Shahd',
        email: 'shahd@serv5.com',
        employeeNumber: 'EMP-0001',
        role: 'admin',
        branchId: 1,
        branchName: 'Serv5 Mansoura HQ',
      ),
    ),
  ],
  totalAbsences: total,
  currentPage: currentPage,
  lastPage: lastPage,
  perPage: 15,
  total: total,
  filterDate: '2026-11-19',
);
