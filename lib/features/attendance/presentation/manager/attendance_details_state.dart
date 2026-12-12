import '../../domain/entities/attendance_history_entity.dart';

class AttendanceDetailsState {
  const AttendanceDetailsState({
    this.isCheckedIn = false,
    this.checkInTime,
    this.checkOutTime,
    this.workingDuration = Duration.zero,
    this.formattedDate,
    this.statusLabel,
    this.delayMinutes,
    this.isAuthenticated = false,
    this.userRole,
    this.showHistory = false,
    this.historyPage,
    this.isHistoryLoading = false,
    this.historyErrorMessage,
    this.hasLoadedHistory = false,
    this.selectedHistoryMonth,
    this.selectedHistoryStatus = 'all',
    this.historyFromDate,
    this.historyToDate,
  });

  final bool isCheckedIn;
  final DateTime? checkInTime;
  final DateTime? checkOutTime;
  final Duration workingDuration;
  final String? formattedDate;
  final String? statusLabel;
  final int? delayMinutes;
  final bool isAuthenticated;
  final String? userRole;
  final bool showHistory;
  final AttendanceHistoryPageEntity? historyPage;
  final bool isHistoryLoading;
  final String? historyErrorMessage;
  final bool hasLoadedHistory;
  final String? selectedHistoryMonth;
  final String selectedHistoryStatus;
  final String? historyFromDate;
  final String? historyToDate;

  AttendanceDetailsState copyWith({
    Duration? workingDuration,
    bool? showHistory,
    AttendanceHistoryPageEntity? historyPage,
    bool clearHistoryPage = false,
    bool? isHistoryLoading,
    String? historyErrorMessage,
    bool clearHistoryErrorMessage = false,
    bool? hasLoadedHistory,
    String? selectedHistoryMonth,
    bool clearSelectedHistoryMonth = false,
    String? selectedHistoryStatus,
    String? historyFromDate,
    bool clearHistoryFromDate = false,
    String? historyToDate,
    bool clearHistoryToDate = false,
  }) {
    return AttendanceDetailsState(
      isCheckedIn: isCheckedIn,
      checkInTime: checkInTime,
      checkOutTime: checkOutTime,
      workingDuration: workingDuration ?? this.workingDuration,
      formattedDate: formattedDate,
      statusLabel: statusLabel,
      delayMinutes: delayMinutes,
      isAuthenticated: isAuthenticated,
      userRole: userRole,
      showHistory: showHistory ?? this.showHistory,
      historyPage: clearHistoryPage ? null : historyPage ?? this.historyPage,
      isHistoryLoading: isHistoryLoading ?? this.isHistoryLoading,
      historyErrorMessage: clearHistoryErrorMessage
          ? null
          : historyErrorMessage ?? this.historyErrorMessage,
      hasLoadedHistory: hasLoadedHistory ?? this.hasLoadedHistory,
      selectedHistoryMonth: clearSelectedHistoryMonth
          ? null
          : selectedHistoryMonth ?? this.selectedHistoryMonth,
      selectedHistoryStatus:
          selectedHistoryStatus ?? this.selectedHistoryStatus,
      historyFromDate: clearHistoryFromDate
          ? null
          : historyFromDate ?? this.historyFromDate,
      historyToDate: clearHistoryToDate
          ? null
          : historyToDate ?? this.historyToDate,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AttendanceDetailsState &&
          isCheckedIn == other.isCheckedIn &&
          checkInTime == other.checkInTime &&
          checkOutTime == other.checkOutTime &&
          workingDuration == other.workingDuration &&
          formattedDate == other.formattedDate &&
          statusLabel == other.statusLabel &&
          delayMinutes == other.delayMinutes &&
          isAuthenticated == other.isAuthenticated &&
          userRole == other.userRole &&
          showHistory == other.showHistory &&
          historyPage == other.historyPage &&
          isHistoryLoading == other.isHistoryLoading &&
          historyErrorMessage == other.historyErrorMessage &&
          hasLoadedHistory == other.hasLoadedHistory &&
          selectedHistoryMonth == other.selectedHistoryMonth &&
          selectedHistoryStatus == other.selectedHistoryStatus &&
          historyFromDate == other.historyFromDate &&
          historyToDate == other.historyToDate;

  @override
  int get hashCode => Object.hash(
    isCheckedIn,
    checkInTime,
    checkOutTime,
    workingDuration,
    formattedDate,
    statusLabel,
    delayMinutes,
    isAuthenticated,
    userRole,
    showHistory,
    historyPage,
    isHistoryLoading,
    historyErrorMessage,
    hasLoadedHistory,
    selectedHistoryMonth,
    selectedHistoryStatus,
    historyFromDate,
    historyToDate,
  );
}
