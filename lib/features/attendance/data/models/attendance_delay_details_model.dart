import '../../domain/entities/attendance_delay_details_entity.dart';

class AttendanceDelayDetailsModel {
  const AttendanceDelayDetailsModel._();

  static AttendanceDelayDetailsEntity fromJson(Map<String, dynamic> json) {
    int? readInt(dynamic raw) {
      if (raw is int) return raw;
      if (raw is num) return raw.toInt();
      return raw is String ? int.tryParse(raw.trim()) : null;
    }

    String? readString(dynamic raw) {
      final String? value = raw is String ? raw.trim() : null;
      return value == null || value.isEmpty ? null : value;
    }

    return AttendanceDelayDetailsEntity(
      totalMinutes: readInt(json['total_minutes']),
      hours: readInt(json['hours']),
      minutes: readInt(json['minutes']),
      formatted: readString(json['formatted']),
      formattedEn: readString(json['formatted_en']),
      formattedAr: readString(json['formatted_ar']),
    );
  }
}
