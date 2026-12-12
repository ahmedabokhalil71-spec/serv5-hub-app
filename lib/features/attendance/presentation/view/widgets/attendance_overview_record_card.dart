import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import '../../../../../core/theming/app_colors_extension.dart';
import '../../../../../core/theming/font_styles.dart';
import '../../../domain/entities/attendance_overview_entity.dart';

class AttendanceOverviewRecordCard extends StatelessWidget {
  const AttendanceOverviewRecordCard({
    required this.record,
    required this.employeeSpecific,
    super.key,
  });

  final AttendanceOverviewRecordEntity record;
  final bool employeeSpecific;

  @override
  Widget build(BuildContext context) {
    final Color accent = _statusColor(context, record.status);
    final String? employeeName = record.employee.name?.trim();
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border.all(color: context.colors.border),
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  _formattedDate(context, record.date),
                  style: FontStyles.sansSemiBold(
                    context,
                    fontSize: 12.sp,
                    color: context.colors.textSecondary,
                  ),
                ),
              ),
              _StatusBadge(
                status: record.status,
                statusLabel: record.statusLabel,
                color: accent,
              ),
            ],
          ),
          if (!employeeSpecific &&
              employeeName?.isNotEmpty == true) ...<Widget>[
            SizedBox(height: 8.h),
            Text(
              employeeName!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: FontStyles.sansBold(context, fontSize: 14.sp),
            ),
            if (record.employee.employeeCode?.isNotEmpty == true)
              Padding(
                padding: EdgeInsets.only(top: 2.h),
                child: Text(
                  record.employee.employeeCode!,
                  style: FontStyles.caption(context),
                ),
              ),
          ],
          SizedBox(height: 12.h),
          Row(
            children: <Widget>[
              Expanded(
                child: _RecordValue(
                  icon: Icons.login_rounded,
                  label: 'attendance.overview.checkIn'.tr(),
                  value: _checkTime(
                    context,
                    record.checkIn,
                    record.checkInTime,
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: _RecordValue(
                  icon: Icons.logout_rounded,
                  label: 'attendance.overview.checkOut'.tr(),
                  value: _checkTime(
                    context,
                    record.checkOut,
                    record.checkOutTime,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Row(
            children: <Widget>[
              Expanded(
                child: _RecordValue(
                  icon: Icons.hourglass_bottom_rounded,
                  label: 'attendance.overview.delay'.tr(),
                  value: _delayLabel(context, record),
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: _RecordValue(
                  icon: Icons.schedule_rounded,
                  label: 'attendance.overview.workHours'.tr(),
                  value: _workHours(record),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _delayLabel(
    BuildContext context,
    AttendanceOverviewRecordEntity record,
  ) {
    final String? localized = record.delayDetails?.localized(
      context.locale.languageCode,
    );
    if (localized != null && localized.isNotEmpty) return localized;
    final String? formatted = record.delayFormatted?.trim();
    if (formatted != null && formatted.isNotEmpty) return formatted;
    if (record.delayMinutes == null) return '—';
    return '${record.delayMinutes} ${'attendance.overview.minutes'.tr()}';
  }

  static String _formattedDate(BuildContext context, String? rawDate) {
    final DateTime? date = DateTime.tryParse(rawDate ?? '');
    if (date == null) return rawDate ?? '—';
    return DateFormat.yMMMd(context.locale.toString()).format(date);
  }

  static String _checkTime(
    BuildContext context,
    String? displayValue,
    String? timestamp,
  ) {
    final String? display = displayValue?.trim();
    if (display != null && display.isNotEmpty) return display;
    final DateTime? dateTime = DateTime.tryParse(timestamp ?? '')?.toLocal();
    return dateTime == null
        ? '—'
        : DateFormat.jm(context.locale.toString()).format(dateTime);
  }

  static String _workHours(AttendanceOverviewRecordEntity record) {
    final double? hours =
        record.workHours ??
        (record.workMinutes == null ? null : record.workMinutes! / 60) ??
        record.hourlyDetails?.totalHours ??
        (record.hourlyDetails?.totalMinutes == null
            ? null
            : record.hourlyDetails!.totalMinutes! / 60);
    return hours == null
        ? '—'
        : 'common.hoursShort'.tr(
            namedArgs: <String, String>{'value': hours.toStringAsFixed(2)},
          );
  }

  static Color _statusColor(BuildContext context, String? status) {
    switch (status) {
      case 'present':
        return context.colors.success;
      case 'in_progress':
        return context.colors.aiAccent;
      case 'late':
        return context.colors.warning;
      case 'absent':
        return context.colors.error;
      case 'leave':
        return context.colors.secondary;
      case 'permission':
        return context.colors.primary;
      default:
        return context.colors.textSecondary;
    }
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.status,
    required this.statusLabel,
    required this.color,
  });

  final String? status;
  final String? statusLabel;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final String key = 'attendance.overview.status.${status ?? 'all'}';
    final String resolvedLabel = key.trExists()
        ? key.tr()
        : (statusLabel != null && statusLabel!.trim().isNotEmpty
              ? statusLabel!.trim()
              : (status ?? '—'));
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(30.r),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
        child: Text(
          resolvedLabel,
          style: FontStyles.sansSemiBold(
            context,
            fontSize: 10.sp,
            color: color,
          ),
        ),
      ),
    );
  }
}

class _RecordValue extends StatelessWidget {
  const _RecordValue({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 9.h),
      decoration: BoxDecoration(
        color: context.colors.background,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 15.r, color: context.colors.textSecondary),
          SizedBox(width: 6.w),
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
                SizedBox(height: 2.h),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FontStyles.sansSemiBold(context, fontSize: 11.sp),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
