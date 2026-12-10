import '../../domain/entities/attendance_delay_details_entity.dart';
import '../../domain/entities/attendance_overview_entity.dart';

class AttendanceOverviewModel {
  const AttendanceOverviewModel(this.entity);

  factory AttendanceOverviewModel.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> summary = _map(json['summary']);
    final Map<String, dynamic> meta = _map(json['meta']);
    final Map<String, dynamic> pagination = _map(meta['pagination']);
    final Map<String, dynamic> filters = _map(meta['filters']);
    final List<AttendanceOverviewRecordEntity> records =
        (json['data'] is List ? json['data'] as List : const <dynamic>[])
            .whereType<Map>()
            .map((Map item) => _record(Map<String, dynamic>.from(item)))
            .toList(growable: false);
    return AttendanceOverviewModel(
      AttendanceOverviewEntity(
        records: records,
        summary: AttendanceOverviewSummaryEntity(
          totalRecords: _nullableInt(summary['total_records']),
          presentCount: _nullableInt(summary['present_count']),
          inProgressCount: _nullableInt(summary['in_progress_count']),
          lateCount: _nullableInt(summary['late_count']),
          absentCount: _nullableInt(summary['absent_count']),
          leaveCount: _nullableInt(summary['leave_count']),
          permissionCount: _nullableInt(summary['permission_count']),
          totalDelayMinutes: _nullableInt(summary['total_delay_minutes']),
          totalWorkMinutes: _nullableInt(summary['total_work_minutes']),
          totalWorkHours: _nullableDouble(summary['total_work_hours']),
          formattedWorkTime: _str(summary['formatted_work_time']),
          formattedDelayTime: _str(summary['formatted_delay_time']),
          delayFormatted: _str(summary['delay_formatted']),
          delayDetails: summary['delay_details'] is Map
              ? AttendanceDelayDetailsEntity.fromJson(
                  Map<String, dynamic>.from(summary['delay_details'] as Map),
                )
              : null,
        ),
        pagination: AttendanceOverviewPaginationEntity(
          currentPage: _nullableInt(pagination['current_page']),
          lastPage: _nullableInt(pagination['last_page']),
          perPage: _nullableInt(pagination['per_page']),
          total: _nullableInt(pagination['total']),
        ),
        filters: AttendanceOverviewFiltersEntity(
          fromDate: _str(filters['from_date']),
          toDate: _str(filters['to_date']),
          status: _str(filters['status']),
          employeeId: filters['employee_id']?.toString(),
          branchId: _nullableInt(filters['branch_id']),
        ),
      ),
    );
  }

  final AttendanceOverviewEntity entity;
  AttendanceOverviewEntity toEntity() => entity;
}

AttendanceOverviewRecordEntity _record(Map<String, dynamic> json) {
  final Map<String, dynamic> emp = _map(json['employee']);
  final Map<String, dynamic> branch = _map(emp['branch']);
  final dynamic rawHourly = json['hourly_details'];
  final Map<String, dynamic>? hourly = rawHourly is Map
      ? _map(rawHourly)
      : null;
  return AttendanceOverviewRecordEntity(
    date: _str(json['date']),
    dayName: _str(json['day_name']),
    status: _str(json['status']),
    statusLabel: _str(json['status_label']),
    employee: AttendanceOverviewEmployeeEntity(
      id: _nullableInt(emp['id']),
      uuid: _str(emp['uuid']),
      name: _str(emp['name']),
      email: _str(emp['email']),
      employeeCode: _str(emp['employee_code']),
      role: _str(emp['role']),
      branchName: _str(branch['name']),
    ),
    checkIn: _str(json['check_in']),
    checkOut: _str(json['check_out']),
    checkInTime: _str(json['check_in_time']),
    checkOutTime: _str(json['check_out_time']),
    delayMinutes: _nullableInt(json['delay_minutes']),
    delayFormatted: _str(json['delay_formatted']),
    delayDetails: json['delay_details'] is Map
        ? AttendanceDelayDetailsEntity.fromJson(
            Map<String, dynamic>.from(json['delay_details'] as Map),
          )
        : null,
    workMinutes: _nullableInt(json['work_minutes']),
    workHours: _nullableDouble(json['work_hours']),
    note: _str(json['note']),
    hourlyDetails: hourly == null ? null : _hourly(hourly),
  );
}

AttendanceHourlyDetailsEntity _hourly(Map<String, dynamic> json) =>
    AttendanceHourlyDetailsEntity(
      totalMinutes: _nullableInt(json['total_minutes']),
      totalHours: _nullableDouble(json['total_hours']),
      hours: _nullableInt(json['hours']),
      minutes: _nullableInt(json['minutes']),
      formatted: _str(json['formatted']),
      requiredDailyMinutes: _nullableInt(json['required_daily_minutes']),
      remainingMinutes: _nullableInt(json['remaining_minutes']),
      overtimeMinutes: _nullableInt(json['overtime_minutes']),
      overtimeHours: _nullableDouble(json['overtime_hours']),
      breakdown:
          (json['hourly_breakdown'] is List
                  ? json['hourly_breakdown'] as List
                  : const <dynamic>[])
              .whereType<Map>()
              .map((Map item) {
                final Map<String, dynamic> row = Map<String, dynamic>.from(
                  item,
                );
                return AttendanceHourlyBreakdownEntity(
                  hour: _nullableInt(row['hour']),
                  from: _str(row['from']),
                  to: _str(row['to']),
                  minutes: _nullableInt(row['minutes']),
                  status: _str(row['status']),
                );
              })
              .toList(growable: false),
    );

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
String? _str(dynamic value) => value is String ? value : null;
int? _nullableInt(dynamic value) {
  if (value is int) return value;
  if (value is num && value.isFinite && value == value.roundToDouble()) {
    return value.toInt();
  }
  if (value is String) return int.tryParse(value.trim());
  return null;
}

double? _nullableDouble(dynamic value) {
  final double? parsed = switch (value) {
    num number => number.toDouble(),
    String string => double.tryParse(string.trim()),
    _ => null,
  };
  return parsed != null && parsed.isFinite ? parsed : null;
}
