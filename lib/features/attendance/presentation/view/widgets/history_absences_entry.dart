import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../core/navigation/app_routes.dart';
import '../../../../../core/navigation/navigation_context_extension.dart';

class HistoryAbsencesEntry extends StatelessWidget {
  const HistoryAbsencesEntry({super.key, this.role});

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
        key: const ValueKey<String>('history-absences-entry'),
        onPressed: () => context.pushNamed(AppRoutes.absencesName),
        icon: const Icon(Icons.person_off_outlined),
        label: Text('attendance.absences.entry'.tr()),
      ),
    );
  }
}
