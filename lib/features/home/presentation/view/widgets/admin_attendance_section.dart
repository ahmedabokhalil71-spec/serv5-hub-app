import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import '../../../../../core/network/auth_session_manager.dart';
import '../../../../../core/theming/app_colors_extension.dart';
import '../../../../../core/theming/font_styles.dart';
import 'home_section_heading.dart';

class AdminAttendanceSection extends StatelessWidget {
  const AdminAttendanceSection({
    required this.role,
    required this.onOpenOverview,
    required this.onOpenAbsences,
    required this.onOpenEarlyCheckoutRequests,
    super.key,
  });

  final String? role;
  final VoidCallback onOpenOverview;
  final VoidCallback onOpenAbsences;
  final VoidCallback onOpenEarlyCheckoutRequests;

  static bool isVisibleForRole(String? role) =>
      AuthSessionManager.isAdminRole(role);

  @override
  Widget build(BuildContext context) {
    if (!isVisibleForRole(role)) return const SizedBox.shrink();

    final AppColorsExtension colors = context.colors;
    final bool isSuperAdmin = AuthSessionManager.isSuperAdminRole(role);

    final List<_AdminActionItem> items = <_AdminActionItem>[
      _AdminActionItem(
        tileKey: const ValueKey<String>('home-admin-overview-tile'),
        title: 'attendance.overview.title'.tr(),
        subtitle: 'home.adminTools.overviewSubtitle'.tr(),
        icon: Icons.analytics_outlined,
        iconColor: colors.primary,
        iconBackground: colors.selectedTint,
        onTap: onOpenOverview,
      ),
      _AdminActionItem(
        tileKey: const ValueKey<String>('home-admin-absences-tile'),
        title: 'attendance.absences.entry'.tr(),
        subtitle: 'home.adminTools.absencesSubtitle'.tr(),
        icon: Icons.person_off_outlined,
        iconColor: colors.warning,
        iconBackground: colors.warningTint,
        onTap: onOpenAbsences,
      ),
      if (isSuperAdmin)
        _AdminActionItem(
          tileKey: const ValueKey<String>('home-admin-early-checkout-tile'),
          title: 'attendance.earlyCheckout.requestsEntry'.tr(),
          subtitle: 'home.adminTools.earlyCheckoutSubtitle'.tr(),
          icon: Icons.exit_to_app_rounded,
          iconColor: colors.aiAccent,
          iconBackground: colors.aiTint,
          onTap: onOpenEarlyCheckoutRequests,
        ),
    ];

    return Column(
      key: const ValueKey<String>('home-admin-attendance-section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        HomeSectionHeading(title: 'home.adminTools.title'.tr()),
        SizedBox(height: 8.h),
        Material(
          color: colors.surface,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: colors.border, width: 1.2),
            borderRadius: BorderRadius.circular(18.r),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: <Widget>[
              for (int index = 0; index < items.length; index++) ...<Widget>[
                _AdminActionRow(item: items[index]),
                if (index < items.length - 1)
                  Divider(height: 1.h, indent: 68.w, color: colors.border),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _AdminActionItem {
  const _AdminActionItem({
    required this.tileKey,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.onTap,
  });

  final ValueKey<String> tileKey;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final VoidCallback onTap;
}

class _AdminActionRow extends StatelessWidget {
  const _AdminActionRow({required this.item});

  final _AdminActionItem item;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;

    return Semantics(
      button: true,
      label: item.title,
      hint: item.subtitle,
      child: InkWell(
        key: item.tileKey,
        onTap: item.onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 13.h),
          child: Row(
            children: <Widget>[
              Container(
                width: 42.r,
                height: 42.r,
                decoration: BoxDecoration(
                  color: item.iconBackground,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                alignment: Alignment.center,
                child: Icon(item.icon, size: 21.r, color: item.iconColor),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FontStyles.sansBold(
                        context,
                        fontSize: 13.5.sp,
                        color: colors.onBackground,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      item.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: FontStyles.sansRegular(
                        context,
                        fontSize: 11.5.sp,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              Icon(
                Icons.chevron_right_rounded,
                size: 20.r,
                color: colors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
