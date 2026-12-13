import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:serv5_hub/features/attendance/domain/entities/attendance_entity.dart';
import 'package:serv5_hub/features/attendance/presentation/manager/check_in_state.dart';

import 'home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  HomeCubit({DateTime Function()? now, String? initialUserRole})
    : _now = now ?? DateTime.now,
      super(
        HomeState(
          userRole: _normalizeRole(initialUserRole),
          greetingPeriod: greetingPeriodFor((now ?? DateTime.now)()),
        ),
      );

  static String? _normalizeRole(String? role) {
    final String? normalized = role?.trim().toLowerCase();
    return normalized == null || normalized.isEmpty ? null : normalized;
  }

  final DateTime Function() _now;
  Timer? _timer;
  Duration _elapsedBase = Duration.zero;
  DateTime? _elapsedCapturedAt;

  void setUserName(String name) {
    final String normalizedName = name.trim();
    if (normalizedName.isEmpty || normalizedName == state.userName) return;
    emit(state.copyWith(userName: normalizedName));
  }

  void setUserRole(String? role) {
    final String? normalizedRole = _normalizeRole(role);
    if (normalizedRole == state.userRole) return;
    emit(
      state.copyWith(
        userRole: normalizedRole,
        clearUserRole: normalizedRole == null,
      ),
    );
  }

  void refreshGreeting() {
    if (isClosed) return;
    final HomeGreetingPeriod currentPeriod = greetingPeriodFor(_now());
    if (currentPeriod != state.greetingPeriod) {
      emit(state.copyWith(greetingPeriod: currentPeriod));
    }
  }

  void recordAttendance(
    AttendanceEntity? attendance, {
    AttendanceAction? completedAction,
  }) {
    final DateTime currentNow = _now();
    final DateTime? checkInTime = attendance?.checkInTime;
    final DateTime? checkOutTime = attendance?.checkOutTime;
    final bool hasAttendance =
        checkInTime != null || checkOutTime != null || completedAction != null;
    final bool isCheckedIn = switch (completedAction) {
      AttendanceAction.checkIn => true,
      AttendanceAction.checkOut => false,
      null => attendance?.isCheckedIn ?? false,
    };
    final DateTime? endedAt = checkOutTime ?? (isCheckedIn ? currentNow : null);
    final Duration elapsed = checkInTime == null || endedAt == null
        ? Duration.zero
        : endedAt.difference(checkInTime);
    final int? elapsedSeconds = attendance?.elapsedSeconds;
    final Duration workingDuration = elapsedSeconds != null
        ? Duration(seconds: elapsedSeconds)
        : elapsed.isNegative
        ? Duration.zero
        : elapsed;
    _elapsedBase = workingDuration;
    _elapsedCapturedAt = currentNow;
    _timer?.cancel();
    emit(
      state.copyWith(
        hasAttendance: hasAttendance,
        isCheckedIn: isCheckedIn,
        checkInTime: checkInTime,
        clearCheckInTime: checkInTime == null,
        checkOutTime: checkOutTime,
        clearCheckOutTime: checkOutTime == null,
        attendanceRecord: attendance,
        clearAttendanceRecord: attendance == null,
        workingDuration: workingDuration,
        elapsedSinceSync: Duration.zero,
        greetingPeriod: greetingPeriodFor(currentNow),
      ),
    );
    if (!isCheckedIn || (checkInTime == null && elapsedSeconds == null)) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final DateTime? capturedAt = _elapsedCapturedAt;
      if (capturedAt == null || isClosed) return;
      final DateTime tickNow = _now();
      final Duration duration = tickNow.difference(capturedAt);
      final Duration safeDelta = duration.isNegative ? Duration.zero : duration;
      emit(
        state.copyWith(
          workingDuration: _elapsedBase + safeDelta,
          elapsedSinceSync: safeDelta,
          greetingPeriod: greetingPeriodFor(tickNow),
        ),
      );
    });
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
