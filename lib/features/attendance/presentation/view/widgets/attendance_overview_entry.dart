import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../core/di/service_locator.dart';
import '../../../../../core/navigation/app_routes.dart';
import '../../../../../core/navigation/navigation_context_extension.dart';
import '../../../../../core/network/auth_session_manager.dart';

class AttendanceOverviewEntry extends StatelessWidget {
  const AttendanceOverviewEntry({super.key});

  static bool isVisibleForRole(String? role) =>
      AuthSessionManager.isAdminRole(role);

  @override
  Widget build(BuildContext context) {
    final AuthSessionManager? session = getIt.isRegistered<AuthSessionManager>()
        ? getIt<AuthSessionManager>()
        : null;
    if (!isVisibleForRole(session?.userRole)) return const SizedBox.shrink();
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        key: const ValueKey<String>('attendance-overview-entry'),
        onPressed: () => context.pushNamed(AppRoutes.attendanceOverviewName),
        icon: const Icon(Icons.analytics_outlined),
        label: Text('attendance.overview.title'.tr()),
      ),
    );
  }
}
