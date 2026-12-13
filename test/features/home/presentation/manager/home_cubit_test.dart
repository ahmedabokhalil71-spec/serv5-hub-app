import 'package:flutter_test/flutter_test.dart';
import 'package:serv5_hub/features/attendance/domain/entities/attendance_entity.dart';
import 'package:serv5_hub/features/attendance/domain/entities/branch_entity.dart';
import 'package:serv5_hub/features/attendance/presentation/manager/check_in_state.dart';
import 'package:serv5_hub/features/home/presentation/manager/home_cubit.dart';
import 'package:serv5_hub/features/home/presentation/manager/home_state.dart';

void main() {
  group('HomeCubit', () {
    test('restores active attendance and updates it after check-out', () async {
      final DateTime checkInTime = DateTime(2026, 11, 15, 9);
      DateTime currentTime = checkInTime.add(const Duration(minutes: 5));
      final AttendanceEntity attendance = AttendanceEntity(
        message: 'Checked in.',
        uuid: 'attendance-uuid',
        date: DateTime(2026, 11, 15),
        checkInTime: checkInTime,
        status: 'late',
        statusLabel: 'Late',
        delayMinutes: 5,
        checkInDistanceMeters: 24.15,
        branch: const BranchEntity(name: 'Main branch', code: 'CAI-01'),
      );
      final HomeCubit cubit = HomeCubit(now: () => currentTime);
      addTearDown(cubit.close);

      cubit.recordAttendance(attendance);

      expect(cubit.state.isCheckedIn, isTrue);
      expect(cubit.state.checkInTime, checkInTime);
      expect(cubit.state.attendanceRecord, same(attendance));
      expect(cubit.state.workingDuration, const Duration(minutes: 5));

      currentTime = checkInTime.add(const Duration(hours: 8));
      final AttendanceEntity checkedOut = AttendanceEntity(
        message: 'Checked out.',
        uuid: attendance.uuid,
        date: attendance.date,
        checkInTime: checkInTime,
        checkOutTime: currentTime,
        status: attendance.status,
        statusLabel: attendance.statusLabel,
        delayMinutes: attendance.delayMinutes,
        checkInDistanceMeters: attendance.checkInDistanceMeters,
        checkOutDistanceMeters: 31.7,
        branch: attendance.branch,
      );
      cubit.recordAttendance(checkedOut);

      expect(cubit.state.isCheckedIn, isFalse);
      expect(cubit.state.checkOutTime, currentTime);
      expect(cubit.state.attendanceRecord, same(checkedOut));
      expect(cubit.state.workingDuration, const Duration(hours: 8));
    });

    test('uses server working state and elapsed seconds', () {
      final DateTime checkInTime = DateTime(2026, 11, 15, 9);
      final HomeCubit cubit = HomeCubit(
        now: () => checkInTime.add(const Duration(hours: 3, minutes: 42)),
      );
      addTearDown(cubit.close);

      cubit.recordAttendance(
        AttendanceEntity(
          checkInTime: checkInTime,
          isWorkingNow: true,
          elapsedSeconds: 13338,
          canCheckOut: false,
          checkoutReason: 'minimum_work_duration_not_completed',
        ),
      );

      expect(cubit.state.isCheckedIn, isTrue);
      expect(cubit.state.workingDuration, const Duration(seconds: 13338));
      expect(cubit.state.attendanceRecord?.canCheckOut, isFalse);
      expect(
        cubit.state.attendanceRecord?.checkoutReason,
        'minimum_work_duration_not_completed',
      );
    });

    test('clears attendance when today has no record', () async {
      final HomeCubit cubit = HomeCubit();
      addTearDown(cubit.close);

      cubit.recordAttendance(
        AttendanceEntity(
          checkInTime: DateTime(2026, 11, 15, 9),
          branch: const BranchEntity(name: 'Main branch'),
        ),
      );
      cubit.recordAttendance(null);

      expect(cubit.state.isCheckedIn, isFalse);
      expect(cubit.state.checkInTime, isNull);
      expect(cubit.state.attendanceRecord, isNull);
      expect(cubit.state.workingDuration, Duration.zero);
    });

    test(
      'tracks successful actions when optional server times are missing',
      () {
        final HomeCubit cubit = HomeCubit();
        addTearDown(cubit.close);

        cubit.recordAttendance(
          const AttendanceEntity(),
          completedAction: AttendanceAction.checkIn,
        );
        expect(cubit.state.hasAttendance, isTrue);
        expect(cubit.state.isCheckedIn, isTrue);

        cubit.recordAttendance(
          const AttendanceEntity(),
          completedAction: AttendanceAction.checkOut,
        );
        expect(cubit.state.isCheckedIn, isFalse);
        expect(cubit.state.isCheckedOut, isTrue);
      },
    );

    test('keeps greeting name and time period through attendance updates', () {
      final HomeCubit cubit = HomeCubit(now: () => DateTime(2026, 11, 17, 15));
      addTearDown(cubit.close);
      cubit.setUserName('Ali Mohamed');

      expect(cubit.state.userName, 'Ali Mohamed');
      expect(cubit.state.greetingPeriod, HomeGreetingPeriod.afternoon);

      cubit.recordAttendance(null);

      expect(cubit.state.userName, 'Ali Mohamed');
      expect(cubit.state.greetingPeriod, HomeGreetingPeriod.afternoon);
    });

    test('normalizes and updates userRole through attendance updates', () {
      final HomeCubit cubit = HomeCubit(initialUserRole: '  Admin  ');
      addTearDown(cubit.close);

      expect(cubit.state.userRole, 'admin');

      cubit.setUserRole('SUPER_ADMIN');
      expect(cubit.state.userRole, 'super_admin');

      cubit.recordAttendance(null);
      expect(cubit.state.userRole, 'super_admin');

      cubit.setUserRole('   ');
      expect(cubit.state.userRole, isNull);
    });
  });
}
