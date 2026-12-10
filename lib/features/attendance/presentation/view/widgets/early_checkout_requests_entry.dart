import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../core/di/service_locator.dart';
import '../../../../../core/navigation/app_routes.dart';
import '../../../../../core/navigation/navigation_context_extension.dart';
import '../../../../../core/network/auth_session_manager.dart';

class EarlyCheckoutRequestsEntry extends StatelessWidget {
  const EarlyCheckoutRequestsEntry({super.key});

  static bool isVisibleForRole(String? role) =>
      AuthSessionManager.isSuperAdminRole(role);

  @override
  Widget build(BuildContext context) {
    final String? role = getIt.isRegistered<AuthSessionManager>()
        ? getIt<AuthSessionManager>().userRole
        : null;
    if (!isVisibleForRole(role)) return const SizedBox.shrink();
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        key: const ValueKey<String>('early-checkout-requests-entry'),
        onPressed: () => context.pushNamed(AppRoutes.earlyCheckoutRequestsName),
        icon: const Icon(Icons.exit_to_app_rounded),
        label: Text('attendance.earlyCheckout.requestsEntry'.tr()),
      ),
    );
  }
}
