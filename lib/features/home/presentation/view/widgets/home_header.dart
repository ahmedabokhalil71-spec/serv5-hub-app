import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import '../../../../../core/theming/app_colors_extension.dart';
import '../../../../../core/theming/font_styles.dart';
import '../../manager/home_state.dart';
import 'home_greeting.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({
    required this.userName,
    required this.greetingPeriod,
    this.formattedDate,
    super.key,
  });

  final String? userName;
  final HomeGreetingPeriod greetingPeriod;
  final String? formattedDate;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;
    final String dateText =
        formattedDate != null && formattedDate!.trim().isNotEmpty
        ? formattedDate!.trim()
        : DateFormat.yMMMMEEEEd(context.locale.languageCode)
              .format(DateTime.now());

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                dateText,
                style: FontStyles.sansSemiBold(
                  context,
                  fontSize: 12.sp,
                  color: colors.textSecondary,
                ),
              ),
              // Text(
              //   'home.date'.tr(),
              //   style: FontStyles.sansSemiBold(
              //     context,
              //     fontSize: 12.sp,
              //     color: colors.textSecondary,
              //   ),
              // ),
              SizedBox(height: 4.h),
              Text(
                homeGreetingKey(greetingPeriod).tr(
                  namedArgs: <String, String>{
                    'name': greetingFirstName(userName),
                  },
                ),
                style: FontStyles.sansBold(
                  context,
                  fontSize: 25.sp,
                  color: colors.onBackground,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 56.r,
          height: 56.r,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.isDark ? colors.primary : colors.brandNavy,
            borderRadius: BorderRadius.circular(20.r),
          ),
          child: Text(
            userName != null && userName!.isNotEmpty
                ? userName![0].toUpperCase()
                : 'S',
            style: FontStyles.sansBold(
              context,
              fontSize: 17.sp,
              color: colors.isDark ? colors.onPrimary : colors.surface,
            ),
          ),
        ),
      ],
    );
  }
}
