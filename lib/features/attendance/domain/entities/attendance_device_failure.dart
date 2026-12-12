import '../../../../core/failure/failures.dart';

enum AttendanceDeviceIssue {
  locationPermissionDenied,
  locationPermissionPermanentlyDenied,
  locationServiceDisabled,
  locationUnavailable,
  inaccurateLocation,
  mockLocationDetected,
  deviceIdUnavailable,
}

class AttendanceDeviceFailure extends Failure {
  AttendanceDeviceFailure(this.issue)
    : super('attendance.errors.${issue.name}');

  final AttendanceDeviceIssue issue;
}
