import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:serv5_hub/core/theming/app_colors_extension.dart';
import 'package:serv5_hub/core/utils/extensions/context_extension.dart';
import 'package:serv5_hub/core/widgets/feedback/error_back_button.dart';
import 'package:serv5_hub/core/widgets/feedback/error_icon.dart';
import 'package:serv5_hub/core/widgets/feedback/error_text.dart';
import 'package:serv5_hub/core/widgets/feedback/retry_button.dart';

class CustomErrorWidget extends StatelessWidget {
  const CustomErrorWidget({
    super.key,
    this.onRetry,
    this.onSignIn,
    this.onBackTap,
    this.errorMessage,
    this.hasBackButton = false,
  });
  final VoidCallback? onRetry;
  final VoidCallback? onSignIn;
  final VoidCallback? onBackTap;
  final String? errorMessage;
  final bool hasBackButton;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        if (hasBackButton) ErrorBackButton(onTap: onBackTap),
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ErrorIcon(),
              SizedBox(height: 12.h),
              ErrorText(message: errorMessage ?? 'somethingWentWrong'.tr()),
              SizedBox(height: 20.h),
              if (onSignIn != null)
                ElevatedButton(
                  onPressed: onSignIn,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.colors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    'login.signIn'.tr(),
                    style: context.textTheme.labelLarge?.copyWith(
                      color: context.colors.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                )
              else
                RetryButton(onPressed: onRetry),
            ],
          ),
        ),
      ],
    );
  }
}
