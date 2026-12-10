import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import '../../../../../core/theming/app_colors_extension.dart';
import '../../../../../core/theming/font_styles.dart';
import '../../../../home/presentation/view/widgets/home_section_heading.dart';
import '../../../domain/entities/attendance_delay_details_entity.dart';
import 'attendance_formatters.dart';

class AttendanceDetailsSection extends StatelessWidget {
  const AttendanceDetailsSection({
    required this.isCheckedIn,
    required this.hasAttendance,
    required this.checkInTime,
    required this.checkOutTime,
    required this.attendanceStatusLabel,
    required this.delayMinutes,
    this.delayFormatted,
    this.delayDetails,
    this.checkInDistanceMeters,
    required this.checkOutDistanceMeters,
    required this.branchName,
    required this.branchCode,
    required this.branchLatitude,
    required this.branchLongitude,
    this.branchRadiusMeters,
    required this.onTap,
    super.key,
  });

  final bool isCheckedIn;
  final bool hasAttendance;
  final DateTime? checkInTime;
  final DateTime? checkOutTime;
  final String? attendanceStatusLabel;
  final int? delayMinutes;
  final String? delayFormatted;
  final AttendanceDelayDetailsEntity? delayDetails;
  final double? checkInDistanceMeters;
  final double? checkOutDistanceMeters;
  final String? branchName;
  final String? branchCode;
  final double? branchLatitude;
  final double? branchLongitude;
  final double? branchRadiusMeters;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;
    final String languageCode = context.locale.languageCode;
    final String? localizedDelay =
        delayDetails?.localized(languageCode) ??
        (delayFormatted != null && delayFormatted!.trim().isNotEmpty
            ? delayFormatted!.trim()
            : null);
    final int? effectiveDelayMinutes =
        delayMinutes ?? delayDetails?.totalMinutes;
    final bool hasDelay =
        (localizedDelay != null && localizedDelay.isNotEmpty) ||
        (effectiveDelayMinutes != null && effectiveDelayMinutes > 0);
    final String statusDisplay =
        attendanceStatusLabel != null &&
            attendanceStatusLabel!.trim().isNotEmpty
        ? attendanceStatusLabel!.trim()
        : (checkInTime == null
              ? 'attendance.notStarted'.tr()
              : 'attendance.present'.tr());

    final List<(String, String)> rows = hasAttendance
        ? <(String, String)>[
            ('home.schedule'.tr(), 'home.flexibleHours'.tr()),
            (
              'home.actualCheckIn'.tr(),
              checkInTime == null
                  ? 'attendance.notRecorded'.tr()
                  : formatAttendanceTime(checkInTime!),
            ),
            (
              'home.actualCheckOut'.tr(),
              checkOutTime == null
                  ? 'home.afterCheckOut'.tr()
                  : formatAttendanceTime(checkOutTime!),
            ),
            if (branchName != null && branchName!.trim().isNotEmpty)
              (
                'home.branch'.tr(),
                branchCode == null || branchCode!.trim().isEmpty
                    ? branchName!
                    : '$branchName · $branchCode',
              ),
            if (hasDelay)
              (
                'home.delay'.tr(),
                localizedDelay ??
                    'home.delayMinutes'.tr(
                      namedArgs: <String, String>{
                        'minutes': effectiveDelayMinutes!.toString(),
                      },
                    ),
              ),
            if (checkInDistanceMeters != null)
              (
                'home.distanceFromBranch'.tr(),
                'home.distanceMeters'.tr(
                  namedArgs: <String, String>{
                    'distance': checkInDistanceMeters!.toStringAsFixed(2),
                  },
                ),
              ),
            if (checkOutDistanceMeters != null)
              (
                'home.checkOutDistanceFromBranch'.tr(),
                'home.distanceMeters'.tr(
                  namedArgs: <String, String>{
                    'distance': checkOutDistanceMeters!.toStringAsFixed(2),
                  },
                ),
              ),
            if (branchRadiusMeters != null)
              (
                'home.branchRadius'.tr(),
                'home.distanceMeters'.tr(
                  namedArgs: <String, String>{
                    'distance': branchRadiusMeters!.toStringAsFixed(0),
                  },
                ),
              ),
            if (branchLatitude != null && branchLongitude != null)
              (
                'home.branchCoordinates'.tr(),
                '${branchLatitude!.toStringAsFixed(6)}, '
                    '${branchLongitude!.toStringAsFixed(6)}',
              ),
          ]
        : <(String, String)>[
            ('home.schedule'.tr(), 'home.flexibleHours'.tr()),
            ('home.attendanceRecord'.tr(), 'home.notStarted'.tr()),
            ('home.details'.tr(), 'home.availableAfterCheckIn'.tr()),
          ];

    return Semantics(
      button: true,
      label: 'attendance.openDetails'.tr(),
      child: InkWell(
        key: const ValueKey<String>('attendance-details-entry'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(18.r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            HomeSectionHeading(
              title: 'home.attendanceDetails'.tr(),
              trailing: 'home.details'.tr(),
            ),
            SizedBox(height: 8.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 3.h),
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border.all(color: colors.border, width: 1.2),
                borderRadius: BorderRadius.circular(18.r),
              ),
              child: Column(
                children: <Widget>[
                  for (int index = 0; index < rows.length; index++) ...<Widget>[
                    _DetailRow(label: rows[index].$1, value: rows[index].$2),
                    if (index < rows.length - 1)
                      Divider(height: 1.h, color: colors.border),
                  ],
                  if (hasAttendance) ...<Widget>[
                    Divider(height: 1.h, color: colors.border),
                    _DetailRow(
                      label: 'home.attendanceStatus'.tr(),
                      value: statusDisplay,
                      badge: true,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.badge = false,
  });

  final String label;
  final String value;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: FontStyles.sansRegular(
                context,
                fontSize: 12.sp,
                color: colors.textSecondary,
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            flex: 3,
            child: badge
                ? Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 9.w,
                        vertical: 5.h,
                      ),
                      decoration: BoxDecoration(
                        color: colors.aiTint,
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Text(
                        value,
                        style: FontStyles.sansSemiBold(
                          context,
                          fontSize: 11.sp,
                          color: colors.aiAccent,
                        ),
                      ),
                    ),
                  )
                : Text(
                    value,
                    textAlign: TextAlign.start,
                    style: FontStyles.sansBold(
                      context,
                      fontSize: 12.sp,
                      color: value == 'home.notStarted'.tr()
                          ? colors.textSecondary
                          : colors.onBackground,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
