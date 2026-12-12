class EarlyCheckoutRequestEntity {
  const EarlyCheckoutRequestEntity({
    required this.attendanceId,
    required this.employeeName,
    this.employeeCode,
    this.branchName,
    this.date,
    this.checkIn,
    this.reason,
    this.status,
    this.requestedAt,
    this.decisionReason,
  });

  final String attendanceId;
  final String employeeName;
  final String? employeeCode;
  final String? branchName;
  final String? date;
  final String? checkIn;
  final String? reason;
  final String? status;
  final String? requestedAt;
  final String? decisionReason;

  bool get isPending {
    final String normalized = (status ?? 'pending').trim().toLowerCase();
    return normalized == 'pending' ||
        normalized == 'requested' ||
        normalized == 'waiting';
  }
}

class EarlyCheckoutActionResultEntity {
  const EarlyCheckoutActionResultEntity({this.message, this.status});

  final String? message;
  final String? status;
}
