import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import '../../../../../core/theming/app_colors_extension.dart';
import '../../../../../core/theming/font_styles.dart';
import '../../../domain/entities/attendance_overview_entity.dart';

class AttendanceOverviewSummaryCard extends StatelessWidget {
  const AttendanceOverviewSummaryCard({required this.data, super.key});

  final AttendanceOverviewEntity data;

  @override
  Widget build(BuildContext context) {
    final AttendanceOverviewSummaryEntity summary = data.summary;
    final int? total = summary.totalRecords ?? data.pagination.total;
    final List<(String, int?)> counts = <(String, int?)>[
      ('present', summary.presentCount),
      ('in_progress', summary.inProgressCount),
      ('late', summary.lateCount),
      ('absent', summary.absentCount),
      ('leave', summary.leaveCount),
      ('permission', summary.permissionCount),
    ];
    final double? workHours =
        data.safeSummaryWorkHours ??
        (data.safeSummaryWorkMinutes == null
            ? null
            : data.safeSummaryWorkMinutes! / 60);

    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border.all(color: context.colors.border),
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: _SummaryHighlight(
                  label: 'attendance.overview.summary.total'.tr(),
                  value: total?.toString() ?? '—',
                  icon: Icons.fact_check_outlined,
                  accent: context.colors.primary,
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: _SummaryHighlight(
                  label: 'attendance.overview.summary.delay'.tr(),
                  value: _delayValue(context, summary),
                  icon: Icons.hourglass_bottom_rounded,
                  accent: context.colors.warning,
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Wrap(
            spacing: 7.w,
            runSpacing: 7.h,
            children: counts
                .map(
                  ((String, int?) item) => _SummaryPill(
                    label: 'attendance.overview.status.${item.$1}'.tr(),
                    value: item.$2?.toString() ?? '—',
                  ),
                )
                .toList(growable: false),
          ),
          if (data.isEmployeeSpecific && workHours != null) ...<Widget>[
            SizedBox(height: 10.h),
            _SummaryPill(
              label: 'attendance.overview.workHours'.tr(),
              value: 'common.hoursShort'.tr(
                namedArgs: <String, String>{
                  'value': workHours.toStringAsFixed(2),
                },
              ),
              icon: Icons.schedule_rounded,
            ),
          ],
        ],
      ),
    );
  }

  static String _delayValue(
    BuildContext context,
    AttendanceOverviewSummaryEntity summary,
  ) {
    final String? localizedDetails = summary.delayDetails?.localized(
      context.locale.languageCode,
    );
    if (localizedDetails != null && localizedDetails.isNotEmpty) {
      return localizedDetails;
    }
    final String? delayFormatted = summary.delayFormatted?.trim();
    if (delayFormatted != null && delayFormatted.isNotEmpty) {
      return delayFormatted;
    }
    final String? formatted = summary.formattedDelayTime?.trim();
    if (formatted != null && formatted.isNotEmpty) return formatted;
    final int? minutes = summary.totalDelayMinutes;
    if (minutes == null) return '—';
    return '$minutes ${'attendance.overview.minutes'.tr()}';
  }
}

class _SummaryHighlight extends StatelessWidget {
  const _SummaryHighlight({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(11.w),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 19.r, color: accent),
          SizedBox(width: 8.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FontStyles.caption(context),
                ),
                SizedBox(height: 3.h),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FontStyles.sansBold(
                    context,
                    fontSize: 14.sp,
                    color: accent,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({required this.label, required this.value, this.icon});

  final String label;
  final String value;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 7.h),
      decoration: BoxDecoration(
        color: context.colors.background,
        borderRadius: BorderRadius.circular(30.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 13.r, color: context.colors.primary),
            SizedBox(width: 5.w),
          ],
          Text(
            '$label  $value',
            style: FontStyles.sansMedium(
              context,
              fontSize: 10.5.sp,
              color: context.colors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
