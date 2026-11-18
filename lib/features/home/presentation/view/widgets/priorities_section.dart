import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import '../../../../../core/theming/app_colors_extension.dart';
import '../../../../../core/theming/font_styles.dart';
import 'home_section_heading.dart';

class PrioritiesSection extends StatelessWidget {
  const PrioritiesSection({super.key});

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        HomeSectionHeading(title: 'home.priorities'.tr()),
        SizedBox(height: 8.h),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w),
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border.all(color: colors.border, width: 1.2),
            borderRadius: BorderRadius.circular(18.r),
          ),
          child: Column(
            children: <Widget>[
              _PriorityRow(
                title: 'home.tasks'.tr(),
                summary: 'home.tasksDueToday'.tr(),
                action: 'home.viewTasks'.tr(),
              ),
              Divider(height: 1.h, color: colors.border),
              _PriorityRow(
                title: 'home.requests'.tr(),
                summary: 'home.pendingReview'.tr(),
                action: 'home.review'.tr(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PriorityRow extends StatelessWidget {
  const _PriorityRow({
    required this.title,
    required this.summary,
    required this.action,
  });

  final String title;
  final String summary;
  final String action;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;

    return Padding(
      padding: EdgeInsets.only(
        left: 12.w,
        right: 16.w,
        top: 12.h,
        bottom: 12.h,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: FontStyles.sansRegular(
                    context,
                    fontSize: 12.sp,
                    color: colors.textSecondary,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  summary,
                  style: FontStyles.sansBold(
                    context,
                    fontSize: 13.sp,
                    color: colors.onBackground,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          Text(
            action,
            textAlign: TextAlign.end,
            style: FontStyles.sansBold(
              context,
              fontSize: 12.sp,
              color: colors.primary,
            ),
          ),
        ],
      ),
    );
  }
}
