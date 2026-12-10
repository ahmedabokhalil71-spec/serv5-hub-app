import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import '../../../../../core/theming/app_colors_extension.dart';
import '../../../../../core/theming/font_styles.dart';
import 'attendance_formatters.dart';

class AttendanceCard extends StatefulWidget {
  const AttendanceCard({
    required this.isCheckedIn,
    required this.isCheckedOut,
    required this.isLoading,
    required this.loadingLabelKey,
    required this.canTakeAction,
    required this.workingDuration,
    required this.onAttendancePressed,
    this.checkInTime,
    this.checkOutTime,
    this.branchName,
    this.isEarlyCheckoutApproved = false,
    this.earlyCheckoutStatus,
    super.key,
  });

  final bool isCheckedIn;
  final bool isCheckedOut;
  final bool isLoading;
  final String loadingLabelKey;
  final bool canTakeAction;
  final Duration workingDuration;
  final VoidCallback onAttendancePressed;
  final DateTime? checkInTime;
  final DateTime? checkOutTime;
  final String? branchName;
  final bool isEarlyCheckoutApproved;
  final String? earlyCheckoutStatus;

  @override
  State<AttendanceCard> createState() => _AttendanceCardState();
}

class _AttendanceCardState extends State<AttendanceCard> {
  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;

    // العداد يبدأ من صفر قبل تسجيل الحضور
    // وبعد Check In يعرض مدة العمل القادمة من Bloc
    final String elapsed = widget.isCheckedIn || widget.isCheckedOut
        ? _formatDuration(widget.workingDuration)
        : '00:00:00';

    // النص الفرعي لحالة Check In
    final String checkedInSubtitle = <String>[
      'home.checkedInAt'.tr(
        namedArgs: <String, String>{
          'time': widget.checkInTime == null
              ? '--'
              : formatAttendanceTime(widget.checkInTime!),
        },
      ),
      if (widget.branchName != null && widget.branchName!.trim().isNotEmpty)
        widget.branchName!,
    ].join(' · ');

    // النص الفرعي لحالة Check Out
    final String checkedOutSubtitle = <String>[
      'home.checkedInAt'.tr(
        namedArgs: <String, String>{
          'time': widget.checkInTime == null
              ? '--'
              : formatAttendanceTime(widget.checkInTime!),
        },
      ),
      if (widget.checkOutTime != null)
        'home.checkedOutAt'.tr(
          namedArgs: <String, String>{
            'time': formatAttendanceTime(widget.checkOutTime!),
          },
        ),
    ].join(' · ');

    return ClipRRect(
      borderRadius: BorderRadius.circular(22.r),
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(color: colors.brandNavy),
            ),
          ),

          // الدوائر الزخرفية
          PositionedDirectional(
            top: -148.r,
            end: -80.r,
            child: _DecorativeRing(
              size: 300.r,
              color: colors.onBrand.withValues(alpha: 0.08),
              strokeWidth: 1.5.r,
            ),
          ),
          PositionedDirectional(
            top: -122.r,
            end: -54.r,
            child: _DecorativeRing(
              size: 248.r,
              color: colors.onBrand.withValues(alpha: 0.1),
              strokeWidth: 1.5.r,
            ),
          ),
          PositionedDirectional(
            top: -96.r,
            end: -28.r,
            child: _DecorativeRing(
              size: 196.r,
              color: colors.onBrand.withValues(alpha: 0.15),
              strokeWidth: 1.5.r,
            ),
          ),

          Padding(
            padding: EdgeInsets.all(20.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // حالة الحضور
                Row(
                  children: <Widget>[
                    Container(
                      width: 8.r,
                      height: 8.r,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: widget.isCheckedIn
                            ? colors.success
                            : colors.secondary,
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      (widget.isCheckedIn
                              ? 'home.workingNow'
                              : widget.isCheckedOut
                              ? 'home.checkedOut'
                              : 'home.notCheckedIn')
                          .tr(),
                      style: FontStyles.sansBold(
                        context,
                        fontSize: 15.sp,
                        color: colors.onBrand,
                      ),
                    ),
                  ],
                ),

                SizedBox(height: 8.h),

                // تفاصيل الحضور
                Text(
                  widget.isCheckedIn
                      ? checkedInSubtitle
                      : widget.isCheckedOut
                      ? checkedOutSubtitle
                      : 'home.scheduledStartMessage'.tr(),
                  style: FontStyles.sansRegular(
                    context,
                    fontSize: 13.sp,
                    color: colors.onBrand.withValues(alpha: 0.88),
                    height: 1.45,
                  ),
                ),

                SizedBox(height: 24.h),

                // عداد ساعات العمل
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    elapsed,
                    key: const ValueKey<String>('attendance-clock'),
                    style: FontStyles.sansBold(
                      context,
                      fontSize: 53.sp,
                      color: colors.onBrand,
                      height: 1,
                      letterSpacing: -1.5,
                    ),
                  ),
                ),

                SizedBox(height: 6.h),

                // وصف العداد
                Text(
                  (widget.isCheckedIn
                          ? 'home.liveWorkingHours'
                          : widget.isCheckedOut
                          ? 'attendance.totalWorkingHours'
                          : '')
                      .tr(),
                  style: FontStyles.sansRegular(
                    context,
                    fontSize: 14.sp,
                    color: colors.onBrand.withValues(alpha: 0.88),
                  ),
                ),

                SizedBox(height: 18.h),

                if (widget.isCheckedIn) ...<Widget>[
                  _EarlyCheckoutStatusBanner(
                    isApproved:
                        widget.isEarlyCheckoutApproved ||
                        widget.earlyCheckoutStatus?.trim().toLowerCase() ==
                            'approved',
                    status: widget.earlyCheckoutStatus,
                  ),
                ],

                // زر الحضور والانصراف
                if (!widget.isCheckedOut)
                  SizedBox(
                    width: double.infinity,
                    height: 52.h,
                    child: ElevatedButton.icon(
                      key: const ValueKey<String>('attendance-action'),
                      onPressed: !widget.canTakeAction || widget.isLoading
                          ? null
                          : widget.onAttendancePressed,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: widget.isCheckedIn
                            ? colors.secondary
                            : colors.primary,
                        foregroundColor: colors.onPrimary,
                        disabledBackgroundColor: widget.isCheckedIn
                            ? colors.secondary
                            : colors.primary,
                        disabledForegroundColor: colors.onPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16.r),
                        ),
                      ),
                      icon: widget.isLoading
                          ? SizedBox(
                              width: 18.r,
                              height: 18.r,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.r,
                                color: colors.onPrimary,
                              ),
                            )
                          : Icon(
                              widget.isCheckedIn
                                  ? Icons.logout_rounded
                                  : Icons.location_on_outlined,
                              size: 18.r,
                            ),
                      label: Text(
                        (widget.isLoading
                                ? widget.loadingLabelKey
                                : widget.isCheckedIn
                                ? 'home.checkOut'
                                : 'home.checkIn')
                            .tr(),
                        style: FontStyles.sansSemiBold(
                          context,
                          fontSize: 15.sp,
                          color: colors.onPrimary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // تنسيق مدة العمل HH:MM:SS
  String _formatDuration(Duration duration) {
    final int hours = duration.inHours;
    final int minutes = duration.inMinutes.remainder(60);
    final int seconds = duration.inSeconds.remainder(60);

    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }
}

class _EarlyCheckoutStatusBanner extends StatelessWidget {
  const _EarlyCheckoutStatusBanner({
    required this.isApproved,
    required this.status,
  });

  final bool isApproved;
  final String? status;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;
    final String normalized = status?.trim().toLowerCase() ?? '';
    final (IconData icon, String message, Color accent)? config = isApproved
        ? (
            Icons.verified_rounded,
            'attendance.earlyCheckout.approvedBanner'.tr(),
            AppColors.darkSuccess,
          )
        : switch (normalized) {
            'pending' || 'requested' || 'waiting' => (
              Icons.hourglass_top_rounded,
              'attendance.earlyCheckout.pendingBanner'.tr(),
              colors.secondary,
            ),
            'rejected' => (
              Icons.cancel_outlined,
              'attendance.earlyCheckout.rejectedBanner'.tr(),
              colors.error,
            ),
            _ => null,
          };

    if (config == null) return const SizedBox.shrink();

    return Container(
      key: ValueKey<String>(
        isApproved
            ? 'early-checkout-approved-banner'
            : 'early-checkout-$normalized-banner',
      ),
      width: double.infinity,
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: config.$3.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: config.$3.withValues(alpha: 0.55)),
      ),
      child: Row(
        children: <Widget>[
          Icon(config.$1, size: 18.r, color: config.$3),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              config.$2,
              style: FontStyles.sansSemiBold(
                context,
                fontSize: 12.sp,
                color: colors.onBrand,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DecorativeRing extends StatelessWidget {
  const _DecorativeRing({
    required this.size,
    required this.color,
    this.strokeWidth = 1.5,
  });

  final double size;
  final Color color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: color, width: strokeWidth),
    ),
  );
}
