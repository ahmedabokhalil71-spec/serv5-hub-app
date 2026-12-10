import 'attendance_delay_details_entity.dart';
import 'attendance_location_entity.dart';
import 'branch_entity.dart';

class AttendanceEntity {
  const AttendanceEntity({
    this.id,
    this.message,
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

  final int? id;
  final String? message;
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
  final AttendanceLocationEntity? checkInLocation;
  final AttendanceLocationEntity? checkOutLocation;
  final double? checkInDistanceMeters;
  final double? checkOutDistanceMeters;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final BranchEntity? branch;
  final bool? canCheckOut;
  final String? checkoutReason;
  final DateTime? checkoutEligibleAt;
  final int? remainingSeconds;
  final bool? isWorkingNow;
  final DateTime? timerStart;
  final int? elapsedSeconds;
  final String? formattedElapsed;
  final String? earlyCheckoutStatus;

  bool get isCheckedIn =>
      isWorkingNow ?? (checkInTime != null && checkOutTime == null);

  bool get isComplete => checkInTime != null && checkOutTime != null;

  bool get isEarlyCheckoutApproved =>
      checkoutReason == 'super_admin_approved_early_checkout';

  String? localizedFormattedDate(String languageCode) {
    if (languageCode == 'ar') {
      if (formattedDateAr != null && formattedDateAr!.trim().isNotEmpty) {
        return formattedDateAr!.trim();
      }
      if (formattedDateEn != null && formattedDateEn!.trim().isNotEmpty) {
        return formattedDateEn!.trim();
      }
      return null;
    }
    if (formattedDateEn != null && formattedDateEn!.trim().isNotEmpty) {
      return formattedDateEn!.trim();
    }
    if (formattedDateAr != null && formattedDateAr!.trim().isNotEmpty) {
      return formattedDateAr!.trim();
    }
    return null;
  }

  String? localizedDelay(String languageCode) {
    final String? fromDetails = delayDetails?.localized(languageCode);
    if (fromDetails != null && fromDetails.isNotEmpty) return fromDetails;
    final String? formatted = delayFormatted?.trim();
    if (formatted != null && formatted.isNotEmpty) return formatted;
    return null;
  }
}
