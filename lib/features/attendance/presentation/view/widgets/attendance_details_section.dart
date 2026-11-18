import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import '../../../../../core/theming/app_colors_extension.dart';
import '../../../../../core/theming/font_styles.dart';
import '../../../../home/presentation/view/widgets/home_section_heading.dart';
import 'attendance_formatters.dart';

class AttendanceDetailsSection extends StatelessWidget {
  const AttendanceDetailsSection({
    required this.isCheckedIn,
    required this.hasAttendance,
    required this.checkInTime,
    required this.checkOutTime,
    required this.attendanceStatusLabel,
    required this.delayMinutes,
    required this.checkInDistanceMeters,
    required this.checkOutDistanceMeters,
    required this.branchName,
    required this.branchCode,
    required this.branchLatitude,
    required this.branchLongitude,
    required this.branchRadiusMeters,
    required this.onTap,
    super.key,
  });

  final bool isCheckedIn;
  final bool hasAttendance;
  final DateTime? checkInTime;
  final DateTime? checkOutTime;
  final String? attendanceStatusLabel;
  final int? delayMinutes;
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
            if (delayMinutes != null && delayMinutes! > 0)
              (
                'home.delay'.tr(),
                'home.delayMinutes'.tr(
                  namedArgs: <String, String>{
                    'minutes': delayMinutes!.toString(),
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
                      value: attendanceStatusLabel?.trim().isNotEmpty == true
                          ? attendanceStatusLabel!
                          : (isCheckedIn
                                    ? 'attendance.inProgress'
                                    : 'attendance.present')
                                .tr(),
                      badge: true,
                    ),
                  ],
                  if (hasAttendance &&
                      (branchLatitude == null || branchLongitude == null))
                    Padding(
                      padding: EdgeInsets.fromLTRB(10.w, 10.h, 10.w, 12.h),
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(10.w),
                        decoration: BoxDecoration(
                          color: colors.warningTint,
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Text(
                          'home.branchCoordinatesMissing'.tr(),
                          style: FontStyles.sansRegular(
                            context,
                            fontSize: 12.sp,
                            color: colors.warning,
                          ),
                        ),
                      ),
                    ),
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
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: FontStyles.sansRegular(
                context,
                fontSize: 12.sp,
                color: colors.textSecondary,
              ),
            ),
          ),

          if (badge)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 5.h),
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
            )
          else
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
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
