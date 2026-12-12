import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../core/navigation/app_routes.dart';
import '../../../../../core/navigation/navigation_context_extension.dart';

class EarlyCheckoutRequestsEntry extends StatelessWidget {
  const EarlyCheckoutRequestsEntry({super.key, this.role});

  final String? role;

  static bool isVisibleForRole(String? role) =>
      role?.trim().toLowerCase() == 'super_admin';

  @override
  Widget build(BuildContext context) {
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
