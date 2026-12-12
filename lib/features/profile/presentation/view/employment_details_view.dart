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
              if (state is AuthUserLoading && user == null) {
                return Padding(
                  padding: EdgeInsets.symmetric(vertical: 48.h),
                  child: const Center(child: CircularProgressIndicator()),
                );
              }
              final String? teamName =
                  user?.profile.team?.name ?? user?.team?['name']?.toString();
              final String statusLabel = user == null
                  ? '-'
                  : (user.isActive
                        ? 'profile.statusValue'.tr()
                        : 'profile.statusInactive'.tr());
              final List<(String, String)> details = <(String, String)>[
                ('profile.employeeId', user?.employeeId ?? '-'),
                ('profile.jobTitle', formatUserRoleLabel(user?.role)),
                ('profile.company', user?.profile.company?.name ?? '-'),
                ('profile.branch', user?.profile.branch?.name ?? '-'),
                if (teamName != null && teamName.trim().isNotEmpty)
                  ('tasks.team', teamName.trim()),
                ('profile.status', statusLabel),
              ];
              return Column(
                children: <Widget>[
                  if (state is AuthUserFailure)
                    Padding(
                      padding: EdgeInsets.only(bottom: 16.h),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              state.message,
                              style: FontStyles.caption(context),
                            ),
                          ),
                          TextButton(
                            onPressed: () =>
                                context.read<AuthCubit>().loadCurrentUser(
                                  forceRefresh: true,
                                  useCachedUser: true,
                                ),
                            child: Text('common.retry'.tr()),
                          ),
                        ],
                      ),
                    ),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    decoration: BoxDecoration(
                      color: context.colors.surface,
                      border: Border.all(color: context.colors.border),
                      borderRadius: BorderRadius.circular(18.r),
                    ),
                    child: Material(
                      type: MaterialType.transparency,
                      child: Column(
                        children: <Widget>[
                          for (int i = 0; i < details.length; i++) ...<Widget>[
                            ListTile(
                              contentPadding: EdgeInsets.symmetric(
                                vertical: 4.h,
                              ),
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
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

String formatUserRoleLabel(String? rawRole) {
  final String normalized = (rawRole ?? '').trim().toLowerCase();
  if (normalized.isEmpty) return '-';
  return switch (normalized) {
    'super_admin' => 'profile.roles.superAdmin'.tr(),
    'hr_manager' => 'profile.roles.hrManager'.tr(),
    'admin' => 'profile.roles.admin'.tr(),
    'manager' => 'profile.roles.manager'.tr(),
    'employee' => 'profile.roles.employee'.tr(),
    _ =>
      rawRole!
          .trim()
          .split(RegExp(r'[_\s]+'))
          .where((String segment) => segment.isNotEmpty)
          .map(
            (String segment) =>
                '${segment[0].toUpperCase()}${segment.substring(1)}',
          )
          .join(' '),
  };
}
