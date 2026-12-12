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
