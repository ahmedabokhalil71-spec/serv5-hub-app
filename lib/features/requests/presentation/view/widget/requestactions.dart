import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import 'package:serv5_hub/core/theming/app_colors_extension.dart';
import 'package:serv5_hub/core/theming/font_styles.dart';
import 'package:serv5_hub/features/requests/presentation/manager/requests_cubit.dart';
import 'package:serv5_hub/features/requests/presentation/view/leave_request_screen.dart';
import 'package:serv5_hub/features/requests/presentation/view/permission_request_screen.dart';

class RequestActions extends StatefulWidget {
  const RequestActions({super.key});

  @override
  State<RequestActions> createState() => _RequestActionsState();
}

class _RequestActionsState extends State<RequestActions> {
  // متغير لتحديد الزرار المختار (0 للـ Leave و 1 للـ Permission)
  int? _selectedIndex;

  Future<void> _openRequest(int index) async {
    if (_selectedIndex != null) return;
    final RequestsCubit cubit = context.read<RequestsCubit>();
    cubit.clearSubmissionError();
    setState(() => _selectedIndex = index);
    final bool? submitted = await Navigator.of(context, rootNavigator: true)
        .push<bool>(
          MaterialPageRoute<bool>(
            builder: (_) => BlocProvider<RequestsCubit>.value(
              value: cubit,
              child: index == 0
                  ? const LeaveRequestScreen()
                  : const PermissionRequestScreen(),
            ),
          ),
        );
    if (!mounted) return;
    setState(() => _selectedIndex = null);
    if (submitted != true) return;

    final String? message = cubit.state.submissionMessage;
    await cubit.loadRequests(languageCode: context.locale.languageCode);
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(message ?? 'requests.requestSubmitted'.tr())),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;

    return Row(
      children: <Widget>[
        // 1. زرار Leave
        Expanded(
          child: Material(
            color: _selectedIndex == 0 ? colors.primary : colors.surface,
            borderRadius: BorderRadius.circular(20.r),
            child: InkWell(
              key: const ValueKey<String>('request-action-leave'),
              onTap: () => _openRequest(0),
              borderRadius: BorderRadius.circular(20.r),
              child: Container(
                height: 61.h,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(
                    color: _selectedIndex == 0 ? colors.primary : colors.border,
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(
                      Icons.add_rounded,
                      size: 18.r,
                      color: _selectedIndex == 0
                          ? colors.onPrimary
                          : colors.textPrimary,
                    ),
                    SizedBox(width: 5.w),
                    Flexible(
                      child: Text(
                        'requests.leave'.tr(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FontStyles.sansSemiBold(
                          context,
                          fontSize: 14.sp,
                          color: _selectedIndex == 0
                              ? colors.onPrimary
                              : colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: 10.w),

        // 2. زرار Permission
        Expanded(
          child: Material(
            color: _selectedIndex == 1 ? colors.primary : colors.surface,
            borderRadius: BorderRadius.circular(20.r),
            child: InkWell(
              key: const ValueKey<String>('request-action-permission'),
              onTap: () => _openRequest(1),
              borderRadius: BorderRadius.circular(20.r),
              child: Container(
                height: 61.h,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(
                    color: _selectedIndex == 1 ? colors.primary : colors.border,
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(
                      Icons.add_rounded,
                      size: 18.r,
                      color: _selectedIndex == 1
                          ? colors.onPrimary
                          : colors.textPrimary,
                    ),
                    SizedBox(width: 5.w),
                    Flexible(
                      child: Text(
                        'requests.permission'.tr(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FontStyles.sansSemiBold(
                          context,
                          fontSize: 14.sp,
                          color: _selectedIndex == 1
                              ? colors.onPrimary
                              : colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
