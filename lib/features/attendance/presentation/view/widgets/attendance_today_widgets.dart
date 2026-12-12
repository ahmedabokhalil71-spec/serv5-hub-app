import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import '../../../../../core/theming/app_colors_extension.dart';
import '../../../../../core/theming/font_styles.dart';
import 'attendance_details_components.dart';
import 'attendance_formatters.dart';

class AttendanceTodaySummary extends StatelessWidget {
  const AttendanceTodaySummary({
    required this.checkInTime,
    required this.isCheckedIn,
    required this.workingDuration,
    this.formattedDate,
    this.statusLabel,
    this.delayMinutes,
    super.key,
  });

  final DateTime? checkInTime;
  final bool isCheckedIn;
  final Duration workingDuration;
  final String? formattedDate;
  final String? statusLabel;
  final int? delayMinutes;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;
    final bool hasAttendance = checkInTime != null;
    final String? trimmedStatus = statusLabel?.trim();
    final String headingStatus = !hasAttendance
        ? 'attendance.notStarted'.tr()
        : (trimmedStatus != null && trimmedStatus.isNotEmpty)
        ? trimmedStatus
        : 'attendance.present'.tr();
    final String dateText =
        formattedDate != null && formattedDate!.trim().isNotEmpty
        ? formattedDate!.trim()
        : DateFormat.yMMMMEEEEd(context.locale.languageCode)
              .format(checkInTime ?? DateTime.now());

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(17.w, 17.h, 17.w, 18.h),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.border, width: 1.2),
        borderRadius: BorderRadius.circular(22.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 8.r,
                height: 8.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: hasAttendance ? colors.success : colors.textSecondary,
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  headingStatus,
                  style: FontStyles.sansBold(
                    context,
                    fontSize: 15.sp,
                    color: colors.textPrimary,
                  ),
                ),
              ),
              AttendanceStatusBadge(
                label: isCheckedIn
                    ? 'attendance.inProgress'.tr()
                    : hasAttendance
                    ? 'attendance.verified'.tr()
                    : 'attendance.pending'.tr(),
              ),
            ],
          ),
          SizedBox(height: 14.h),
          Text(
            dateText,
            style: FontStyles.sansSemiBold(
              context,
              fontSize: 13.sp,
              color: colors.textSecondary,
            ),
          ),
          SizedBox(height: 20.h),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              hasAttendance ? formatAttendanceDuration(workingDuration) : '--',
              style: FontStyles.sansBold(
                context,
                fontSize: 42.sp,
                color: colors.onBackground,
                height: 1,
                letterSpacing: -1.5,
              ),
            ),
          ),
          SizedBox(height: 5.h),
          Text(
            'attendance.totalWorkingHours'.tr(),
            style: FontStyles.sansRegular(
              context,
              fontSize: 14.sp,
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class AttendanceTodayCard extends StatelessWidget {
  const AttendanceTodayCard({
    required this.checkInTime,
    required this.checkOutTime,
    required this.isCheckedIn,
    this.statusLabel,
    super.key,
  });

  final DateTime? checkInTime;
  final DateTime? checkOutTime;
  final bool isCheckedIn;
  final String? statusLabel;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;
    final String? trimmedStatus = statusLabel?.trim();
    final String resolvedStatus = checkInTime == null
        ? 'attendance.notStarted'.tr()
        : (trimmedStatus != null && trimmedStatus.isNotEmpty)
        ? trimmedStatus
        : 'attendance.present'.tr();

    return AttendanceOutlinedCard(
      child: Column(
        children: <Widget>[
          AttendanceInfoRow(
            label: 'attendance.schedule'.tr(),
            value: 'attendance.flexibleTarget'.tr(),
          ),
          _rowDivider(colors),
          AttendanceInfoRow(
            label: 'attendance.checkIn'.tr(),
            value: checkInTime == null
                ? 'attendance.notRecorded'.tr()
                : formatAttendanceTime(checkInTime!),
          ),
          _rowDivider(colors),
          AttendanceInfoRow(
            label: 'attendance.checkOut'.tr(),
            value: checkOutTime == null
                ? isCheckedIn
                      ? 'attendance.notCheckedOut'.tr()
                      : 'attendance.notRecorded'.tr()
                : formatAttendanceTime(checkOutTime!),
          ),
          _rowDivider(colors),
          AttendanceInfoRow(
            label: 'attendance.status'.tr(),
            value: resolvedStatus,
            badge: true,
          ),
        ],
      ),
    );
  }

  Widget _rowDivider(AppColorsExtension colors) =>
      Divider(height: 1.h, color: colors.border);
}

class AttendanceTimelineCard extends StatelessWidget {
  const AttendanceTimelineCard({
    required this.checkInTime,
    required this.checkOutTime,
    required this.isCheckedIn,
    super.key,
  });

  final DateTime? checkInTime;
  final DateTime? checkOutTime;
  final bool isCheckedIn;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;
    final List<Widget> events = <Widget>[];

    if (checkInTime != null) {
      events.add(
        _TimelineEvent(
          title: 'attendance.checkedIn'.tr(),
          subtitle:
              '${formatAttendanceTime(checkInTime!)} · '
              '${'attendance.locationVerified'.tr()}',
          tag: 'attendance.start'.tr(),
        ),
      );
    }
    if (checkInTime != null && checkOutTime != null) {
      events.add(Divider(height: 1.h, color: colors.border));
    }
    if (checkOutTime != null) {
      events.add(
        _TimelineEvent(
          title: 'attendance.checkedOut'.tr(),
          subtitle:
              '${formatAttendanceTime(checkOutTime!)} · '
              '${'attendance.locationVerified'.tr()}',
          tag: 'attendance.end'.tr(),
        ),
      );
    }
    if (isCheckedIn && checkOutTime == null) {
      events.add(
        _TimelineEvent(
          title: 'attendance.workInProgress'.tr(),
          subtitle: 'attendance.workInProgressDescription'.tr(),
          tag: 'attendance.active'.tr(),
        ),
      );
    }

    return AttendanceOutlinedCard(
      child: events.isEmpty
          ? Padding(
              padding: EdgeInsets.symmetric(vertical: 10.h),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.schedule_rounded,
                    color: colors.textSecondary,
                    size: 20.r,
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Text(
                      'attendance.noActivity'.tr(),
                      style: FontStyles.sansRegular(
                        context,
                        fontSize: 13.sp,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            )
          : Column(children: events),
    );
  }
}

class _TimelineEvent extends StatelessWidget {
  const _TimelineEvent({
    required this.title,
    required this.subtitle,
    required this.tag,
  });

  final String title;
  final String subtitle;
  final String tag;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 13.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: FontStyles.sansBold(
                    context,
                    fontSize: 14.sp,
                    color: colors.onBackground,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  subtitle,
                  style: FontStyles.sansRegular(
                    context,
                    fontSize: 12.sp,
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          AttendanceStatusBadge(label: tag),
        ],
      ),
    );
  }
}

class AttendanceLocationNote extends StatelessWidget {
  const AttendanceLocationNote({super.key});

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: colors.successTint,
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.verified_outlined, color: colors.success, size: 20.r),
          SizedBox(width: 9.w),
          Expanded(
            child: Text(
              'attendance.locationNote'.tr(),
              style: FontStyles.sansSemiBold(
                context,
                fontSize: 12.sp,
                color: colors.success,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
