import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import '../../../../../core/theming/app_colors_extension.dart';
import '../../../../../core/theming/font_styles.dart';
import '../../../../../core/widgets/feedback/custom_empty_widget.dart';
import '../../../../../core/widgets/feedback/custom_error_widget.dart';
import '../../../../../core/widgets/loading/custom_circle_progress_indicator.dart';
import '../../../domain/entities/attendance_history_entity.dart';
import '../../manager/attendance_details_state.dart';
import 'attendance_history_day_card.dart';
import 'attendance_history_filter_bar.dart';
import 'attendance_history_statistics_card.dart';

class AttendanceHistoryContent extends StatelessWidget {
  const AttendanceHistoryContent({
    required this.state,
    required this.onRetry,
    required this.onMonthChanged,
    required this.onStatusChanged,
    required this.onRangeChanged,
    required this.onClearFilters,
    super.key,
  });

  final AttendanceDetailsState state;
  final VoidCallback onRetry;
  final ValueChanged<String?> onMonthChanged;
  final ValueChanged<String> onStatusChanged;
  final void Function(String? from, String? to) onRangeChanged;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    final AttendanceHistoryPageEntity? page = state.historyPage;

    if (state.isHistoryLoading && page == null) {
      return SizedBox(
        height: 220.h,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const CustomCircleProgressIndicator(),
            SizedBox(height: 14.h),
            Text(
              'attendance.loadingHistory'.tr(),
              style: FontStyles.sansRegular(context, fontSize: 12.sp),
            ),
          ],
        ),
      );
    }

    if (page == null) {
      return SizedBox(
        height: 340.h,
        child: state.historyErrorMessage != null
            ? CustomErrorWidget(
                errorMessage: state.historyErrorMessage,
                onRetry: onRetry,
              )
            : CustomEmptyWidget(
                title: 'attendance.noHistory'.tr(),
                onRetry: onRetry,
              ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        AttendanceHistoryFilterBar(
          state: state,
          onMonthChanged: onMonthChanged,
          onStatusChanged: onStatusChanged,
          onRangeChanged: onRangeChanged,
          onClearFilters: onClearFilters,
        ),
        SizedBox(height: 14.h),
        AttendanceHistoryStatisticsCard(summary: page.summary),
        SizedBox(height: 14.h),
        if (state.isHistoryLoading) ...<Widget>[
          SizedBox(height: 56.h, child: const CustomCircleProgressIndicator()),
          SizedBox(height: 10.h),
        ],
        if (state.historyErrorMessage != null) ...<Widget>[
          _HistoryErrorBanner(
            message: state.historyErrorMessage!,
            onRetry: onRetry,
          ),
          SizedBox(height: 10.h),
        ],
        if (page.records.isEmpty)
          SizedBox(
            height: 250.h,
            child: CustomEmptyWidget(title: 'attendance.noHistory'.tr()),
          )
        else
          ...page.records.asMap().entries.map(
            (MapEntry<int, AttendanceHistoryDayEntity> entry) => Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: AttendanceHistoryDayCard(
                day: entry.value,
                index: entry.key,
              ),
            ),
          ),
      ],
    );
  }
}

class _HistoryErrorBanner extends StatelessWidget {
  const _HistoryErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey<String>('attendance-history-error'),
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: context.colors.warningTint,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              message,
              style: FontStyles.sansRegular(
                context,
                fontSize: 11.sp,
                color: context.colors.warning,
              ),
            ),
          ),
          SizedBox(width: 8.w),
          TextButton(
            onPressed: onRetry,
            child: Text(
              'Retry'.tr(),
              style: FontStyles.sansBold(
                context,
                fontSize: 11.sp,
                color: context.colors.warning,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
