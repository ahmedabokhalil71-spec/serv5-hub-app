import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import '../../../../core/navigation/app_routes.dart';
import '../../../../core/navigation/navigation_context_extension.dart';
import '../manager/attendance_details_cubit.dart';
import '../manager/attendance_details_state.dart';
import 'widgets/history_absences_entry.dart';
import 'widgets/attendance_overview_entry.dart';
import 'widgets/early_checkout_requests_entry.dart';
import 'widgets/attendance_details_components.dart';
import 'widgets/attendance_history_content.dart';
import 'widgets/attendance_today_widgets.dart';

class AttendanceDetailsView extends StatelessWidget {
  const AttendanceDetailsView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AttendanceDetailsCubit, AttendanceDetailsState>(
      builder: (BuildContext context, AttendanceDetailsState state) {
        final AttendanceDetailsCubit cubit = context
            .read<AttendanceDetailsCubit>();
        final String languageCode = context.locale.languageCode;
        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20.w, 24.h, 20.w, 20.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  AttendanceDetailsHeader(onBack: () => _goBack(context)),
                  SizedBox(height: 30.h),
                  AttendanceTabs(
                    showHistory: state.showHistory,
                    onSelected: (bool showHistory) => cubit.selectHistory(
                      showHistory,
                      languageCode: languageCode,
                    ),
                  ),
                  SizedBox(height: 18.h),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: state.showHistory
                        ? _historyContent(context, state, cubit, languageCode)
                        : _todayContent(state),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _todayContent(AttendanceDetailsState state) {
    return Column(
      key: const ValueKey<String>('attendance-today'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        AttendanceTodaySummary(
          checkInTime: state.checkInTime,
          isCheckedIn: state.isCheckedIn,
          workingDuration: state.workingDuration,
          formattedDate: state.formattedDate,
          statusLabel: state.statusLabel,
          delayMinutes: state.delayMinutes,
        ),
        SizedBox(height: 16.h),
        AttendanceSectionTitle(title: 'attendance.todaysAttendance'.tr()),
        SizedBox(height: 8.h),
        AttendanceTodayCard(
          checkInTime: state.checkInTime,
          checkOutTime: state.checkOutTime,
          isCheckedIn: state.isCheckedIn,
          statusLabel: state.statusLabel,
        ),
        SizedBox(height: 18.h),
        AttendanceSectionTitle(title: 'attendance.timeline'.tr()),
        SizedBox(height: 8.h),
        AttendanceTimelineCard(
          checkInTime: state.checkInTime,
          checkOutTime: state.checkOutTime,
          isCheckedIn: state.isCheckedIn,
        ),
        SizedBox(height: 14.h),
        const AttendanceLocationNote(),
      ],
    );
  }

  Widget _historyContent(
    BuildContext context,
    AttendanceDetailsState state,
    AttendanceDetailsCubit cubit,
    String languageCode,
  ) {
    final String? effectiveRole = state.isAuthenticated ? state.userRole : null;
    final bool showAdminEntries =
        AttendanceOverviewEntry.isVisibleForRole(effectiveRole) ||
        HistoryAbsencesEntry.isVisibleForRole(effectiveRole) ||
        EarlyCheckoutRequestsEntry.isVisibleForRole(effectiveRole);
    return Column(
      key: const ValueKey<String>('attendance-history'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (showAdminEntries) ...<Widget>[
          AttendanceOverviewEntry(role: effectiveRole),
          SizedBox(height: 10.h),
          HistoryAbsencesEntry(role: effectiveRole),
          if (EarlyCheckoutRequestsEntry.isVisibleForRole(
            effectiveRole,
          )) ...<Widget>[
            SizedBox(height: 10.h),
            EarlyCheckoutRequestsEntry(role: effectiveRole),
          ],
          SizedBox(height: 14.h),
        ],
        AttendanceSectionTitle(title: 'attendance.pastAttendance'.tr()),
        SizedBox(height: 8.h),
        AttendanceHistoryContent(
          state: state,
          onRetry: () => cubit.loadHistory(languageCode: languageCode),
          onMonthChanged: (String? month) =>
              cubit.selectHistoryMonth(month, languageCode: languageCode),
          onStatusChanged: (String status) =>
              cubit.selectHistoryStatus(status, languageCode: languageCode),
          onRangeChanged: (String? from, String? to) =>
              cubit.selectHistoryRange(
                from: from,
                to: to,
                languageCode: languageCode,
              ),
          onClearFilters: () =>
              cubit.clearHistoryFilters(languageCode: languageCode),
        ),
      ],
    );
  }

  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed(AppRoutes.homeName);
    }
  }
}
