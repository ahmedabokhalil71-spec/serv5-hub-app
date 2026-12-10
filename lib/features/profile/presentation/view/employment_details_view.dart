import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import '../../../../core/theming/app_colors_extension.dart';
import '../../../../core/theming/font_styles.dart';
import '../../../auth/domain/entities/current_user.dart';
import '../../../auth/presentation/manager/auth_cubit.dart';
import '../../../auth/presentation/manager/auth_state.dart';

class EmploymentDetailsView extends StatelessWidget {
  const EmploymentDetailsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('profile.employmentDetails'.tr())),
      body: ListView(
        padding: EdgeInsets.all(20.w),
        children: <Widget>[
          BlocBuilder<AuthCubit, AuthState>(
            builder: (BuildContext context, AuthState state) {
              final CurrentUser? user = userFromAuthState(state);
              final String? teamName =
                  user?.profile.team?.name ?? user?.team?['name']?.toString();
              final List<(String, String)> details = <(String, String)>[
                ('profile.employeeId', user?.employeeId ?? '-'),
                ('profile.jobTitle', user?.role ?? '-'),
                ('profile.company', user?.profile.company?.name ?? '-'),
                ('profile.branch', user?.profile.branch?.name ?? '-'),
                if (teamName != null && teamName.trim().isNotEmpty)
                  ('tasks.team', teamName.trim()),
                (
                  'profile.status',
                  user?.isActive == true ? 'profile.statusValue'.tr() : '-',
                ),
              ];
              return Container(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  border: Border.all(color: context.colors.border),
                  borderRadius: BorderRadius.circular(18.r),
                ),
                child: Column(
                  children: <Widget>[
                    for (int i = 0; i < details.length; i++) ...<Widget>[
                      ListTile(
                        contentPadding: EdgeInsets.symmetric(vertical: 4.h),
                        title: Text(
                          details[i].$1.tr(),
                          style: FontStyles.caption(context),
                        ),
                        subtitle: Text(
                          details[i].$2,
                          style: FontStyles.cardTitle(context),
                        ),
                      ),
                      if (i < details.length - 1) Divider(height: 1.h),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
