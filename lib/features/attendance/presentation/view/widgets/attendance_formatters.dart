import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:serv5_hub/core/utils/time_formatters.dart';

String formatAttendanceTime(DateTime dateTime) =>
    formatTimeOfDay(TimeOfDay.fromDateTime(dateTime));

String formatAttendanceDuration(Duration duration) => 'attendance.duration'.tr(
  namedArgs: <String, String>{
    'hours': duration.inHours.toString(),
    'minutes': duration.inMinutes.remainder(60).toString().padLeft(2, '0'),
  },
);

String localizedAttendanceValue(
  BuildContext context,
  String? value,
  String? arabic,
  String? english,
  String fallback,
) {
  final String languageCode = context.locale.languageCode;
  if (languageCode == 'ar' && arabic != null && arabic.isNotEmpty) {
    return arabic;
  }
  if (languageCode == 'en' && english != null && english.isNotEmpty) {
    return english;
  }
  if (value != null && value.isNotEmpty) return value;
  return fallback;
}
