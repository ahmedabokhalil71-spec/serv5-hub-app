import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

/// Formats [time] as a localized 12-hour clock value, e.g. `9:05 AM` or
/// `9:05 م`.
///
/// This is the single time-of-day formatter shared by the app so attendance,
/// requests, and other flows display times the same way regardless of the
/// device 12/24-hour setting.
String formatTimeOfDay(TimeOfDay time) {
  final int hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
  final String minute = time.minute.toString().padLeft(2, '0');
  final String period =
      (time.period == DayPeriod.pm ? 'attendance.pm' : 'attendance.am').tr();
  return '$hour:$minute $period';
}

