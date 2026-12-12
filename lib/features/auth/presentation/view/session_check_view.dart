import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:serv5_hub/core/navigation/app_routes.dart';
import 'package:serv5_hub/core/theming/app_colors_extension.dart';
import 'package:serv5_hub/core/theming/font_styles.dart';

import '../manager/auth_cubit.dart';
import 'widgets/auth_brand.dart';
import 'widgets/auth_progress_indicator.dart';

class SessionCheckView extends StatefulWidget {
  const SessionCheckView({super.key});

  @override
  State<SessionCheckView> createState() => _SessionCheckViewState();
}

class _SessionCheckViewState extends State<SessionCheckView> {
  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    bool authenticated = false;
    bool sessionExpired = false;
    try {
      final AuthCubit? cubit = context.read<AuthCubit?>();
      if (cubit != null) {
        final result = await cubit.restoreSession();
        authenticated = result.isAuthenticated;
        sessionExpired = result.sessionExpired;
      }
    } catch (_) {
      authenticated = false;
      sessionExpired = false;
    }
    await Future<void>.delayed(Duration.zero);
    if (!mounted) return;
    context.go(
      authenticated ? AppRoutes.home : AppRoutes.login,
      extra: authenticated
          ? null
          : <String, bool>{'sessionExpired': sessionExpired},
    );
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
                SizedBox(height: 27.h),
                const AuthProgressIndicator(),
                SizedBox(height: 25.h),
                Text(
                  'sessionCheck.title'.tr(),
                  style: FontStyles.sansBold(
                    context,
                    fontSize: 18.sp,
                    color: context.colors.onBackground,
                  ),
                ),
                SizedBox(height: 10.h),
                Text(
                  'sessionCheck.subtitle'.tr(),
                  textAlign: TextAlign.center,
                  style: FontStyles.sansRegular(
                    context,
                    fontSize: 13.sp,
                    color: context.colors.textSecondary,
                  ),
                ),
                SizedBox(height: 32.h),
                Text(
                  'sessionCheck.protected'.tr(),
                  textAlign: TextAlign.center,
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
