import 'attendance_delay_details_entity.dart';

class AttendanceHistoryPageEntity {
  const AttendanceHistoryPageEntity({
    required this.summary,
    required this.records,
  });

  final AttendanceHistorySummaryEntity summary;
  final List<AttendanceHistoryDayEntity> records;

  bool get isEmpty => records.isEmpty;
}

class AttendanceHistoryDayEntity {
  const AttendanceHistoryDayEntity({
    this.date,
    this.dayName,
    this.dayDateLabel,
    this.dayDateLabelAr,
    this.timeRange,
    this.durationLabel,
    this.status,
    this.statusLabel,
    this.statusLabelAr,
    this.statusColor,
    this.statusBg,
    this.isOff = false,
    this.delayMinutes,
    this.delayFormatted,
    this.delayDetails,
  });

  final String? date;
  final String? dayName;
  final String? dayDateLabel;
  final String? dayDateLabelAr;
  final String? timeRange;
  final String? durationLabel;
  final String? status;
  final String? statusLabel;
  final String? statusLabelAr;
  final String? statusColor;
  final String? statusBg;
  final bool isOff;
  final int? delayMinutes;
  final String? delayFormatted;
  final AttendanceDelayDetailsEntity? delayDetails;
}

class AttendanceHistorySummaryEntity {
  const AttendanceHistorySummaryEntity({
    this.totalDays,
    this.presentDays,
    this.lateDays,
    this.absentDays,
    this.permissionDays,
    this.leaveDays,
    this.weekendDays,
    this.totalWorkHours,
    this.totalDelayMinutes,
    this.delayFormatted,
    this.delayDetails,
  });

  final num? totalDays;
  final num? presentDays;
  final num? lateDays;
  final num? absentDays;
  final num? permissionDays;
  final num? leaveDays;
  final num? weekendDays;
  final num? totalWorkHours;
  final num? totalDelayMinutes;
  final String? delayFormatted;
  final AttendanceDelayDetailsEntity? delayDetails;
}
