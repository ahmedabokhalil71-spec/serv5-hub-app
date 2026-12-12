import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../core/navigation/app_routes.dart';
import '../../../../../core/navigation/navigation_context_extension.dart';

class AttendanceOverviewEntry extends StatelessWidget {
  const AttendanceOverviewEntry({super.key, this.role});

  final String? role;

  static bool isVisibleForRole(String? role) {
    final String? normalized = role?.trim().toLowerCase();
    return normalized == 'admin' || normalized == 'super_admin';
  }

  @override
  Widget build(BuildContext context) {
    if (!isVisibleForRole(role)) return const SizedBox.shrink();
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
