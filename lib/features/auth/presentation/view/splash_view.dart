import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:serv5_hub/core/navigation/app_routes.dart';
import 'package:serv5_hub/core/theming/app_colors_extension.dart';
import 'package:serv5_hub/core/theming/font_styles.dart';

import 'widgets/auth_brand.dart';
import 'widgets/auth_progress_indicator.dart';

class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> {
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 700), () {
      if (mounted) context.go(AppRoutes.sessionCheck);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SizedBox.expand(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 25.w),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const AuthBrand(),
                SizedBox(height: 8.h),
                Text(
                  'splash.tagline'.tr(),
                  style: FontStyles.sansRegular(
                    context,
                    fontSize: 13.sp,
                    color: context.colors.textSecondary,
                  ),
                ),
                SizedBox(height: 25.h),
                const AuthProgressIndicator(),
                SizedBox(height: 48.h),
                Text(
                  'splash.version'.tr(),
                  style: FontStyles.sansRegular(
                    context,
                    fontSize: 11.sp,
                    color: context.colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
