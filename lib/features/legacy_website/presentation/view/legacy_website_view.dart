import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'package:go_router/go_router.dart';

import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theming/app_colors_extension.dart';
import '../../../../core/theming/font_styles.dart';
import '../../../../core/widgets/feedback/retry_button.dart';
import '../manager/legacy_website_cubit.dart';
import '../manager/legacy_website_state.dart';

class LegacyWebsiteView extends StatelessWidget {
  const LegacyWebsiteView({super.key});

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;

    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) return;
        unawaited(_handleBack(context));
      },
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          title: Text('legacyWebsite.title'.tr()),
          backgroundColor: colors.background,
          foregroundColor: colors.onBackground,
          surfaceTintColor: Colors.transparent,
          automaticallyImplyLeading: false,
          leading: IconButton(
            key: const ValueKey<String>('legacy-website-back'),
            onPressed: () => unawaited(_handleBack(context)),
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
          ),
        ),
        body: BlocBuilder<LegacyWebsiteCubit, LegacyWebsiteState>(
          builder: (BuildContext context, LegacyWebsiteState state) {
            final LegacyWebsiteCubit cubit = context.read<LegacyWebsiteCubit>();
            final Widget? progressIndicator =
                state.status == LegacyWebsiteStatus.failure
                ? null
                : Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: LinearProgressIndicator(
                      minHeight: 3.h,
                      value: state.progress > 0
                          ? (state.progress / 100.0).clamp(0.0, 1.0).toDouble()
                          : null,
                      color: colors.primary,
                      backgroundColor: colors.progressTrack,
                    ),
                  );

            return Stack(
              children: <Widget>[
                WebViewWidget(controller: cubit.controller),
                ?progressIndicator,
                if (state.status == LegacyWebsiteStatus.failure)
                  Positioned.fill(
                    child: ColoredBox(
                      color: colors.background,
                      child: Center(
                        child: Padding(
                          padding: EdgeInsets.all(24.w),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                Icons.error_outline_rounded,
                                size: 40.r,
                                color: colors.error,
                              ),
                              SizedBox(height: 12.h),
                              Text(
                                state.errorMessage?.trim().isNotEmpty ?? false
                                    ? state.errorMessage!.trim()
                                    : 'legacyWebsite.loadFailed'.tr(),
                                textAlign: TextAlign.center,
                                style: FontStyles.body(
                                  context,
                                  color: colors.textPrimary,
                                ),
                              ),
                              SizedBox(height: 20.h),
                              RetryButton(onPressed: cubit.load),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  static Future<void> _handleBack(BuildContext context) async {
    final LegacyWebsiteCubit cubit = context.read<LegacyWebsiteCubit>();
    final bool handled = await cubit.goBackIfPossible();
    if (!handled && context.mounted) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.home);
      }
    }
  }
}
