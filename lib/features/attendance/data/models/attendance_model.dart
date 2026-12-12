import '../../domain/entities/attendance_delay_details_entity.dart';
import '../../domain/entities/attendance_entity.dart';
import 'attendance_delay_details_model.dart';
import 'attendance_location_model.dart';
import 'branch_model.dart';

class AttendanceModel {
  const AttendanceModel({
    this.id,
    this.uuid,
    this.date,
    this.checkInTime,
    this.checkOutTime,
    this.status,
    this.statusLabel,
    this.delayMinutes,
    this.delayFormatted,
    this.delayDetails,
    this.formattedDateAr,
    this.formattedDateEn,
    this.dayNameAr,
    this.dayNameEn,
    this.checkInLocation,
    this.checkOutLocation,
    this.checkInDistanceMeters,
    this.checkOutDistanceMeters,
    this.createdAt,
    this.updatedAt,
    this.branch,
    this.canCheckOut,
    this.checkoutReason,
    this.checkoutEligibleAt,
    this.remainingSeconds,
    this.isWorkingNow,
    this.timerStart,
    this.elapsedSeconds,
    this.formattedElapsed,
    this.earlyCheckoutStatus,
  });

  factory AttendanceModel.fromJson(Map<String, dynamic> json) {
    final dynamic branch = json['branch'];
    final Map<String, dynamic>? workingCard = _mapValue(json['working_card']);
    final Map<String, dynamic>? attendanceDetails = _mapValue(
      json['attendance_details'],
    );
    final Map<String, dynamic>? header = _mapValue(json['header']);
    final Map<String, dynamic>? delayDetailsMap =
        _mapValue(json['delay_details']) ??
        _mapValue(_nestedValue(attendanceDetails, 'delay_details'));
    final AttendanceDelayDetailsEntity? delayDetails = delayDetailsMap == null
        ? null
        : AttendanceDelayDetailsModel.fromJson(delayDetailsMap);
    final Map<String, dynamic>? earlyCheckoutRequest =
        _mapValue(_nestedValue(workingCard, 'early_checkout_request')) ??
        _mapValue(_nestedValue(workingCard, 'early_checkout')) ??
        _mapValue(json['early_checkout_request']) ??
        _mapValue(json['early_checkout']);
    final DateTime? date =
        _dateTimeValue(json['date']) ??
        _dateTimeValue(_nestedValue(attendanceDetails, 'date'));

    return AttendanceModel(
      id: _integerValue(json['id']),
      uuid: _stringValue(json['uuid']),
      date: date,
      checkInTime:
          _dateTimeValue(json['check_in_time']) ??
          _dateTimeValue(_nestedValue(workingCard, 'timer_start')) ??
          _clockDateTime(json['check_in'], date),
      checkOutTime:
          _dateTimeValue(json['check_out_time']) ??
          _clockDateTime(json['check_out'], date),
      status:
          _stringValue(json['status']) ??
          _nestedString(attendanceDetails, 'attendance_status'),
      statusLabel:
          _stringValue(json['status_label']) ??
          _nestedString(attendanceDetails, 'attendance_status_label') ??
          _nestedString(attendanceDetails, 'attendance_status_label_ar'),
      delayMinutes:
          _integerValue(json['delay_minutes']) ??
          _integerValue(_nestedValue(attendanceDetails, 'delay_minutes')) ??
          delayDetails?.totalMinutes,
      delayFormatted:
          _stringValue(json['delay_formatted']) ??
          _nestedString(attendanceDetails, 'delay_formatted'),
      delayDetails: delayDetails,
      formattedDateAr:
          _nestedString(attendanceDetails, 'formatted_date_ar') ??
          _nestedString(header, 'formatted_date_ar'),
      formattedDateEn:
          _nestedString(attendanceDetails, 'formatted_date_en') ??
          _nestedString(header, 'formatted_date_en') ??
          _nestedString(header, 'formatted_date'),
      dayNameAr: _nestedString(attendanceDetails, 'day_name_ar'),
      dayNameEn: _nestedString(attendanceDetails, 'day_name_en'),
      checkInLocation: AttendanceLocationModel.fromValue(
        json['check_in_location'],
      ),
      checkOutLocation: AttendanceLocationModel.fromValue(
        json['check_out_location'],
      ),
      checkInDistanceMeters: _doubleValue(json['check_in_distance_meters']),
      checkOutDistanceMeters: _doubleValue(json['check_out_distance_meters']),
      createdAt: _dateTimeValue(json['created_at']),
      updatedAt: _dateTimeValue(json['updated_at']),
      branch: branch is Map
          ? BranchModel.fromJson(Map<String, dynamic>.from(branch))
          : _branchFromWorkingCard(workingCard),
      canCheckOut:
          _boolValue(_nestedValue(workingCard, 'can_check_out')) ??
          _boolValue(json['can_check_out']),
      checkoutReason:
          _nestedString(workingCard, 'checkout_reason') ??
          _stringValue(json['checkout_reason']),
      checkoutEligibleAt:
          _dateTimeValue(_nestedValue(workingCard, 'checkout_eligible_at')) ??
          _dateTimeValue(json['checkout_eligible_at']),
      remainingSeconds:
          _integerValue(_nestedValue(workingCard, 'remaining_seconds')) ??
          _integerValue(json['remaining_seconds']),
      isWorkingNow:
          _boolValue(_nestedValue(workingCard, 'is_working_now')) ??
          _boolValue(json['is_working_now']),
      timerStart:
          _dateTimeValue(_nestedValue(workingCard, 'timer_start')) ??
          _dateTimeValue(json['timer_start']),
      elapsedSeconds:
          _integerValue(_nestedValue(workingCard, 'elapsed_seconds')) ??
          _integerValue(json['elapsed_seconds']),
      formattedElapsed:
          _nestedString(workingCard, 'formatted_elapsed') ??
          _stringValue(json['formatted_elapsed']),
      earlyCheckoutStatus:
          _nestedString(workingCard, 'early_checkout_status') ??
          _stringValue(json['early_checkout_status']) ??
          _nestedString(earlyCheckoutRequest, 'status'),
    );
  }

  final int? id;
  final String? uuid;
  final DateTime? date;
  final DateTime? checkInTime;
  final DateTime? checkOutTime;
  final String? status;
  final String? statusLabel;
  final int? delayMinutes;
  final String? delayFormatted;
  final AttendanceDelayDetailsEntity? delayDetails;
  final String? formattedDateAr;
  final String? formattedDateEn;
  final String? dayNameAr;
  final String? dayNameEn;
  final AttendanceLocationModel? checkInLocation;
  final AttendanceLocationModel? checkOutLocation;
  final double? checkInDistanceMeters;
  final double? checkOutDistanceMeters;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final BranchModel? branch;
  final bool? canCheckOut;
  final String? checkoutReason;
  final DateTime? checkoutEligibleAt;
  final int? remainingSeconds;
  final bool? isWorkingNow;
  final DateTime? timerStart;
  final int? elapsedSeconds;
  final String? formattedElapsed;
  final String? earlyCheckoutStatus;

  AttendanceEntity toEntity({String? message}) => AttendanceEntity(
    id: id,
    message: message,
    uuid: uuid,
    date: date,
    checkInTime: checkInTime,
    checkOutTime: checkOutTime,
    status: status,
    statusLabel: statusLabel,
    delayMinutes: delayMinutes,
    delayFormatted: delayFormatted,
    delayDetails: delayDetails,
    formattedDateAr: formattedDateAr,
    formattedDateEn: formattedDateEn,
    dayNameAr: dayNameAr,
    dayNameEn: dayNameEn,
    checkInLocation: checkInLocation?.toEntity(),
    checkOutLocation: checkOutLocation?.toEntity(),
    checkInDistanceMeters: checkInDistanceMeters,
    checkOutDistanceMeters: checkOutDistanceMeters,
    createdAt: createdAt,
    updatedAt: updatedAt,
    branch: branch?.toEntity(),
    canCheckOut: canCheckOut,
    checkoutReason: checkoutReason,
    checkoutEligibleAt: checkoutEligibleAt,
    remainingSeconds: remainingSeconds,
    isWorkingNow: isWorkingNow,
    timerStart: timerStart,
    elapsedSeconds: elapsedSeconds,
    formattedElapsed: formattedElapsed,
    earlyCheckoutStatus: earlyCheckoutStatus,
  );
}

String? _stringValue(dynamic value) => value is String ? value : null;

bool? _boolValue(dynamic value) => value is bool ? value : null;

// Fix: Keep parsed API timestamps consistent with local display and routing.
DateTime? _dateTimeValue(dynamic value) =>
    value is String ? DateTime.tryParse(value)?.toLocal() : null;

Map<String, dynamic>? _mapValue(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : null;

dynamic _nestedValue(Map<String, dynamic>? map, String key) => map?[key];

String? _nestedString(Map<String, dynamic>? map, String key) =>
    _stringValue(_nestedValue(map, key));

DateTime? _clockDateTime(dynamic value, DateTime? date) {
  final String? text = _stringValue(value);
  if (text == null) return null;

  final String trimmed = text.trim();
  if (trimmed.isEmpty || trimmed.startsWith('--') || trimmed == '—') {
    return null;
  }

  final RegExpMatch? match = RegExp(r'^(\d{1,2}):(\d{2})(?:\s*([AaPp][Mm]))?$')
      .firstMatch(trimmed);
  if (match == null) return DateTime.tryParse(trimmed);

  final int? hour = int.tryParse(match.group(1)!);
  final int? minute = int.tryParse(match.group(2)!);
  if (hour == null || minute == null || hour > 23 || minute > 59) return null;

  final String? period = match.group(3)?.toUpperCase();
  int adjustedHour = hour;
  if (period == 'PM' && adjustedHour < 12) adjustedHour += 12;
  if (period == 'AM' && adjustedHour == 12) adjustedHour = 0;

  final DateTime base = date ?? DateTime.now();
  return DateTime(base.year, base.month, base.day, adjustedHour, minute);
}

BranchModel? _branchFromWorkingCard(Map<String, dynamic>? workingCard) {
  if (workingCard == null) return null;
  final String? branchInfo =
      _stringValue(workingCard['branch_info']) ??
      _stringValue(workingCard['branch_info_en']) ??
      _stringValue(workingCard['branch_info_ar']);
  if (branchInfo == null || branchInfo.trim().isEmpty) return null;
  return BranchModel(name: branchInfo);
}

int? _integerValue(dynamic value) {
  if (value is num) return value.toInt();
  return value is String ? int.tryParse(value.trim()) : null;
}

double? _doubleValue(dynamic value) {
  if (value is num) return value.toDouble();
  return value is String ? double.tryParse(value) : null;
}
