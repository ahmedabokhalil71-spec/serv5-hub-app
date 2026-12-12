import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theming/app_colors_extension.dart';
import '../../../../core/theming/app_theme_mode.dart';
import '../../../../core/theming/font_styles.dart';
import '../../../../core/theming/theme_cubit.dart';
import '../../../../core/utils/extensions/context_extension.dart';
import '../../../../core/widgets/feedback/custom_confirmation_dialog.dart';
import '../../../auth/domain/entities/current_user.dart';
import '../../../auth/presentation/manager/auth_state.dart';
import '../../../auth/presentation/manager/auth_cubit.dart';
import 'employment_details_view.dart';
import 'settings_view.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  final GlobalKey _themeButtonKey = GlobalKey();

  void _showPictureMessage() {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('profile.pictureUnavailable'.tr())));
  }

  String _themeLabel(AppThemeMode mode) => switch (mode) {
    AppThemeMode.light => 'profile.themeLight'.tr(),
    AppThemeMode.dark => 'profile.themeDark'.tr(),
    AppThemeMode.system => 'profile.themeSystem'.tr(),
  };

  void _changeTheme() {
    final ThemeCubit cubit = context.read<ThemeCubit>();

    final Brightness platform = MediaQuery.platformBrightnessOf(context);

    final bool currentIsDark = cubit.state.resolvedIsDark(platform);

    final AppThemeMode targetMode = currentIsDark
        ? AppThemeMode.light
        : AppThemeMode.dark;

    final RenderObject? renderObject = _themeButtonKey.currentContext
        ?.findRenderObject();

    Offset? origin;

    if (renderObject is RenderBox && renderObject.hasSize) {
      origin = renderObject.localToGlobal(
        renderObject.size.center(Offset.zero),
      );
    }

    cubit.setMode(targetMode, transitionOffset: origin);
  }

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;
    final Widget content = BlocListener<AuthCubit, AuthState>(
      listener: (BuildContext context, AuthState state) {
        if (state is AuthLoggedOut) {
          context.go(AppRoutes.login);
        } else if (state is AuthLogoutFailure) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(state.message)));
        } else if (state is AuthUserFailure) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(state.message)));
        }
      },
      child: ListView(
        padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 28.h),
        children: <Widget>[
          BlocBuilder<AuthCubit, AuthState>(
            builder: (BuildContext context, AuthState state) {
              final CurrentUser? user = userFromAuthState(state);
              return Column(
                children: <Widget>[
                  _ProfileHeader(
                    user: user,
                    isLoading: state is AuthUserLoading,
                    onEditPicture: _showPictureMessage,
                  ),
                  // context.gapH(16),
                  // _ProfileDetails(user: user),
                ],
              );
            },
          ),
          context.gapH(24),
          _section(context, 'profile.myAccount', <Widget>[
            _menuTile(
              context,
              Icons.person_outline_rounded,
              'profile.personalInformation',
              () => context.push(AppRoutes.personalInformation),
            ),
            _menuTile(
              context,
              Icons.badge_outlined,
              'profile.employmentDetails',
              () => context.push(AppRoutes.employmentDetails),
            ),
          ]),
          context.gapH(18),
          _section(context, 'profile.preferences', <Widget>[
            _menuTile(
              context,
              Icons.language_rounded,
              'profile.language',
              () => showLanguagePicker(context),
            ),

            _menuTile(
              context,
              Icons.notifications_none_rounded,
              'profile.notificationPreferences',
              () => context.push(AppRoutes.settings),
            ),
          ]),
          context.gapH(18),
          _section(context, 'profile.supportInformation', <Widget>[
            _menuTile(
              context,
              Icons.info_outline_rounded,
              'profile.aboutApp',
              () => context.push(AppRoutes.settings),
            ),
            _menuTile(
              context,
              Icons.privacy_tip_outlined,
              'profile.privacyPolicy',
              () => context.push(AppRoutes.privacyPolicy),
            ),
            _menuTile(
              context,
              Icons.description_outlined,
              'profile.terms',
              () => context.push(AppRoutes.termsAndConditions),
            ),
          ]),
          context.gapH(18),
          _section(context, 'profile.account', <Widget>[
            BlocBuilder<AuthCubit, AuthState>(
              builder: (BuildContext context, AuthState state) {
                final bool isLoggingOut = state is AuthLoggingOut;
                return ListTile(
                  contentPadding: EdgeInsets.symmetric(horizontal: 14.w),
                  leading: isLoggingOut
                      ? SizedBox(
                          width: 20.r,
                          height: 20.r,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colors.secondary,
                          ),
                        )
                      : Icon(Icons.logout_rounded, color: colors.secondary),
                  title: Text(
                    'profile.logout'.tr(),
                    style: FontStyles.cardTitle(
                      context,
                      color: colors.secondary,
                    ),
                  ),
                  onTap: isLoggingOut
                      ? null
                      : () => showDialog<void>(
                          context: context,
                          builder: (_) => CustomConfirmationDialog(
                            title: 'profile.logoutTitle'.tr(),
                            subtitle: 'profile.logoutMessage'.tr(),
                            confirmText: 'profile.confirm'.tr(),
                            cancelText: 'profile.cancel'.tr(),
                            confirmColor: colors.secondary,
                            onConfirm: () => context.read<AuthCubit>().logout(),
                          ),
                        ),
                );
              },
            ),
          ]),
        ],
      ),
    );
    if (widget.embedded) return content;
    return Scaffold(
      appBar: AppBar(
        title: Text('profile.title'.tr()),
        actions: <Widget>[
          BlocBuilder<ThemeCubit, AppThemeMode>(
            builder: (BuildContext context, AppThemeMode mode) {
              final Brightness platform = MediaQuery.platformBrightnessOf(
                context,
              );
              final bool currentIsDark = mode.resolvedIsDark(platform);
              final AppThemeMode targetMode = currentIsDark
                  ? AppThemeMode.light
                  : AppThemeMode.dark;
              final AppColorsExtension colors = context.colors;
              return IconButton(
                key: _themeButtonKey,
                tooltip: 'profile.themeSwitchTo'.tr(
                  namedArgs: <String, String>{'mode': _themeLabel(targetMode)},
                ),
                icon: Icon(
                  currentIsDark
                      ? Icons.dark_mode_rounded
                      : Icons.light_mode_rounded,
                  color: colors.onBackground,
                ),
                onPressed: _changeTheme,
              );
            },
          ),
        ],
      ),
      body: content,
    );
  }

  Widget _section(BuildContext context, String title, List<Widget> children) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title.tr(), style: FontStyles.sectionTitle(context)),
          context.gapH(8),
          Container(
            decoration: BoxDecoration(
              color: context.colors.surfaceElevated,
              border: Border.all(color: context.colors.border),
              borderRadius: BorderRadius.circular(18.r),
            ),
            // Fix: ListTile ink splashes require a Material ancestor.
            child: Material(
              color: Colors.transparent,
              child: Column(children: children),
            ),
          ),
        ],
      );

  Widget _menuTile(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback onTap, {
    Widget? subtitle,
  }) => ListTile(
    contentPadding: EdgeInsets.symmetric(horizontal: 14.w),
    leading: Icon(icon, color: context.colors.primary),
    title: Text(label.tr(), style: FontStyles.cardTitle(context)),
    subtitle: subtitle,
    trailing: Icon(
      Directionality.of(context) == TextDirection.rtl
          ? Icons.chevron_left_rounded
          : Icons.chevron_right_rounded,
      color: context.colors.textSecondary,
    ),
    onTap: onTap,
  );
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.user,
    required this.isLoading,
    required this.onEditPicture,
  });

  final CurrentUser? user;
  final bool isLoading;
  final VoidCallback onEditPicture;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;
    final String? userName = user?.name.trim();
    final String? displayName = isLoading
        ? 'profile.loading'.tr()
        : (userName?.isNotEmpty ?? false)
        ? userName
        : null;
    final String identitySummary;
    if (isLoading) {
      identitySummary = 'profile.loading'.tr();
    } else if (user == null) {
      identitySummary = '-';
    } else {
      final CurrentUser loadedUser = user!;
      identitySummary = '${loadedUser.employeeId} • ${loadedUser.email}';
    }
    return Container(
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: colors.brandNavy,
        borderRadius: BorderRadius.circular(22.r),
      ),
      child: Row(
        children: <Widget>[
          Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              CircleAvatar(
                radius: 38.r,
                backgroundColor: colors.primary,
                child: Text(
                  _initials(user?.name ?? 'Serv5'),
                  style: FontStyles.sansBold(
                    context,
                    fontSize: 20.sp,
                    color: colors.onPrimary,
                  ),
                ),
              ),
            ],
          ),
          context.gapW(16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (displayName != null)
                  Text(
                    displayName,
                    style: FontStyles.sansBold(
                      context,
                      fontSize: 20.sp,
                      color: colors.onBrand,
                    ),
                  ),
                context.gapH(4),
                Text(
                  user == null ? '-' : formatUserRoleLabel(user?.role),
                  style: FontStyles.sansRegular(
                    context,
                    fontSize: 13.sp,
                    color: colors.onBrand.withValues(alpha: .8),
                  ),
                ),
                context.gapH(10),
                Text(
                  identitySummary,
                  style: FontStyles.sansRegular(
                    context,
                    fontSize: 11.sp,
                    color: colors.onBrand.withValues(alpha: .7),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _initials(String value) {
    final List<String> names = value
        .trim()
        .split(RegExp(r'\s+'))
        .where((String name) => name.isNotEmpty)
        .toList();
    if (names.isEmpty) return 'U';
    if (names.length == 1) return names.first[0].toUpperCase();
    return '${names.first[0]}${names.last[0]}'.toUpperCase();
  }
}
