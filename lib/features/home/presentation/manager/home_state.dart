import 'package:serv5_hub/features/attendance/domain/entities/attendance_entity.dart';

enum HomeGreetingPeriod { morning, afternoon, evening }

HomeGreetingPeriod greetingPeriodFor(DateTime now) {
  final int hour = now.hour;
  if (hour >= 5 && hour < 12) return HomeGreetingPeriod.morning;
  if (hour >= 12 && hour < 18) return HomeGreetingPeriod.afternoon;
  return HomeGreetingPeriod.evening;
}

class HomeState {
  const HomeState({
    this.hasAttendance = false,
    this.isCheckedIn = false,
    this.checkInTime,
    this.checkOutTime,
    this.attendanceRecord,
    this.workingDuration = Duration.zero,
    this.elapsedSinceSync = Duration.zero,
    this.userName,
    this.userRole,
    this.greetingPeriod = HomeGreetingPeriod.morning,
  });

  final bool hasAttendance;
  final bool isCheckedIn;
  bool get isCheckedOut => hasAttendance && !isCheckedIn;
  final DateTime? checkInTime;
  final DateTime? checkOutTime;
  final AttendanceEntity? attendanceRecord;
  final Duration workingDuration;
  final Duration elapsedSinceSync;
  final String? userName;
  final String? userRole;
  final HomeGreetingPeriod greetingPeriod;

  int? get liveRemainingSeconds {
    final AttendanceEntity? record = attendanceRecord;
    if (record == null) return null;
    if (record.remainingSeconds != null) {
      final int left = record.remainingSeconds! - elapsedSinceSync.inSeconds;
      return left > 0 ? left : 0;
    }
    if (record.checkoutEligibleAt != null) {
      final int left = record.checkoutEligibleAt!
          .difference(DateTime.now())
          .inSeconds;
      return left > 0 ? left : 0;
    }
    return null;
  }

  bool get effectiveCanCheckOut {
    final AttendanceEntity? record = attendanceRecord;
    if (record == null) return false;
    if (record.canCheckOut == true) return true;
    if (record.checkoutReason == 'minimum_work_duration_not_completed') {
      final int? left = liveRemainingSeconds;
      if (left != null && left <= 0) return true;
    }
    return false;
  }

  HomeState copyWith({
    bool? hasAttendance,
    bool? isCheckedIn,
    DateTime? checkInTime,
    bool clearCheckInTime = false,
    DateTime? checkOutTime,
    bool clearCheckOutTime = false,
    AttendanceEntity? attendanceRecord,
    bool clearAttendanceRecord = false,
    Duration? workingDuration,
    Duration? elapsedSinceSync,
    String? userName,
    bool clearUserName = false,
    String? userRole,
    bool clearUserRole = false,
    HomeGreetingPeriod? greetingPeriod,
  }) {
    return HomeState(
      hasAttendance: hasAttendance ?? this.hasAttendance,
      isCheckedIn: isCheckedIn ?? this.isCheckedIn,
      checkInTime: clearCheckInTime ? null : checkInTime ?? this.checkInTime,
      checkOutTime: clearCheckOutTime
          ? null
          : checkOutTime ?? this.checkOutTime,
      attendanceRecord: clearAttendanceRecord
          ? null
          : attendanceRecord ?? this.attendanceRecord,
      workingDuration: workingDuration ?? this.workingDuration,
      elapsedSinceSync: elapsedSinceSync ?? this.elapsedSinceSync,
      userName: clearUserName ? null : userName ?? this.userName,
      userRole: clearUserRole ? null : userRole ?? this.userRole,
      greetingPeriod: greetingPeriod ?? this.greetingPeriod,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HomeState &&
          hasAttendance == other.hasAttendance &&
          isCheckedIn == other.isCheckedIn &&
          checkInTime == other.checkInTime &&
          checkOutTime == other.checkOutTime &&
          attendanceRecord == other.attendanceRecord &&
          workingDuration == other.workingDuration &&
          elapsedSinceSync == other.elapsedSinceSync &&
          userName == other.userName &&
          userRole == other.userRole &&
          greetingPeriod == other.greetingPeriod;

  @override
  int get hashCode => Object.hash(
    hasAttendance,
    isCheckedIn,
    checkInTime,
    checkOutTime,
    attendanceRecord,
    workingDuration,
    elapsedSinceSync,
    userName,
    userRole,
    greetingPeriod,
  );
}
