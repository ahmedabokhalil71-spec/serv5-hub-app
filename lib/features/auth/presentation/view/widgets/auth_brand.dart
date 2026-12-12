import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:serv5_hub/core/theming/app_colors_extension.dart';
import 'package:serv5_hub/core/theming/font_styles.dart';
import 'package:serv5_hub/core/widgets/images/app_brand_icon.dart';

class AuthBrand extends StatelessWidget {
  const AuthBrand({this.compact = false, super.key});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        AppBrandIcon(
          size: compact ? 56.w : 76.w,
          borderRadius: compact ? 16.r : 22.r,
        ),
        SizedBox(height: compact ? 10.h : 14.h),
        Text(
          'serv5 hub',
          style: FontStyles.sansBold(
            context,
            fontSize: 22.sp,
            color: context.colors.onBackground,
            letterSpacing: -1.2,
          ),
        ),
      ],
    );
  }
}
