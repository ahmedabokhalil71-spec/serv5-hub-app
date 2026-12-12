import '../../domain/entities/attendance_history_entity.dart';
import 'attendance_delay_details_model.dart';

class AttendanceHistoryModel {
  const AttendanceHistoryModel(this.page);

  factory AttendanceHistoryModel.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> data = _map(json['data']);
    final Map<String, dynamic> summary = _map(
      data['summary'] ?? data['statistics'] ?? json['summary'],
    );

    final List<AttendanceHistoryDayEntity> records =
        _list(data['records'] ?? data['previous_days'] ?? json['records'])
            .map((dynamic item) {
              final Map<String, dynamic> day = _map(item);
              return AttendanceHistoryDayEntity(
                date: _string(day['date']),
                dayName: _string(day['day_name']),
                dayDateLabel: _string(day['day_date_label']),
                dayDateLabelAr: _string(day['day_date_label_ar']),
                timeRange: _string(day['time_range']),
                durationLabel: _string(day['duration_label']),
                status: _string(day['status']),
                statusLabel: _string(day['status_label']),
                statusLabelAr: _string(day['status_label_ar']),
                statusColor: _string(day['status_color']),
                statusBg: _string(day['status_bg']),
                isOff: _bool(day['is_off']),
                delayMinutes: _num(day['delay_minutes'])?.toInt(),
                delayFormatted: _string(day['delay_formatted']),
                delayDetails: day['delay_details'] is Map
                    ? AttendanceDelayDetailsModel.fromJson(
                        Map<String, dynamic>.from(day['delay_details'] as Map),
                      )
                    : null,
              );
            })
            .toList();

    return AttendanceHistoryModel(
      AttendanceHistoryPageEntity(
        summary: AttendanceHistorySummaryEntity(
          totalDays: _num(summary['total_days'] ?? summary['total_records']),
          presentDays: _num(
            summary['present_days'] ?? summary['present_count'],
          ),
          lateDays: _num(summary['late_days'] ?? summary['late_count']),
          absentDays: _num(summary['absent_days'] ?? summary['absent_count']),
          permissionDays: _num(
            summary['permission_days'] ?? summary['permission_count'],
          ),
          leaveDays: _num(summary['leave_days'] ?? summary['leave_count']),
          weekendDays: _num(
            summary['weekend_days'] ?? summary['weekend_count'],
          ),
          totalWorkHours: _num(summary['total_work_hours']),
          totalDelayMinutes: _num(summary['total_delay_minutes']),
          delayFormatted: _string(
            summary['delay_formatted'] ?? summary['formatted_delay_time'],
          ),
          delayDetails: summary['delay_details'] is Map
              ? AttendanceDelayDetailsModel.fromJson(
                  Map<String, dynamic>.from(summary['delay_details'] as Map),
                )
              : null,
        ),
        records: records,
      ),
    );
  }

  final AttendanceHistoryPageEntity page;

  AttendanceHistoryPageEntity toEntity() => page;
}

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

List<dynamic> _list(dynamic value) => value is List ? value : <dynamic>[];

String? _string(dynamic value) => value is String ? value : null;

bool _bool(dynamic value) => value is bool ? value : false;

num? _num(dynamic value) {
  if (value is num) return value;
  return value is String ? num.tryParse(value) : null;
}
