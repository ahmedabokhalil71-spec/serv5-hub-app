import 'attendance_delay_details_entity.dart';

class AttendanceOverviewEntity {
  const AttendanceOverviewEntity({
    required this.records,
    required this.summary,
    required this.pagination,
    required this.filters,
  });

  final List<AttendanceOverviewRecordEntity> records;
  final AttendanceOverviewSummaryEntity summary;
  final AttendanceOverviewPaginationEntity pagination;
  final AttendanceOverviewFiltersEntity filters;

  bool get isEmployeeSpecific => filters.employeeId != null;

  int? get safeSummaryWorkMinutes =>
      isEmployeeSpecific ? summary.totalWorkMinutes : null;

  double? get safeSummaryWorkHours =>
      isEmployeeSpecific ? summary.totalWorkHours : null;

  String? get safeFormattedWorkTime =>
      isEmployeeSpecific ? summary.formattedWorkTime : null;
}

class AttendanceOverviewRecordEntity {
  const AttendanceOverviewRecordEntity({
    required this.date,
    required this.dayName,
    required this.status,
    required this.statusLabel,
    required this.employee,
    required this.checkIn,
    required this.checkOut,
    required this.checkInTime,
    required this.checkOutTime,
    required this.delayMinutes,
    this.delayFormatted,
    this.delayDetails,
    required this.workMinutes,
    required this.workHours,
    required this.hourlyDetails,
    required this.note,
  });

  final String? date, dayName, status, statusLabel, checkIn, checkOut;
  final String? checkInTime, checkOutTime, note;
  final AttendanceOverviewEmployeeEntity employee;
  final int? delayMinutes, workMinutes;
  final String? delayFormatted;
  final AttendanceDelayDetailsEntity? delayDetails;
  final double? workHours;
  final AttendanceHourlyDetailsEntity? hourlyDetails;
}

class AttendanceOverviewEmployeeEntity {
  const AttendanceOverviewEmployeeEntity({
    required this.id,
    required this.uuid,
    required this.name,
    required this.email,
    required this.employeeCode,
    required this.role,
    required this.branchName,
  });

  final int? id;
  final String? uuid, name, email, employeeCode, role, branchName;
}

class AttendanceHourlyDetailsEntity {
  const AttendanceHourlyDetailsEntity({
    required this.totalMinutes,
    required this.totalHours,
    required this.hours,
    required this.minutes,
    required this.formatted,
    required this.requiredDailyMinutes,
    required this.remainingMinutes,
    required this.overtimeMinutes,
    required this.overtimeHours,
    required this.breakdown,
  });

  final int? totalMinutes, hours, minutes, requiredDailyMinutes;
  final int? remainingMinutes, overtimeMinutes;
  final double? totalHours, overtimeHours;
  final String? formatted;
  final List<AttendanceHourlyBreakdownEntity> breakdown;
}

class AttendanceHourlyBreakdownEntity {
  const AttendanceHourlyBreakdownEntity({
    required this.hour,
    required this.from,
    required this.to,
    required this.minutes,
    required this.status,
  });

  final int? hour, minutes;
  final String? from, to, status;
}

class AttendanceOverviewSummaryEntity {
  const AttendanceOverviewSummaryEntity({
    required this.totalRecords,
    required this.presentCount,
    required this.inProgressCount,
    required this.lateCount,
    required this.absentCount,
    required this.leaveCount,
    required this.permissionCount,
    required this.totalDelayMinutes,
    required this.totalWorkMinutes,
    required this.totalWorkHours,
    required this.formattedWorkTime,
    required this.formattedDelayTime,
    this.delayFormatted,
    this.delayDetails,
  });

  final int? totalRecords,
      presentCount,
      inProgressCount,
      lateCount,
      absentCount;
  final int? leaveCount, permissionCount, totalDelayMinutes, totalWorkMinutes;
  final double? totalWorkHours;
  final String? formattedWorkTime, formattedDelayTime, delayFormatted;
  final AttendanceDelayDetailsEntity? delayDetails;
}

class AttendanceOverviewPaginationEntity {
  const AttendanceOverviewPaginationEntity({
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
  });

  final int? currentPage, lastPage, perPage, total;
}

class AttendanceOverviewFiltersEntity {
  const AttendanceOverviewFiltersEntity({
    required this.fromDate,
    required this.toDate,
    required this.status,
    required this.employeeId,
    required this.branchId,
  });

  final String? fromDate, toDate, status;
  final String? employeeId;
  final int? branchId;
}
