class AttendanceDelayDetailsEntity {
  const AttendanceDelayDetailsEntity({
    this.totalMinutes,
    this.hours,
    this.minutes,
    this.formatted,
    this.formattedEn,
    this.formattedAr,
  });

  final int? totalMinutes;
  final int? hours;
  final int? minutes;
  final String? formatted;
  final String? formattedEn;
  final String? formattedAr;

  factory AttendanceDelayDetailsEntity.fromJson(Map<String, dynamic> json) {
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

  String? localized(String languageCode) {
    if (languageCode == 'ar') {
      return _firstNonEmpty(<String?>[formattedAr, formatted, formattedEn]);
    }
    return _firstNonEmpty(<String?>[formattedEn, formatted, formattedAr]);
  }

  static String? _firstNonEmpty(List<String?> values) {
    for (final String? value in values) {
      if (value != null && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }
}
