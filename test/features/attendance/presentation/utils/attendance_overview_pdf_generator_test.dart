import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:serv5_hub/features/attendance/domain/entities/attendance_overview_entity.dart';
import 'package:serv5_hub/features/attendance/presentation/utils/attendance_overview_pdf_generator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('buildFileName formats single day, range, and employee code', () {
    expect(
      AttendanceOverviewPdfGenerator.buildFileName(
        fromDate: '2026-12-12',
        toDate: '2026-12-12',
      ),
      'attendance_report_2026-12-12.pdf',
    );
    expect(
      AttendanceOverviewPdfGenerator.buildFileName(
        fromDate: '2026-12-01',
        toDate: '2026-12-12',
      ),
      'attendance_report_2026-12-01_to_2026-12-12.pdf',
    );
    expect(
      AttendanceOverviewPdfGenerator.buildFileName(
        fromDate: '2026-12-01',
        toDate: '2026-12-12',
        employee: _employee(id: 2, name: 'Maryam Tarek', code: 'EMP-0002'),
      ),
      'attendance_report_2026-12-01_to_2026-12-12_EMP-0002.pdf',
    );
  });

  test('generate produces valid PDF bytes in English and Arabic', () async {
    final AttendanceOverviewEntity data = _sampleOverview(
      records: <AttendanceOverviewRecordEntity>[
        _sampleRecord(
          date: '2026-12-12',
          status: 'present',
          employee: _employee(id: 1, name: 'علي حسن', code: 'EMP-0001'),
        ),
        _sampleRecord(
          date: '2026-12-12',
          status: 'late',
          employee: _employee(id: 2, name: 'Maryam Tarek', code: 'EMP-0002'),
          delayMinutes: 15,
        ),
      ],
    );

    final Uint8List enBytes = await AttendanceOverviewPdfGenerator.generate(
      data: data,
      fromDate: '2026-12-12',
      toDate: '2026-12-12',
      statusKey: 'all',
      languageCode: 'en',
      generatedAt: DateTime(2026, 12, 12, 12, 30),
    );
    expect(enBytes.length, greaterThan(500));
    expect(ascii.decode(enBytes.sublist(0, 5)), '%PDF-');

    final Uint8List arBytes = await AttendanceOverviewPdfGenerator.generate(
      data: data,
      fromDate: '2026-12-01',
      toDate: '2026-12-12',
      statusKey: 'late',
      languageCode: 'ar',
      selectedEmployee: _employee(id: 1, name: 'علي حسن', code: 'EMP-0001'),
      generatedAt: DateTime(2026, 12, 12, 12, 30),
    );
    expect(arBytes.length, greaterThan(500));
    expect(ascii.decode(arBytes.sublist(0, 5)), '%PDF-');
  });

  test('generate handles empty records cleanly', () async {
    final Uint8List bytes = await AttendanceOverviewPdfGenerator.generate(
      data: _sampleOverview(records: const <AttendanceOverviewRecordEntity>[]),
      fromDate: '2026-12-12',
      toDate: '2026-12-12',
      statusKey: 'all',
      languageCode: 'ar',
    );
    expect(bytes.length, greaterThan(500));
    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
  });

  test(
    'shouldAggregateByEmployee applies only to multi-day company reports',
    () {
      final AttendanceOverviewEntity companyData = _sampleOverview(
        records: const <AttendanceOverviewRecordEntity>[],
      );
      final AttendanceOverviewEmployeeEntity ali = _employee(
        id: 1,
        name: 'Ali Hassan',
        code: 'EMP-0001',
      );

      expect(
        AttendanceOverviewPdfGenerator.shouldAggregateByEmployee(
          fromDate: '2026-11-12',
          toDate: '2026-12-12',
          data: companyData,
        ),
        isTrue,
      );
      expect(
        AttendanceOverviewPdfGenerator.shouldAggregateByEmployee(
          fromDate: '2026-12-12',
          toDate: '2026-12-12',
          data: companyData,
        ),
        isFalse,
      );
      expect(
        AttendanceOverviewPdfGenerator.shouldAggregateByEmployee(
          fromDate: '2026-11-12',
          toDate: '2026-12-12',
          data: companyData,
          selectedEmployee: ali,
        ),
        isFalse,
      );
    },
  );

  test('aggregateByEmployee merges multi-day records into one row per employee', () async {
    final AttendanceOverviewEmployeeEntity ali = _employee(
      id: 1,
      name: 'Ali Hassan',
      code: 'EMP-0001',
    );
    final AttendanceOverviewEmployeeEntity maryam = _employee(
      id: 2,
      name: 'Maryam Tarek',
      code: 'EMP-0002',
    );
    final List<AttendanceOverviewRecordEntity> records =
        <AttendanceOverviewRecordEntity>[
          _sampleRecord(date: '2026-12-01', status: 'present', employee: ali),
          _sampleRecord(
            date: '2026-12-02',
            status: 'late',
            employee: ali,
            delayMinutes: 25,
          ),
          _sampleRecord(date: '2026-12-03', status: 'absent', employee: ali),
          _sampleRecord(date: '2026-12-01', status: 'leave', employee: maryam),
          _sampleRecord(
            date: '2026-12-02',
            status: 'permission',
            employee: maryam,
            delayMinutes: 10,
          ),
        ];

    final List<AttendanceEmployeeReportRow> rows =
        AttendanceOverviewPdfGenerator.aggregateByEmployee(records);

    expect(rows, hasLength(2));
    expect(rows[0].employee.id, 1);
    expect(rows[0].presentCount, 1);
    expect(rows[0].lateCount, 1);
    expect(rows[0].absentCount, 1);
    expect(rows[0].totalDelayMinutes, 25);
    expect(rows[0].totalWorkMinutes, 1440);

    expect(rows[1].employee.id, 2);
    expect(rows[1].leaveCount, 1);
    expect(rows[1].permissionCount, 1);
    expect(rows[1].totalDelayMinutes, 10);

    // Multi-day company PDF renders cleanly using the aggregated summary table.
    final Uint8List arBytes = await AttendanceOverviewPdfGenerator.generate(
      data: _sampleOverview(records: records),
      fromDate: '2026-12-01',
      toDate: '2026-12-30',
      statusKey: 'all',
      languageCode: 'ar',
    );
    expect(arBytes.length, greaterThan(500));
    expect(ascii.decode(arBytes.sublist(0, 5)), '%PDF-');
  });

  test('shouldAggregateByEmployee applies only to multi-day company reports', () {
    final AttendanceOverviewEntity companyData = _sampleOverview(
      records: const <AttendanceOverviewRecordEntity>[],
    );
    final AttendanceOverviewEmployeeEntity ali = _employee(
      id: 1,
      name: 'Ali Hassan',
      code: 'EMP-0001',
    );

    expect(
      AttendanceOverviewPdfGenerator.shouldAggregateByEmployee(
        fromDate: '2026-11-12',
        toDate: '2026-12-12',
        data: companyData,
      ),
      isTrue,
    );
    expect(
      AttendanceOverviewPdfGenerator.shouldAggregateByEmployee(
        fromDate: '2026-12-12',
        toDate: '2026-12-12',
        data: companyData,
      ),
      isFalse,
    );
    expect(
      AttendanceOverviewPdfGenerator.shouldAggregateByEmployee(
        fromDate: '2026-11-12',
        toDate: '2026-12-12',
        data: companyData,
        selectedEmployee: ali,
      ),
      isFalse,
    );
  });

  test(
    'aggregateByEmployee merges multi-day records into one row per employee',
    () async {
      final AttendanceOverviewEmployeeEntity ali = _employee(
        id: 1,
        name: 'Ali Hassan',
        code: 'EMP-0001',
      );
      final AttendanceOverviewEmployeeEntity maryam = _employee(
        id: 2,
        name: 'Maryam Tarek',
        code: 'EMP-0002',
      );
      final List<AttendanceOverviewRecordEntity> records =
          <AttendanceOverviewRecordEntity>[
            _sampleRecord(date: '2026-12-01', status: 'present', employee: ali),
            _sampleRecord(
              date: '2026-12-02',
              status: 'late',
              employee: ali,
              delayMinutes: 25,
            ),
            _sampleRecord(date: '2026-12-03', status: 'absent', employee: ali),
            _sampleRecord(
              date: '2026-12-01',
              status: 'leave',
              employee: maryam,
            ),
            _sampleRecord(
              date: '2026-12-02',
              status: 'permission',
              employee: maryam,
              delayMinutes: 10,
            ),
          ];

      final List<AttendanceEmployeeReportRow> rows =
          AttendanceOverviewPdfGenerator.aggregateByEmployee(records);

      expect(rows, hasLength(2));
      expect(rows[0].employee.id, 1);
      expect(rows[0].presentCount, 1);
      expect(rows[0].lateCount, 1);
      expect(rows[0].absentCount, 1);
      expect(rows[0].totalDelayMinutes, 25);
      expect(rows[0].totalWorkMinutes, 1440);

      expect(rows[1].employee.id, 2);
      expect(rows[1].leaveCount, 1);
      expect(rows[1].permissionCount, 1);
      expect(rows[1].totalDelayMinutes, 10);

      // Multi-day company PDF renders cleanly using the aggregated summary table.
      final Uint8List arBytes = await AttendanceOverviewPdfGenerator.generate(
        data: _sampleOverview(records: records),
        fromDate: '2026-12-01',
        toDate: '2026-12-30',
        statusKey: 'all',
        languageCode: 'ar',
      );
      expect(arBytes.length, greaterThan(500));
      expect(ascii.decode(arBytes.sublist(0, 5)), '%PDF-');
    },
  );
}

AttendanceOverviewEmployeeEntity _employee({
  required int id,
  required String name,
  required String code,
}) => AttendanceOverviewEmployeeEntity(
  id: id,
  uuid: 'emp-$id',
  name: name,
  email: 'emp$id@serv5.test',
  employeeCode: code,
  role: 'employee',
  branchName: 'HQ',
);

AttendanceOverviewRecordEntity _sampleRecord({
  required String date,
  required String status,
  required AttendanceOverviewEmployeeEntity employee,
  int delayMinutes = 0,
}) => AttendanceOverviewRecordEntity(
  date: date,
  dayName: 'Saturday',
  status: status,
  statusLabel: status,
  employee: employee,
  checkIn: '09:00 AM',
  checkOut: '05:00 PM',
  checkInTime: null,
  checkOutTime: null,
  delayMinutes: delayMinutes,
  workMinutes: 480,
  workHours: 8,
  hourlyDetails: null,
  note: null,
);

AttendanceOverviewEntity _sampleOverview({
  required List<AttendanceOverviewRecordEntity> records,
}) => AttendanceOverviewEntity(
  records: records,
  summary: AttendanceOverviewSummaryEntity(
    totalRecords: records.length,
    presentCount: records.where((r) => r.status == 'present').length,
    inProgressCount: 0,
    lateCount: records.where((r) => r.status == 'late').length,
    absentCount: 0,
    leaveCount: 0,
    permissionCount: 0,
    totalDelayMinutes: 15,
    totalWorkMinutes: 480,
    totalWorkHours: 8,
    formattedWorkTime: '8h 00m',
    formattedDelayTime: '15 min',
  ),
  pagination: AttendanceOverviewPaginationEntity(
    currentPage: 1,
    lastPage: 1,
    perPage: 15,
    total: records.length,
  ),
  filters: const AttendanceOverviewFiltersEntity(
    fromDate: '2026-12-12',
    toDate: '2026-12-12',
    status: 'all',
    employeeId: null,
    branchId: null,
  ),
);
