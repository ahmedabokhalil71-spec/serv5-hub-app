import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serv5_hub/core/failure/failures.dart';
import 'package:serv5_hub/features/attendance/domain/entities/attendance_overview_entity.dart';
import 'package:serv5_hub/features/attendance/domain/repo/attendance_overview_repository.dart';
import 'package:serv5_hub/features/attendance/domain/usecases/get_attendance_overview_usecase.dart';
import 'package:serv5_hub/features/attendance/presentation/manager/attendance_overview_cubit.dart';

void main() {
  final DateTime fixedNow = DateTime(2026, 12, 9);

  test(
    'loads all employee pages, deduplicates employees, and switches modes',
    () async {
      final _FakeOverviewRepository repository = _FakeOverviewRepository((
        Map<String, dynamic> request,
      ) async {
        if (request['employeeId'] != null) {
          return Right<Failure, AttendanceOverviewEntity>(
            _page(
              records: <AttendanceOverviewRecordEntity>[
                _record(2, 'Maryam Tarek', '2026-12-09'),
              ],
              employeeId: request['employeeId'] as int,
              status: request['status'] as String,
            ),
          );
        }
        return Right<Failure, AttendanceOverviewEntity>(
          request['page'] == 1
              ? _page(
                  records: <AttendanceOverviewRecordEntity>[
                    _record(1, 'Ali Hassan', '2026-12-08'),
                    _record(2, 'Maryam Tarek', '2026-12-08'),
                    _record(2, 'Maryam Tarek', '2026-12-09'),
                  ],
                  lastPage: 2,
                  total: 4,
                  status: request['status'] as String,
                )
              : _page(
                  records: <AttendanceOverviewRecordEntity>[
                    _record(2, 'Maryam Tarek', '2026-12-01'),
                    _record(3, 'Sara Adel', '2026-12-02'),
                  ],
                  currentPage: 2,
                  lastPage: 2,
                  total: 4,
                  status: request['status'] as String,
                ),
        );
      });
      final AttendanceOverviewCubit cubit = _cubit(repository, fixedNow);
      addTearDown(cubit.close);

      await cubit.load(languageCode: 'en', status: 'late');

      expect(cubit.state.areEmployeesComplete, isTrue);
      expect(cubit.state.employees.map((employee) => employee.id), <int>[
        1,
        2,
        3,
      ]);
      expect(repository.calls, hasLength(2));
      expect(repository.calls.map((call) => call['page']), <int>[1, 2]);
      expect(
        repository.calls.every((call) => call['status'] == 'late'),
        isTrue,
      );
      expect(cubit.state.data?.isEmployeeSpecific, isFalse);

      final AttendanceOverviewEmployeeEntity maryam = cubit.state.employees
          .singleWhere((employee) => employee.id == 2);
      await cubit.selectEmployee(maryam, languageCode: 'en');

      expect(cubit.state.employeeId, 2);
      expect(cubit.state.selectedEmployee?.employeeCode, 'EMP-0002');
      expect(cubit.state.fromDate, '2026-12-09');
      expect(cubit.state.toDate, '2026-12-09');
      expect(cubit.state.status, 'late');
      expect(cubit.state.data?.isEmployeeSpecific, isTrue);
      expect(repository.calls.last['employeeId'], 2);
      expect(repository.calls.last['status'], 'late');

      await cubit.selectEmployee(null, languageCode: 'en');
      expect(cubit.state.employeeId, isNull);
      expect(cubit.state.selectedEmployee, isNull);
      expect(cubit.state.data?.isEmployeeSpecific, isFalse);
      expect(repository.calls.last['employeeId'], isNull);
      expect(repository.calls.last['status'], 'late');
    },
  );

  test(
    'date and status changes remain applied in employee-specific mode',
    () async {
      final _FakeOverviewRepository repository = _FakeOverviewRepository(
        (Map<String, dynamic> request) async =>
            Right<Failure, AttendanceOverviewEntity>(
              _page(
                records: request['employeeId'] == null
                    ? <AttendanceOverviewRecordEntity>[
                        _record(7, 'Nour Samir', '2026-12-03'),
                      ]
                    : <AttendanceOverviewRecordEntity>[
                        _record(7, 'Nour Samir', '2026-12-03'),
                      ],
                employeeId: request['employeeId'] as int?,
                status: request['status'] as String,
              ),
            ),
      );
      final AttendanceOverviewCubit cubit = _cubit(repository, fixedNow);
      addTearDown(cubit.close);

      await cubit.load(languageCode: 'ar');
      await cubit.selectEmployee(
        cubit.state.employees.single,
        languageCode: 'ar',
      );
      await cubit.load(languageCode: 'ar', status: 'present');
      await cubit.load(
        languageCode: 'ar',
        fromDate: '2026-12-04',
        toDate: '2026-12-09',
      );

      final Map<String, dynamic> employeeRequest = repository.calls.lastWhere(
        (call) => call['employeeId'] == 7,
      );
      expect(employeeRequest['status'], 'present');
      expect(employeeRequest['fromDate'], '2026-12-04');
      expect(employeeRequest['toDate'], '2026-12-09');
      expect(cubit.state.employeeId, 7);

      await cubit.selectEmployee(null, languageCode: 'ar');
      expect(cubit.state.status, 'present');
      expect(cubit.state.fromDate, '2026-12-04');
      expect(cubit.state.toDate, '2026-12-09');
      expect(repository.calls.last['employeeId'], isNull);
      expect(repository.calls.last['status'], 'present');
      expect(repository.calls.last['fromDate'], '2026-12-04');
      expect(repository.calls.last['toDate'], '2026-12-09');
    },
  );

  test(
    'clears prior data and ignores stale responses after filter changes',
    () async {
      final Completer<Either<Failure, AttendanceOverviewEntity>> oldResponse =
          Completer<Either<Failure, AttendanceOverviewEntity>>();
      final _FakeOverviewRepository repository = _FakeOverviewRepository((
        Map<String, dynamic> request,
      ) {
        if (request['status'] == 'all') return oldResponse.future;
        return Future<Either<Failure, AttendanceOverviewEntity>>.value(
          Right<Failure, AttendanceOverviewEntity>(
            _page(
              records: <AttendanceOverviewRecordEntity>[
                _record(4, 'Hana Omar', '2026-12-09'),
              ],
              status: request['status'] as String,
            ),
          ),
        );
      });
      final AttendanceOverviewCubit cubit = _cubit(repository, fixedNow);
      addTearDown(cubit.close);

      final Future<void> oldRequest = cubit.load(languageCode: 'en');
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.isLoading, isTrue);
      expect(cubit.state.data, isNull);

      await cubit.load(languageCode: 'en', status: 'late');
      expect(cubit.state.data?.records.single.employee.id, 4);
      oldResponse.complete(
        Right<Failure, AttendanceOverviewEntity>(
          _page(
            records: <AttendanceOverviewRecordEntity>[
              _record(99, 'Stale Employee', '2026-12-01'),
            ],
          ),
        ),
      );
      await oldRequest;

      expect(cubit.state.status, 'late');
      expect(cubit.state.data?.records.single.employee.id, 4);
    },
  );

  test(
    'exposes failed requests, retries, and completes an empty result',
    () async {
      var shouldFail = true;
      final _FakeOverviewRepository repository = _FakeOverviewRepository((
        Map<String, dynamic> request,
      ) async {
        if (shouldFail) {
          return const Left<Failure, AttendanceOverviewEntity>(
            ServerFailure('Temporary failure'),
          );
        }
        return Right<Failure, AttendanceOverviewEntity>(
          _page(records: const <AttendanceOverviewRecordEntity>[]),
        );
      });
      final AttendanceOverviewCubit cubit = _cubit(repository, fixedNow);
      addTearDown(cubit.close);

      await cubit.load(languageCode: 'en');
      expect(cubit.state.errorMessage, 'Temporary failure');
      expect(cubit.state.isLoading, isFalse);
      expect(cubit.state.data, isNull);

      shouldFail = false;
      await cubit.load(languageCode: 'en');
      expect(cubit.state.errorMessage, isNull);
      expect(cubit.state.data?.records, isEmpty);
      expect(cubit.state.areEmployeesComplete, isTrue);
      expect(cubit.state.employees, isEmpty);
    },
  );

  test(
    'keeps employee options incomplete after a page failure and retries',
    () async {
      var failSecondPage = true;
      final _FakeOverviewRepository repository = _FakeOverviewRepository((
        Map<String, dynamic> request,
      ) async {
        if (request['page'] == 2 && failSecondPage) {
          failSecondPage = false;
          return const Left<Failure, AttendanceOverviewEntity>(
            ServerFailure('Employee page failed'),
          );
        }
        return Right<Failure, AttendanceOverviewEntity>(
          request['page'] == 1
              ? _page(
                  records: <AttendanceOverviewRecordEntity>[
                    _record(8, 'Layla Amin', '2026-12-01'),
                  ],
                  lastPage: 2,
                  total: 16,
                )
              : _page(
                  records: <AttendanceOverviewRecordEntity>[
                    _record(9, 'Omar Nabil', '2026-12-02'),
                  ],
                  currentPage: 2,
                  lastPage: 2,
                  total: 16,
                ),
        );
      });
      final AttendanceOverviewCubit cubit = _cubit(repository, fixedNow);
      addTearDown(cubit.close);

      await cubit.load(languageCode: 'en');
      expect(cubit.state.areEmployeesComplete, isFalse);
      expect(cubit.state.employeeOptionsError, 'Employee page failed');

      await cubit.retryEmployeeOptions(languageCode: 'en');
      expect(cubit.state.areEmployeesComplete, isTrue);
      expect(cubit.state.employeeOptionsError, isNull);
      expect(cubit.state.employees.map((employee) => employee.id), <int>[8, 9]);
    },
  );

  test(
    'fetchAllRecordsForExport combines all pages for active filters',
    () async {
      final _FakeOverviewRepository repository = _FakeOverviewRepository((
        Map<String, dynamic> request,
      ) async {
        final int page = request['page'] as int;
        return Right<Failure, AttendanceOverviewEntity>(
          page == 1
              ? _page(
                  records: <AttendanceOverviewRecordEntity>[
                    _record(1, 'Ali Hassan', '2026-12-09'),
                  ],
                  currentPage: 1,
                  lastPage: 2,
                  total: 2,
                )
              : _page(
                  records: <AttendanceOverviewRecordEntity>[
                    _record(2, 'Maryam Tarek', '2026-12-09'),
                  ],
                  currentPage: 2,
                  lastPage: 2,
                  total: 2,
                ),
        );
      });
      final AttendanceOverviewCubit cubit = _cubit(repository, fixedNow);
      addTearDown(cubit.close);

      await cubit.load(languageCode: 'en');
      repository.calls.clear();

      final Either<Failure, AttendanceOverviewEntity> exportResult = await cubit
          .fetchAllRecordsForExport(languageCode: 'en');

      expect(exportResult.isRight(), isTrue);
      final AttendanceOverviewEntity exported = exportResult.getOrElse(
        () => throw StateError('Expected export data'),
      );
      expect(exported.records.map((r) => r.employee.id), <int>[1, 2]);
      // Page 1 was reused from state.data; only page 2 had to be fetched.
      expect(repository.calls, hasLength(1));
      expect(repository.calls.single['page'], 2);

      // Exporting a different preset range fetches from page 1 without
      // mutating the visible screen filters.
      repository.calls.clear();
      final Either<Failure, AttendanceOverviewEntity> customExport = await cubit
          .fetchAllRecordsForExport(
            languageCode: 'en',
            fromDate: '2026-11-25',
            toDate: '2026-12-09',
          );
      expect(customExport.isRight(), isTrue);
      expect(repository.calls, hasLength(2));
      expect(repository.calls.first['fromDate'], '2026-11-25');
      expect(repository.calls.first['toDate'], '2026-12-09');
      expect(repository.calls.first['page'], 1);
      expect(cubit.state.fromDate, '2026-12-09');
      expect(cubit.state.toDate, '2026-12-09');
    },
  );
}

AttendanceOverviewCubit _cubit(
  _FakeOverviewRepository repository,
  DateTime now,
) => AttendanceOverviewCubit(
  GetAttendanceOverviewUseCase(repository),
  now: () => now,
);

class _FakeOverviewRepository implements AttendanceOverviewRepository {
  _FakeOverviewRepository(this.respond);

  final Future<Either<Failure, AttendanceOverviewEntity>> Function(
    Map<String, dynamic> request,
  )
  respond;
  final List<Map<String, dynamic>> calls = <Map<String, dynamic>>[];

  @override
  Future<Either<Failure, AttendanceOverviewEntity>> getOverview({
    required String fromDate,
    required String toDate,
    String status = 'all',
    int? employeeId,
    int? branchId,
    int page = 1,
    int perPage = 15,
    required String languageCode,
  }) {
    final Map<String, dynamic> request = <String, dynamic>{
      'fromDate': fromDate,
      'toDate': toDate,
      'status': status,
      'employeeId': employeeId,
      'branchId': branchId,
      'page': page,
      'perPage': perPage,
      'languageCode': languageCode,
    };
    calls.add(request);
    return respond(request);
  }
}

AttendanceOverviewEntity _page({
  List<AttendanceOverviewRecordEntity> records =
      const <AttendanceOverviewRecordEntity>[],
  int? employeeId,
  String status = 'all',
  int currentPage = 1,
  int lastPage = 1,
  int? total,
}) => AttendanceOverviewEntity(
  records: records,
  summary: const AttendanceOverviewSummaryEntity(
    totalRecords: 1,
    presentCount: 1,
    inProgressCount: null,
    lateCount: null,
    absentCount: null,
    leaveCount: null,
    permissionCount: null,
    totalDelayMinutes: null,
    totalWorkMinutes: null,
    totalWorkHours: null,
    formattedWorkTime: null,
    formattedDelayTime: null,
  ),
  pagination: AttendanceOverviewPaginationEntity(
    currentPage: currentPage,
    lastPage: lastPage,
    perPage: 15,
    total: total ?? records.length,
  ),
  filters: AttendanceOverviewFiltersEntity(
    fromDate: '2026-12-01',
    toDate: '2026-12-09',
    status: status,
    employeeId: employeeId?.toString(),
    branchId: null,
  ),
);

AttendanceOverviewRecordEntity _record(
  int employeeId,
  String name,
  String date,
) => AttendanceOverviewRecordEntity(
  date: date,
  dayName: null,
  status: 'present',
  statusLabel: 'Present',
  employee: AttendanceOverviewEmployeeEntity(
    id: employeeId,
    uuid: null,
    name: name,
    email: null,
    employeeCode: 'EMP-${employeeId.toString().padLeft(4, '0')}',
    role: null,
    branchName: null,
  ),
  checkIn: null,
  checkOut: null,
  checkInTime: null,
  checkOutTime: null,
  delayMinutes: null,
  workMinutes: null,
  workHours: null,
  hourlyDetails: null,
  note: null,
);
