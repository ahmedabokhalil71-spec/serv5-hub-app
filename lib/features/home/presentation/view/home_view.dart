import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:serv5_hub/features/attendance/domain/entities/attendance_device_failure.dart';
import 'package:serv5_hub/features/attendance/domain/entities/attendance_entity.dart';
import 'package:serv5_hub/features/attendance/presentation/manager/check_in_cubit.dart';
import 'package:serv5_hub/features/attendance/presentation/manager/check_in_state.dart';
import 'package:serv5_hub/features/attendance/presentation/view/widgets/attendance_card.dart';
import 'package:serv5_hub/features/attendance/presentation/view/widgets/attendance_details_section.dart';
import 'package:serv5_hub/features/attendance/presentation/view/widgets/attendance_formatters.dart';

import '../../../../core/failure/failures.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/navigation/navigation_context_extension.dart';
import '../../../../core/theming/app_colors_extension.dart';
import '../../../../core/theming/font_styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../manager/home_cubit.dart';
import '../manager/home_state.dart';
import 'widgets/admin_attendance_section.dart';
import 'widgets/home_header.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  AppLifecycleListener? _lifecycleListener;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(
      onResume: () {
        if (!mounted) return;
        context.read<HomeCubit>().refreshGreeting();
        context.read<CheckInCubit>().loadTodayAttendance();
      },
    );
  }

  @override
  void dispose() {
    _lifecycleListener?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CheckInCubit, CheckInState>(
      listener: (BuildContext context, CheckInState checkInState) {
        if (checkInState is AttendanceLoaded) {
          context.read<HomeCubit>().recordAttendance(checkInState.attendance);
        } else if (checkInState is CheckInSuccess) {
          context.read<HomeCubit>().recordAttendance(
            checkInState.attendance,
            completedAction: checkInState.action,
          );
          final String message = checkInState.attendance.message?.trim() ?? '';
          final String fallbackMessage =
              checkInState.action == AttendanceAction.checkIn
              ? 'home.checkInSuccess'.tr()
              : 'home.checkOutSuccess'.tr();
          _showMessage(context, message.isEmpty ? fallbackMessage : message);
        } else if (checkInState is CheckInFailure) {
          _showMessage(context, _failureMessage(checkInState.failure));
        } else if (checkInState is AttendanceLoadFailure) {
          _showMessage(context, _failureMessage(checkInState.failure));
        } else if (checkInState is EarlyCheckoutRequestSuccess) {
          final String message = checkInState.message?.trim() ?? '';
          _showMessage(
            context,
            message.isEmpty
                ? 'attendance.earlyCheckout.requestSubmitted'.tr()
                : message,
          );
        } else if (checkInState is EarlyCheckoutRequestFailure) {
          _showMessage(context, _failureMessage(checkInState.failure));
        }
      },
      builder: (BuildContext context, CheckInState checkInState) {
        return BlocBuilder<HomeCubit, HomeState>(
          buildWhen: (HomeState previous, HomeState current) =>
              previous.hasAttendance != current.hasAttendance ||
              previous.isCheckedIn != current.isCheckedIn ||
              previous.checkInTime != current.checkInTime ||
              previous.checkOutTime != current.checkOutTime ||
              previous.attendanceRecord != current.attendanceRecord ||
              previous.userName != current.userName ||
              previous.userRole != current.userRole ||
              previous.greetingPeriod != current.greetingPeriod ||
              previous.effectiveCanCheckOut != current.effectiveCanCheckOut,
          builder: (BuildContext context, HomeState state) {
            final attendance = state.attendanceRecord;
            final String languageCode = context.locale.languageCode;
            final String? formattedDate = attendance?.localizedFormattedDate(
              languageCode,
            );
            final bool isLoading =
                checkInState is AttendanceLoading ||
                checkInState is CheckInSubmitting ||
                checkInState is EarlyCheckoutRequestSubmitting ||
                checkInState is CheckInInitial;
            final bool isReady =
                checkInState is AttendanceLoaded ||
                checkInState is CheckInSuccess ||
                checkInState is CheckInFailure ||
                checkInState is EarlyCheckoutRequestSuccess ||
                checkInState is EarlyCheckoutRequestFailure;
            final String loadingLabelKey = checkInState is CheckInSubmitting
                ? checkInState.action == AttendanceAction.checkIn
                      ? 'home.checkingIn'
                      : 'home.checkingOut'
                : checkInState is EarlyCheckoutRequestSubmitting
                ? 'attendance.earlyCheckout.submitting'
                : 'home.loadingAttendance';

            return Scaffold(
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              body: SafeArea(
                bottom: false,
                child: RefreshIndicator(
                  onRefresh: context.read<CheckInCubit>().loadTodayAttendance,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: EdgeInsets.fromLTRB(20.w, 24.h, 20.w, 20.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        HomeHeader(
                          userName: state.userName,
                          greetingPeriod: state.greetingPeriod,
                          formattedDate: formattedDate,
                        ),
                        SizedBox(height: 12.h),
                        BlocSelector<HomeCubit, HomeState, Duration>(
                          selector: (HomeState homeState) =>
                              homeState.workingDuration,
                          builder:
                              (BuildContext context, Duration workingDuration) {
                                return AttendanceCard(
                                  isCheckedIn: state.isCheckedIn,
                                  isCheckedOut: state.isCheckedOut,
                                  isLoading: isLoading,
                                  loadingLabelKey: loadingLabelKey,
                                  canTakeAction: isReady,
                                  workingDuration: workingDuration,
                                  onAttendancePressed: () {
                                    final HomeState latestHomeState = context
                                        .read<HomeCubit>()
                                        .state;
                                    final AttendanceEntity? latestAttendance =
                                        latestHomeState.attendanceRecord;
                                    _handleAttendancePressed(
                                      context,
                                      isCheckedIn: latestHomeState.isCheckedIn,
                                      canCheckOut:
                                          latestHomeState.effectiveCanCheckOut,
                                      checkoutReason:
                                          latestAttendance?.checkoutReason,
                                      earlyCheckoutStatus:
                                          latestAttendance?.earlyCheckoutStatus,
                                      checkoutMessage:
                                          latestHomeState.isCheckedIn
                                          ? _checkoutMessage(
                                              latestAttendance,
                                              liveRemainingSeconds:
                                                  latestHomeState
                                                      .liveRemainingSeconds,
                                            )
                                          : null,
                                    );
                                  },
                                  checkInTime: state.checkInTime,
                                  checkOutTime: state.checkOutTime,
                                  branchName: attendance?.branch?.name,
                                  isEarlyCheckoutApproved:
                                      attendance?.isEarlyCheckoutApproved ??
                                      false,
                                  earlyCheckoutStatus:
                                      attendance?.earlyCheckoutStatus,
                                );
                              },
                        ),
                        SizedBox(height: 12.h),
                        AppButton(
                          borderRadius: BorderRadius.circular(14.r),
                          key: const ValueKey<String>('website-checkin-action'),
                          label: 'home.websiteCheckIn'.tr(),
                          leadingIcon: Icon(
                            Icons.language_rounded,
                            size: 20.r,
                            color: context.colors.gold,
                          ),
                          variant: AppButtonVariant.outlined,
                          height: 48.h,
                          textStyle: FontStyles.buttonText(
                            context,
                            color: context.colors.gold,
                          ),
                          onPressed: () => context.pushNamed(
                            AppRoutes.legacyWebsiteCheckInName,
                          ),
                        ),
                        if (checkInState is AttendanceLoadFailure)
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: TextButton.icon(
                              onPressed: context
                                  .read<CheckInCubit>()
                                  .loadTodayAttendance,
                              icon: const Icon(Icons.refresh_rounded),
                              label: Text('home.retryAttendance'.tr()),
                            ),
                          ),
                        if (AdminAttendanceSection.isVisibleForRole(
                          state.userRole,
                        )) ...<Widget>[
                          SizedBox(height: 16.h),
                          AdminAttendanceSection(
                            role: state.userRole,
                            onOpenOverview: () => context.pushNamed(
                              AppRoutes.attendanceOverviewName,
                            ),
                            onOpenAbsences: () =>
                                context.pushNamed(AppRoutes.absencesName),
                            onOpenEarlyCheckoutRequests: () => context
                                .pushNamed(AppRoutes.earlyCheckoutRequestsName),
                          ),
                        ],
                        SizedBox(height: 16.h),
                        AttendanceDetailsSection(
                          hasAttendance: state.hasAttendance,
                          isCheckedIn: state.isCheckedIn,
                          checkInTime: state.checkInTime,
                          checkOutTime: state.checkOutTime,
                          attendanceStatusLabel: attendance?.statusLabel,
                          delayMinutes: attendance?.delayMinutes,
                          delayFormatted: attendance?.delayFormatted,
                          delayDetails: attendance?.delayDetails,
                          checkInDistanceMeters:
                              attendance?.checkInDistanceMeters,
                          checkOutDistanceMeters:
                              attendance?.checkOutDistanceMeters,
                          branchName: attendance?.branch?.name,
                          branchCode: attendance?.branch?.code,
                          branchLatitude: attendance?.branch?.latitude,
                          branchLongitude: attendance?.branch?.longitude,
                          branchRadiusMeters: attendance?.branch?.radiusMeters,
                          onTap: () {
                            final Duration currentDuration = context
                                .read<HomeCubit>()
                                .state
                                .workingDuration;
                            context.pushNamed(
                              AppRoutes.attendanceDetailsName,
                              queryParameters: <String, dynamic>{
                                'checkedIn': state.isCheckedIn.toString(),
                                if (state.checkInTime != null)
                                  'checkIn': state
                                      .checkInTime!
                                      .millisecondsSinceEpoch
                                      .toString(),
                                if (state.checkOutTime != null)
                                  'checkOut': state
                                      .checkOutTime!
                                      .millisecondsSinceEpoch
                                      .toString(),
                                'duration': currentDuration.inSeconds
                                    .toString(),
                                'formattedDate': ?formattedDate,
                                if (attendance?.statusLabel != null &&
                                    attendance!.statusLabel!.trim().isNotEmpty)
                                  'statusLabel': attendance.statusLabel!.trim(),
                                if (attendance?.delayMinutes != null)
                                  'delayMinutes': attendance!.delayMinutes!
                                      .toString(),
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  static String? _checkoutMessage(
    AttendanceEntity? attendance, {
    int? liveRemainingSeconds,
  }) {
    return switch (attendance?.checkoutReason) {
      'not_checked_in' => 'home.checkoutReasons.notCheckedIn'.tr(),
      'already_checked_out' => 'home.checkoutReasons.alreadyCheckedOut'.tr(),
      'super_admin_approved_early_checkout' =>
        'home.checkoutReasons.earlyCheckoutApproved'.tr(),
      'minimum_work_duration_not_completed' => _minimumDurationMessage(
        remainingSeconds: liveRemainingSeconds ?? attendance?.remainingSeconds,
        eligibleAt: attendance?.checkoutEligibleAt,
      ),
      _ => null,
    };
  }

  static String _minimumDurationMessage({
    int? remainingSeconds,
    DateTime? eligibleAt,
  }) {
    final Duration? remaining = remainingSeconds == null
        ? eligibleAt?.difference(DateTime.now())
        : Duration(seconds: remainingSeconds);
    if (remaining == null || remaining.inSeconds <= 0) {
      return 'home.checkoutReasons.minimumDuration'.tr();
    }
    final int remainingMinutes = (remaining.inSeconds + 59) ~/ 60;
    return 'home.checkoutReasons.minimumDurationRemaining'.tr(
      namedArgs: <String, String>{
        'duration': formatAttendanceDuration(
          Duration(minutes: remainingMinutes),
        ),
      },
    );
  }

  static String _failureMessage(Failure failure) {
    if (failure is AttendanceDeviceFailure) {
      return failure.errorMessage.tr();
    }
    if (failure.errorCode == 'MINIMUM_WORK_DURATION_NOT_COMPLETED') {
      final String? eligibleAtValue = failure.checkoutEligibleAt;
      final int? remainingSeconds = failure.remainingSeconds;
      if (remainingSeconds != null || eligibleAtValue != null) {
        return _minimumDurationMessage(
          remainingSeconds: remainingSeconds,
          eligibleAt: eligibleAtValue == null
              ? null
              : DateTime.tryParse(eligibleAtValue)?.toLocal(),
        );
      }
    }
    return failure.errorMessage;
  }

  static Future<void> _handleAttendancePressed(
    BuildContext context, {
    required bool isCheckedIn,
    required bool canCheckOut,
    required String? checkoutReason,
    required String? earlyCheckoutStatus,
    required String? checkoutMessage,
  }) async {
    final CheckInCubit cubit = context.read<CheckInCubit>();
    if (!isCheckedIn) {
      cubit.checkIn();
      return;
    }

    if (!canCheckOut) {
      final String? normalizedEarlyStatus = earlyCheckoutStatus
          ?.trim()
          .toLowerCase();
      final bool hasPendingEarlyRequest =
          normalizedEarlyStatus == 'pending' ||
          normalizedEarlyStatus == 'requested' ||
          normalizedEarlyStatus == 'waiting';
      final bool allowEarlyRequest =
          checkoutReason == 'minimum_work_duration_not_completed' &&
          !hasPendingEarlyRequest;
      final bool? requestEarly = await showDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) => AlertDialog(
          title: Text('home.checkoutStatus'.tr()),
          content: Text(
            checkoutMessage ?? 'home.checkoutReasons.minimumDuration'.tr(),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text('close'.tr()),
            ),
            if (allowEarlyRequest)
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text('attendance.earlyCheckout.requestAction'.tr()),
              ),
          ],
        ),
      );
      if (requestEarly == true && context.mounted) {
        await _showEarlyCheckoutRequestDialog(context);
      }
      return;
    }

    final String confirmationMessage =
        checkoutReason == 'super_admin_approved_early_checkout'
        ? 'home.checkoutReasons.earlyCheckoutApproved'.tr()
        : 'home.checkoutReasons.availableNow'.tr();

    final bool? shouldCheckOut = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text('home.checkoutStatus'.tr()),
        content: Text(confirmationMessage),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('cancel'.tr()),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text('home.checkOut'.tr()),
          ),
        ],
      ),
    );
    if (shouldCheckOut == true && context.mounted) cubit.checkOut();
  }

  static Future<void> _showEarlyCheckoutRequestDialog(
    BuildContext context,
  ) async {
    final String? reason = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) =>
          const _EarlyCheckoutRequestDialog(),
    );
    if (reason != null && reason.isNotEmpty && context.mounted) {
      await context.read<CheckInCubit>().requestEarlyCheckout(reason: reason);
    }
  }

  static void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _EarlyCheckoutRequestDialog extends StatefulWidget {
  const _EarlyCheckoutRequestDialog();

  @override
  State<_EarlyCheckoutRequestDialog> createState() =>
      _EarlyCheckoutRequestDialogState();
}

class _EarlyCheckoutRequestDialogState
    extends State<_EarlyCheckoutRequestDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() != true) return;
    Navigator.of(context).pop(_reasonController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('attendance.earlyCheckout.requestTitle'.tr()),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('attendance.earlyCheckout.requestDescription'.tr()),
            SizedBox(height: 12.h),
            TextFormField(
              controller: _reasonController,
              maxLines: 3,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: (String? value) {
                if (value == null || value.trim().isEmpty) {
                  return 'attendance.earlyCheckout.reasonRequired'.tr();
                }
                return null;
              },
              decoration: InputDecoration(
                hintText: 'attendance.earlyCheckout.reasonHint'.tr(),
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('cancel'.tr()),
        ),
        TextButton(
          onPressed: _submit,
          child: Text('attendance.earlyCheckout.submit'.tr()),
        ),
      ],
    );
  }
}
