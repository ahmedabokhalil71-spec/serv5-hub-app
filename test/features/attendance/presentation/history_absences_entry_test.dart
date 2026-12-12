import 'package:flutter_test/flutter_test.dart';
import 'package:serv5_hub/features/attendance/presentation/view/widgets/attendance_overview_entry.dart';
import 'package:serv5_hub/features/attendance/presentation/view/widgets/early_checkout_requests_entry.dart';
import 'package:serv5_hub/features/attendance/presentation/view/widgets/history_absences_entry.dart';

void main() {
  test('History absences and overview entries allow admin and super_admin', () {
    expect(HistoryAbsencesEntry.isVisibleForRole('super_admin'), isTrue);
    expect(HistoryAbsencesEntry.isVisibleForRole('admin'), isTrue);
    expect(HistoryAbsencesEntry.isVisibleForRole('employee'), isFalse);
    expect(HistoryAbsencesEntry.isVisibleForRole('hr'), isFalse);
    expect(HistoryAbsencesEntry.isVisibleForRole(null), isFalse);

    expect(AttendanceOverviewEntry.isVisibleForRole('super_admin'), isTrue);
    expect(AttendanceOverviewEntry.isVisibleForRole('admin'), isTrue);
    expect(AttendanceOverviewEntry.isVisibleForRole('employee'), isFalse);
  });

  test('Early checkout requests entry is limited to super_admin only', () {
    expect(EarlyCheckoutRequestsEntry.isVisibleForRole('super_admin'), isTrue);
    expect(EarlyCheckoutRequestsEntry.isVisibleForRole('admin'), isFalse);
    expect(EarlyCheckoutRequestsEntry.isVisibleForRole('employee'), isFalse);
    expect(EarlyCheckoutRequestsEntry.isVisibleForRole(null), isFalse);
  });
}
