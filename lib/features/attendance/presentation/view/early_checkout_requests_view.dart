import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/service_locator.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/network/auth_session_manager.dart';
import '../../../../core/theming/app_colors_extension.dart';
import '../../../../core/theming/font_styles.dart';
import '../../../../core/widgets/feedback/custom_empty_widget.dart';
import '../../../../core/widgets/loading/custom_circle_progress_indicator.dart';
import '../../domain/entities/early_checkout_request_entity.dart';
import '../manager/early_checkout_requests_cubit.dart';
import '../manager/early_checkout_requests_state.dart';

class EarlyCheckoutRequestsView extends StatefulWidget {
  const EarlyCheckoutRequestsView({super.key});

  @override
  State<EarlyCheckoutRequestsView> createState() =>
      _EarlyCheckoutRequestsViewState();
}

class _EarlyCheckoutRequestsViewState extends State<EarlyCheckoutRequestsView> {
  static const List<String> _statuses = <String>[
    'pending',
    'approved',
    'rejected',
    'all',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final AuthSessionManager? session =
          getIt.isRegistered<AuthSessionManager>()
          ? getIt<AuthSessionManager>()
          : null;
      if (session?.isAuthenticated != true ||
          !AuthSessionManager.isSuperAdminRole(session?.userRole)) {
        context.go(AppRoutes.home);
        return;
      }
      context.read<EarlyCheckoutRequestsCubit>().load(
        languageCode: context.locale.languageCode,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;

    return BlocConsumer<EarlyCheckoutRequestsCubit, EarlyCheckoutRequestsState>(
      listener: (BuildContext context, EarlyCheckoutRequestsState state) {
        final String? feedback = state.feedbackMessage?.trim();
        if (feedback != null && feedback.isNotEmpty) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(feedback)));
        } else if (state.errorMessage != null && state.requests.isNotEmpty) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.errorMessage!)));
        }
      },
      builder: (BuildContext context, EarlyCheckoutRequestsState state) {
        final EarlyCheckoutRequestsCubit cubit = context
            .read<EarlyCheckoutRequestsCubit>();
        return Scaffold(
          backgroundColor: colors.background,
          appBar: AppBar(
            title: Text('attendance.earlyCheckout.requestsTitle'.tr()),
            leading: IconButton(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
            ),
          ),
          body: SafeArea(
            child: Column(
              children: <Widget>[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 12.h),
                  child: Row(
                    children: _statuses
                        .map((String status) {
                          final bool selected = state.statusFilter == status;
                          return Padding(
                            padding: EdgeInsetsDirectional.only(end: 8.w),
                            child: ChoiceChip(
                              label: Text('requests.$status'.tr()),
                              selected: selected,
                              onSelected: (_) => cubit.load(
                                languageCode: context.locale.languageCode,
                                status: status,
                              ),
                            ),
                          );
                        })
                        .toList(growable: false),
                  ),
                ),
                Expanded(child: _body(context, state, cubit)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _body(
    BuildContext context,
    EarlyCheckoutRequestsState state,
    EarlyCheckoutRequestsCubit cubit,
  ) {
    if (state.isLoading && state.requests.isEmpty) {
      return const Center(child: CustomCircleProgressIndicator());
    }
    if (state.isUnauthorized) {
      return Center(child: Text('attendance.absences.sessionExpired'.tr()));
    }
    if (state.isForbidden) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(24.r),
          child: Text(
            'attendance.earlyCheckout.forbidden'.tr(),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    if (state.errorMessage != null && state.requests.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(state.errorMessage!, textAlign: TextAlign.center),
            TextButton(
              onPressed: () =>
                  cubit.load(languageCode: context.locale.languageCode),
              child: Text('Retry'.tr()),
            ),
          ],
        ),
      );
    }
    if (state.requests.isEmpty) {
      return CustomEmptyWidget(
        title: 'attendance.earlyCheckout.emptyRequests'.tr(),
      );
    }
    return RefreshIndicator(
      onRefresh: () => cubit.load(languageCode: context.locale.languageCode),
      child: ListView.separated(
        padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 24.h),
        itemCount: state.requests.length,
        separatorBuilder: (_, _) => SizedBox(height: 12.h),
        itemBuilder: (BuildContext context, int index) {
          final EarlyCheckoutRequestEntity request = state.requests[index];
          final bool isProcessing =
              state.processingAttendanceId == request.attendanceId;
          return _EarlyCheckoutRequestCard(
            request: request,
            isProcessing: isProcessing,
            onApprove: () => cubit.decide(
              attendanceId: request.attendanceId,
              action: 'approve',
              languageCode: context.locale.languageCode,
            ),
            onReject: () => _confirmDecision(
              context,
              cubit: cubit,
              request: request,
              action: 'reject',
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmDecision(
    BuildContext context, {
    required EarlyCheckoutRequestsCubit cubit,
    required EarlyCheckoutRequestEntity request,
    required String action,
  }) async {
    final bool isApprove = action == 'approve';
    final String? reason = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) => _EarlyCheckoutDecisionDialog(
        employeeName: request.employeeName,
        isApprove: isApprove,
      ),
    );
    if (reason != null && context.mounted) {
      await cubit.decide(
        attendanceId: request.attendanceId,
        action: action,
        reason: reason.isEmpty ? null : reason,
        languageCode: context.locale.languageCode,
      );
    }
  }
}

class _EarlyCheckoutDecisionDialog extends StatefulWidget {
  const _EarlyCheckoutDecisionDialog({
    required this.employeeName,
    required this.isApprove,
  });

  final String employeeName;
  final bool isApprove;

  @override
  State<_EarlyCheckoutDecisionDialog> createState() =>
      _EarlyCheckoutDecisionDialogState();
}

class _EarlyCheckoutDecisionDialogState
    extends State<_EarlyCheckoutDecisionDialog> {
  final TextEditingController _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        (widget.isApprove
                ? 'attendance.earlyCheckout.approveTitle'
                : 'attendance.earlyCheckout.rejectTitle')
            .tr(),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(widget.employeeName, style: FontStyles.cardTitle(context)),
          SizedBox(height: 12.h),
          TextField(
            controller: _reasonController,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'attendance.earlyCheckout.decisionReasonHint'.tr(),
            ),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('cancel'.tr()),
        ),
        TextButton(
          onPressed: () =>
              Navigator.of(context).pop(_reasonController.text.trim()),
          child: Text(
            (widget.isApprove
                    ? 'attendance.earlyCheckout.approve'
                    : 'attendance.earlyCheckout.reject')
                .tr(),
          ),
        ),
      ],
    );
  }
}

class _EarlyCheckoutRequestCard extends StatelessWidget {
  const _EarlyCheckoutRequestCard({
    required this.request,
    required this.isProcessing,
    required this.onApprove,
    required this.onReject,
  });

  final EarlyCheckoutRequestEntity request;
  final bool isProcessing;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;
    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  request.employeeName.isEmpty
                      ? '#${request.attendanceId}'
                      : request.employeeName,
                  style: FontStyles.sansBold(
                    context,
                    fontSize: 16.sp,
                    color: colors.onBackground,
                  ),
                ),
              ),
              if (request.status != null) _StatusBadge(status: request.status!),
            ],
          ),
          if (request.employeeCode != null) ...<Widget>[
            SizedBox(height: 4.h),
            Text(request.employeeCode!, style: FontStyles.caption(context)),
          ],
          if (request.branchName != null) ...<Widget>[
            SizedBox(height: 6.h),
            Text(
              '${'attendance.absences.branch'.tr()}: ${request.branchName}',
              style: FontStyles.body(context),
            ),
          ],
          if (request.date != null || request.checkIn != null) ...<Widget>[
            SizedBox(height: 6.h),
            Text(
              <String>[
                if (request.date != null) request.date!,
                if (request.checkIn != null) request.checkIn!,
              ].join(' · '),
              style: FontStyles.caption(context),
            ),
          ],
          if (request.reason != null) ...<Widget>[
            SizedBox(height: 8.h),
            Text(request.reason!, style: FontStyles.body(context)),
          ],
          if (request.isPending) ...<Widget>[
            SizedBox(height: 14.h),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    onPressed: isProcessing ? null : onReject,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.error,
                      side: BorderSide(color: colors.error),
                    ),
                    child: Text('attendance.earlyCheckout.reject'.tr()),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: ElevatedButton(
                    onPressed: isProcessing ? null : onApprove,
                    child: isProcessing
                        ? SizedBox(
                            width: 16.r,
                            height: 16.r,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colors.onPrimary,
                            ),
                          )
                        : Text('attendance.earlyCheckout.approve'.tr()),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;
    final String normalized = status.trim().toLowerCase();
    final (String label, Color fg, Color bg) = switch (normalized) {
      'pending' || 'requested' || 'waiting' => (
        'requests.pending'.tr(),
        colors.warning,
        colors.warningTint,
      ),
      'approved' => (
        'requests.approved'.tr(),
        colors.success,
        colors.successTint,
      ),
      'rejected' => (
        'requests.rejected'.tr(),
        colors.error,
        colors.error.withValues(alpha: 0.14),
      ),
      _ => (status, colors.aiAccent, colors.aiTint),
    };
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Text(
        label,
        style: FontStyles.sansSemiBold(context, fontSize: 11.sp, color: fg),
      ),
    );
  }
}
