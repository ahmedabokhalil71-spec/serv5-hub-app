import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:serv5_hub/core/navigation/navigation_context_extension.dart';
import 'package:serv5_hub/core/utils/extensions/context_extension.dart';

class BackWidget extends StatelessWidget {
  const BackWidget({
    super.key,
    this.onTap,
    this.backgroundColor,
    this.iconColor,
  });
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final bool canNavigateBack = onTap != null || context.canPop();
    if (!canNavigateBack) {
      return const SizedBox.shrink();
    }
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Semantics(
        button: true,
        child: Material(
          color: backgroundColor ?? context.customColors.disabledColor,
          borderRadius: BorderRadius.circular(8.r),
          child: InkWell(
            onTap: onTap ?? () => context.pop(),
            borderRadius: BorderRadius.circular(8.r),
            child: SizedBox(
              width: 45.w,
              height: 45.h,
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: iconColor ?? context.customColors.primary,
                size: 20.sp,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
