import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../core/di/service_locator.dart';
import '../../../../../core/navigation/app_routes.dart';
import '../../../../../core/navigation/navigation_context_extension.dart';
import '../../../../../core/network/auth_session_manager.dart';

class HistoryAbsencesEntry extends StatelessWidget {
  const HistoryAbsencesEntry({super.key});

  static bool isVisibleForRole(String? role) =>
      AuthSessionManager.isAdminRole(role);

  @override
  Widget build(BuildContext context) {
    final String? role = getIt.isRegistered<AuthSessionManager>()
        ? getIt<AuthSessionManager>().userRole
        : null;
    final bool isAdmin = isVisibleForRole(role);
    if (!isAdmin) return const SizedBox.shrink();
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        key: const ValueKey<String>('history-absences-entry'),
        onPressed: () => context.pushNamed(AppRoutes.absencesName),
        icon: const Icon(Icons.person_off_outlined),
        label: Text('attendance.absences.entry'.tr()),
      ),
    );
  }
}
