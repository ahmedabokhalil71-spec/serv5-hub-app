import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import '../../../../core/theming/font_styles.dart';
import '../../../auth/domain/entities/current_user.dart';
import '../../../auth/presentation/manager/auth_cubit.dart';
import '../../../auth/presentation/manager/auth_state.dart';

class PersonalInformationView extends StatelessWidget {
  const PersonalInformationView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('profile.personalInformation'.tr())),
      body: ListView(
        padding: EdgeInsets.all(20.w),
        children: [
          BlocBuilder<AuthCubit, AuthState>(
            builder: (BuildContext context, AuthState state) {
              final CurrentUser? user = userFromAuthState(state);
              if (state is AuthUserLoading && user == null) {
                return Padding(
                  padding: EdgeInsets.symmetric(vertical: 48.h),
                  child: const Center(child: CircularProgressIndicator()),
                );
              }

              return Column(
                children: [
                  if (state is AuthUserFailure) ...[
                    Padding(
                      padding: EdgeInsets.only(bottom: 16.h),
                      child: Row(
                        children: [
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
                  ],
                  _field(context, 'profile.fullName', user?.name ?? '-'),
                  _field(context, 'profile.email', user?.email ?? '-'),
                  _field(context, 'profile.phone', user?.profile.phone ?? '-'),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _field(BuildContext context, String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: 16.h),
      child: TextFormField(
        key: ValueKey<String>('$label:$value'),
        initialValue: value,
        readOnly: true,
        canRequestFocus: false,
        enableInteractiveSelection: false,
        showCursor: false,
        mouseCursor: SystemMouseCursors.basic,
        style: FontStyles.body(context),
        decoration: InputDecoration(labelText: label.tr()),
      ),
    );
  }
}
