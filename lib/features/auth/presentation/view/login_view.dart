import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import 'package:serv5_hub/core/navigation/app_routes.dart';
import 'package:serv5_hub/core/theming/app_colors_extension.dart';
import 'package:serv5_hub/core/theming/font_styles.dart';
import 'package:serv5_hub/core/widgets/feedback/custom_snack_bar.dart';

import '../manager/auth_cubit.dart';
import '../manager/auth_state.dart';
import 'widgets/auth_brand.dart';

class LoginView extends StatefulWidget {
  const LoginView({this.showSessionExpired = false, super.key});

  final bool showSessionExpired;

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _rememberMe = true;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      if (widget.showSessionExpired) {
        CustomSnackBar.show(
          context: context,
          message: 'login.sessionExpired'.tr(),
          isError: true,
        );
      }
    });
  }

  Future<void> _submit() async {
    if (_emailController.text.trim().isEmpty ||
        _passwordController.text.isEmpty) {
      CustomSnackBar.show(
        context: context,
        message: 'login.credentialsRequired'.tr(),
        isError: true,
      );
      return;
    }

    final bool signedIn = await context.read<AuthCubit>().signIn(
      identifier: _emailController.text.trim(),
      password: _passwordController.text,
      rememberMe: _rememberMe,
    );

    if (!mounted) return;

    if (signedIn) {
      context.go(AppRoutes.home);
      return;
    }

    final AuthState state = context.read<AuthCubit>().state;

    CustomSnackBar.show(
      context: context,
      message: switch (state) {
        AuthSignInFailure(message: 'login.invalidCredentials') =>
          'login.invalidCredentials'.tr(),
        AuthFailure(:final message) => message,
        _ => 'login.invalidCredentials'.tr(),
      },
      isError: true,
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isSubmitting = context.select(
      (AuthCubit cubit) => cubit.state is AuthSubmitting,
    );

    final TextStyle labelStyle = FontStyles.sansBold(
      context,
      fontSize: 11.sp,
      color: context.colors.textSecondary,
    );

    final OutlineInputBorder inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12.r),
      borderSide: BorderSide(color: context.colors.border),
    );

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(25.w, 24.h, 25.w, 30.h),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight > 54.h
                      ? constraints.maxHeight - 54.h
                      : 0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AuthBrand(),
                    SizedBox(height: 48.h),

                    Text(
                      'login.welcome'.tr(),
                      style: FontStyles.sansBold(
                        context,
                        fontSize: 26.sp,
                        color: context.colors.onBackground,
                        letterSpacing: -0.5,
                      ),
                    ),
                    SizedBox(height: 8.h),

                    Text(
                      'login.subtitle'.tr(),
                      style: FontStyles.sansRegular(
                        context,
                        fontSize: 13.sp,
                        color: context.colors.textSecondary,
                        height: 1.45,
                      ),
                    ),
                    SizedBox(height: 27.h),

                    AutofillGroup(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text('login.emailLabel'.tr(), style: labelStyle),
                          SizedBox(height: 6.h),
                          TextField(
                            controller: _emailController,
                            keyboardType: TextInputType.text,
                            textInputAction: TextInputAction.next,
                            autofillHints: const <String>[
                              AutofillHints.username,
                            ],
                            textAlign: TextAlign.start,
                            style: FontStyles.sansRegular(
                              context,
                              fontSize: 13.sp,
                              color: context.colors.textPrimary,
                            ),
                            decoration: InputDecoration(
                              hintText: 'login.emailHint'.tr(),
                              hintStyle: FontStyles.sansRegular(
                                context,
                                fontSize: 13.sp,
                                color: context.colors.textSecondary,
                              ),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 13.w,
                                vertical: 18.h,
                              ),
                              border: inputBorder,
                              enabledBorder: inputBorder,
                              focusedBorder: inputBorder.copyWith(
                                borderSide: BorderSide(
                                  color: context.colors.primary,
                                  width: 1.5.r,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: 14.h),
                          Text('login.passwordLabel'.tr(), style: labelStyle),
                          SizedBox(height: 6.h),
                          TextField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            autofillHints: const <String>[
                              AutofillHints.password,
                            ],
                            onSubmitted: (_) {
                              if (!isSubmitting) {
                                _submit();
                              }
                            },
                            textAlign: TextAlign.start,
                            style: FontStyles.sansRegular(
                              context,
                              fontSize: 13.sp,
                              color: context.colors.textPrimary,
                            ),
                            decoration: InputDecoration(
                              hintText: 'login.passwordHint'.tr(),
                              hintStyle: FontStyles.sansRegular(
                                context,
                                fontSize: 13.sp,
                                color: context.colors.textSecondary,
                              ),
                              suffixIcon: TextButton(
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                                child: Text(
                                  _obscurePassword
                                      ? 'login.show'.tr()
                                      : 'login.hide'.tr(),
                                  style: FontStyles.sansBold(
                                    context,
                                    fontSize: 12.sp,
                                    color: context.colors.primary,
                                  ),
                                ),
                              ),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 13.w,
                                vertical: 18.h,
                              ),
                              border: inputBorder,
                              enabledBorder: inputBorder,
                              focusedBorder: inputBorder.copyWith(
                                borderSide: BorderSide(
                                  color: context.colors.primary,
                                  width: 1.5.r,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: 10.h),

                    Row(
                      children: [
                        InkWell(
                          onTap: () =>
                              setState(() => _rememberMe = !_rememberMe),
                          borderRadius: BorderRadius.circular(8.r),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 24.w,
                                height: 24.w,
                                child: Checkbox(
                                  key: const ValueKey<String>(
                                    'login-remember-me',
                                  ),
                                  value: _rememberMe,
                                  onChanged: (bool? value) => setState(
                                    () => _rememberMe = value ?? false,
                                  ),
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                              ),
                              SizedBox(width: 8.w),
                              Text(
                                'login.remember'.tr(),
                                style: FontStyles.sansMedium(
                                  context,
                                  fontSize: 12.sp,
                                  color: context.colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    SizedBox(height: 24.h),

                    SizedBox(
                      height: 51.h,
                      child: ElevatedButton(
                        onPressed: isSubmitting ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: context.colors.primary,
                          foregroundColor: context.colors.onPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15.r),
                          ),
                        ),
                        child: isSubmitting
                            ? SizedBox(
                                width: 18.w,
                                height: 18.w,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.r,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    context.colors.onPrimary,
                                  ),
                                ),
                              )
                            : Text(
                                'login.signIn'.tr(),
                                style: FontStyles.sansRegular(
                                  context,
                                  fontSize: 13.sp,
                                  color: context.colors.onPrimary,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
