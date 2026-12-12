import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import '../../../../../core/theming/app_colors_extension.dart';
import '../../../../../core/theming/font_styles.dart';

class AttendanceDetailsHeader extends StatelessWidget {
  const AttendanceDetailsHeader({required this.onBack, super.key});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Semantics(
          button: true,
          label: 'attendance.back'.tr(),
          child: Material(
            color: colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18.r),
              side: BorderSide(color: colors.border, width: 1.2),
            ),
            child: InkWell(
              key: const ValueKey<String>('attendance-back'),
              onTap: onBack,
              borderRadius: BorderRadius.circular(18.r),
              child: SizedBox(
                width: 48.r,
                height: 48.r,
                child: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: colors.onBackground,
                  size: 20.r,
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: 14.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'attendance.eyebrow'.tr(),
                style: FontStyles.sansSemiBold(
                  context,
                  fontSize: 13.sp,
                  color: colors.textSecondary,
                ),
              ),
              SizedBox(height: 3.h),
              Text(
                'attendance.title'.tr(),
                style: FontStyles.sansBold(
                  context,
                  fontSize: 32.sp,
                  color: colors.onBackground,
                  height: 1.1,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class AttendanceTabs extends StatelessWidget {
  const AttendanceTabs({
    required this.showHistory,
    required this.onSelected,
    super.key,
  });

  final bool showHistory;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;

    return Container(
      height: 42.h,
      padding: EdgeInsets.all(3.r),
      decoration: BoxDecoration(
        color: colors.border.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(22.r),
      ),
      child: Row(
        children: <Widget>[
          _AttendanceTab(
            label: 'attendance.today'.tr(),
            selected: !showHistory,
            onTap: () => onSelected(false),
          ),
          _AttendanceTab(
            label: 'attendance.history'.tr(),
            selected: showHistory,
            onTap: () => onSelected(true),
          ),
        ],
      ),
    );
  }
}

class _AttendanceTab extends StatelessWidget {
  const _AttendanceTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;

    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: Material(
          color: selected ? colors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(19.r),
          child: InkWell(
            key: ValueKey<String>('attendance-tab-$label'),
            borderRadius: BorderRadius.circular(19.r),
            onTap: onTap,
            child: Center(
              child: Text(
                label,
                style: FontStyles.sansBold(
                  context,
                  fontSize: 13.sp,
                  color: selected ? colors.onBackground : colors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AttendanceStatusBadge extends StatelessWidget {
  const AttendanceStatusBadge({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: colors.successTint,
        borderRadius: BorderRadius.circular(11.r),
      ),
      child: Text(
        label,
        style: FontStyles.sansSemiBold(
          context,
          fontSize: 11.sp,
          color: colors.success,
        ),
      ),
    );
  }
}

class AttendanceSectionTitle extends StatelessWidget {
  const AttendanceSectionTitle({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: FontStyles.sansBold(
      context,
      fontSize: 17.sp,
      color: context.colors.onBackground,
    ),
  );
}

class AttendanceOutlinedCard extends StatelessWidget {
  const AttendanceOutlinedCard({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.border, width: 1.2),
        borderRadius: BorderRadius.circular(19.r),
      ),
      child: child,
    );
  }
}

class AttendanceInfoRow extends StatelessWidget {
  const AttendanceInfoRow({
    required this.label,
    required this.value,
    this.badge = false,
    super.key,
  });

  final String label;
  final String value;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 10.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: FontStyles.sansRegular(
                context,
                fontSize: 13.sp,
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
                    child: AttendanceStatusBadge(label: value),
                  )
                : Text(
                    value,
                    textAlign: TextAlign.start,
                    style: FontStyles.sansBold(
                      context,
                      fontSize: 13.sp,
                      color: colors.onBackground,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
