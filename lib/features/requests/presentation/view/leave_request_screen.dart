import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import 'package:serv5_hub/core/theming/app_colors_extension.dart';
import 'package:serv5_hub/core/theming/font_styles.dart';
import 'package:serv5_hub/features/requests/domain/entities/requests_entity.dart';
import 'package:serv5_hub/features/requests/presentation/manager/requests_cubit.dart';
import 'package:serv5_hub/features/requests/presentation/manager/requests_state.dart';

class LeaveRequestScreen extends StatefulWidget {
  const LeaveRequestScreen({super.key});

  @override
  State<LeaveRequestScreen> createState() => _LeaveRequestScreenState();
}

class _LeaveRequestScreenState extends State<LeaveRequestScreen> {
  int? _selectedLeaveTypeId;
  DateTime? _startDate;
  DateTime? _endDate;
  String? _validationError;

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final GlobalKey<FormFieldState<DateTime>> _endDateFieldKey =
      GlobalKey<FormFieldState<DateTime>>();
  final TextEditingController _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(
    BuildContext context,
    AppColorsExtension colors,
    bool isStartDate,
    ValueChanged<DateTime> onSelected,
  ) async {
    final DateTime today = DateUtils.dateOnly(DateTime.now());
    final DateTime firstDate = DateUtils.dateOnly(
      isStartDate ? today : (_startDate ?? today),
    );
    final DateTime lastDate = today.add(const Duration(days: 365));
    final DateTime candidateInitialDate = DateUtils.dateOnly(
      (isStartDate ? _startDate : _endDate) ?? firstDate,
    );
    // Fix: A selected date can fall outside the picker bounds after the other date changes.
    final DateTime initialDate = candidateInitialDate.isBefore(firstDate)
        ? firstDate
        : candidateInitialDate.isAfter(lastDate)
        ? lastDate
        : candidateInitialDate;

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      builder: (context, child) {
        final ThemeData baseTheme = Theme.of(context);
        return Theme(
          data: baseTheme.copyWith(
            colorScheme: baseTheme.colorScheme.copyWith(
              primary: colors.isDark ? colors.primary : colors.brandNavy,
              onPrimary: colors.isDark ? colors.onPrimary : colors.onBrand,
              surface: colors.surface,
              onSurface: colors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;
    final bool clearEndDate =
        isStartDate && _endDate != null && _endDate!.isBefore(picked);
    setState(() {
      if (isStartDate) {
        _startDate = picked;
        if (clearEndDate) _endDate = null;
      } else {
        _endDate = picked;
      }
      _validationError = null;
    });
    onSelected(picked);
    if (clearEndDate) _endDateFieldKey.currentState?.didChange(null);
    if (!context.mounted) return;
    context.read<RequestsCubit>().clearSubmissionError();
  }

  void _submit(
    BuildContext context,
    List<LeaveTypeEntity> leaveTypes,
    RequestsState state,
  ) {
    final bool isFormValid = _formKey.currentState!.validate();
    final int? leaveTypeId =
        _selectedLeaveTypeId ??
        (leaveTypes.isEmpty ? null : leaveTypes.first.id);
    if (leaveTypeId == null ||
        _startDate == null ||
        _endDate == null ||
        !isFormValid) {
      setState(
        () => _validationError = leaveTypeId == null
            ? 'requests.requiredFields'.tr()
            : null,
      );
      return;
    }
    if (_endDate!.isBefore(_startDate!)) {
      setState(() => _validationError = 'requests.invalidDateRange'.tr());
      return;
    }
    setState(() => _validationError = null);
    context.read<RequestsCubit>().createLeaveRequest(
      CreateLeaveRequestEntity(
        leaveTypeId: leaveTypeId,
        startDate: _dateString(_startDate!),
        endDate: _dateString(_endDate!),
        reason: _reasonController.text,
      ),
      languageCode: context.locale.languageCode,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;
    final RequestsState state = context.watch<RequestsCubit>().state;
    final bool isArabic = context.locale.languageCode == 'ar';
    final List<LeaveTypeEntity> leaveTypes =
        state.page?.filterOptions.leaveTypes
            .where((LeaveTypeEntity type) => !_isPermissionType(type))
            .toList(growable: false) ??
        const <LeaveTypeEntity>[];
    final LeaveTypeEntity? selectedType =
        _findLeaveType(leaveTypes, _selectedLeaveTypeId) ??
        (leaveTypes.isEmpty ? null : leaveTypes.first);
    final LeaveBalanceEntity? selectedBalance = selectedType == null
        ? null
        : _balanceFor(
            state.page?.balances ?? const <LeaveBalanceEntity>[],
            selectedType.id,
          );
    final String? bannerMessage = isArabic
        ? _localized(
            selectedType?.bannerMessageAr ?? selectedBalance?.bannerMessageAr,
            selectedType?.bannerMessageEn ?? selectedBalance?.bannerMessageEn,
            null,
          )
        : _localized(
            selectedType?.bannerMessageEn ?? selectedBalance?.bannerMessageEn,
            selectedType?.bannerMessageAr ?? selectedBalance?.bannerMessageAr,
            null,
          );

    return BlocListener<RequestsCubit, RequestsState>(
      listenWhen: (RequestsState previous, RequestsState current) =>
          !previous.lastSubmissionSucceeded && current.lastSubmissionSucceeded,
      listener: (BuildContext context, RequestsState state) =>
          Navigator.of(context).pop(true),
      child: Scaffold(
        backgroundColor: colors.surface,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsetsDirectional.symmetric(
              horizontal: 20.w,
              vertical: 16.h,
            ),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _buildHeader(context, colors, selectedType, isArabic),
                  SizedBox(height: 20.h),
                  if (bannerMessage != null)
                    _buildInfoBanner(context, colors, bannerMessage),
                  if (bannerMessage != null) SizedBox(height: 20.h),
                  _buildFieldLabel(context, colors, 'requests.leaveType'),
                  SizedBox(height: 8.h),
                  _buildLeaveTypeDropdown(
                    context,
                    colors,
                    leaveTypes,
                    selectedType,
                    isArabic,
                  ),
                  _buildServerFieldError(
                    context,
                    state.fieldErrors,
                    const <String>['leave_type_id', 'leaveTypeId'],
                  ),
                  SizedBox(height: 20.h),
                  _buildFieldLabel(context, colors, 'requests.startDate'),
                  SizedBox(height: 8.h),
                  FormField<DateTime>(
                    initialValue: _startDate,
                    validator: (DateTime? value) => value == null
                        ? 'requests.requestedDateRequired'.tr()
                        : null,
                    builder: (FormFieldState<DateTime> field) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        _buildClickableField(
                          context: context,
                          colors: colors,
                          hintText: 'requests.selectDate'.tr(),
                          value: field.value == null
                              ? null
                              : _dateString(field.value!),
                          onTap: () =>
                              _pickDate(context, colors, true, field.didChange),
                          icon: Icons.calendar_today_rounded,
                        ),
                        if (field.errorText != null)
                          _buildValidationFieldError(context, field.errorText!),
                      ],
                    ),
                  ),
                  _buildServerFieldError(
                    context,
                    state.fieldErrors,
                    const <String>['start_date', 'startDate'],
                  ),
                  SizedBox(height: 20.h),
                  _buildFieldLabel(context, colors, 'requests.endDate'),
                  SizedBox(height: 8.h),
                  FormField<DateTime>(
                    key: _endDateFieldKey,
                    initialValue: _endDate,
                    validator: (DateTime? value) => value == null
                        ? 'requests.requestedDateRequired'.tr()
                        : null,
                    builder: (FormFieldState<DateTime> field) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        _buildClickableField(
                          context: context,
                          colors: colors,
                          hintText: 'requests.selectDate'.tr(),
                          value: field.value == null
                              ? null
                              : _dateString(field.value!),
                          onTap: () => _pickDate(
                            context,
                            colors,
                            false,
                            field.didChange,
                          ),
                          icon: Icons.calendar_today_rounded,
                        ),
                        if (field.errorText != null)
                          _buildValidationFieldError(context, field.errorText!),
                      ],
                    ),
                  ),
                  _buildServerFieldError(
                    context,
                    state.fieldErrors,
                    const <String>['end_date', 'endDate'],
                  ),
                  SizedBox(height: 20.h),
                  _buildFieldLabel(context, colors, 'requests.reasonOptional'),
                  SizedBox(height: 8.h),
                  _buildReasonField(context, colors),
                  if (state.fieldErrors.containsKey('reason'))
                    _buildServerFieldError(
                      context,
                      state.fieldErrors,
                      const <String>['reason'],
                    ),
                  SizedBox(height: 16.h),
                  if (leaveTypes.isEmpty)
                    _buildErrorMessage(
                      context,
                      'requests.noLeaveTypes'.tr(),
                      colors,
                    ),
                  if (_validationError != null)
                    _buildErrorMessage(context, _validationError!, colors),
                  if (state.submissionError != null)
                    _buildErrorMessage(context, state.submissionError!, colors),
                  SizedBox(height: 8.h),
                  _buildSubmitButton(
                    context,
                    colors,
                    state,
                    () => _submit(context, leaveTypes, state),
                  ),
                  SizedBox(height: 16.h),
                  Center(
                    child: Text(
                      'requests.reviewStatus'.tr(),
                      textAlign: TextAlign.center,
                      style: FontStyles.sansRegular(
                        context,
                        fontSize: 12.sp,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                  SizedBox(height: 10.h),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    AppColorsExtension colors,
    LeaveTypeEntity? selectedType,
    bool isArabic,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Semantics(
          button: true,
          label: MaterialLocalizations.of(context).backButtonTooltip,
          child: InkWell(
            onTap: () => Navigator.maybePop(context),
            borderRadius: BorderRadius.circular(14.r),
            child: Container(
              width: 44.w,
              height: 44.h,
              decoration: BoxDecoration(
                color: colors.border.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(14.r),
              ),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: colors.onBackground,
                size: 20.sp,
              ),
            ),
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'requests.newRequest'.tr(),
                style: FontStyles.sansMedium(
                  context,
                  fontSize: 13.sp,
                  color: colors.textSecondary,
                ),
              ),
              SizedBox(height: 2.h),
              Text(
                _localized(
                      isArabic ? selectedType?.nameAr : selectedType?.nameEn,
                      selectedType?.name,
                      'requests.leave'.tr(),
                    ) ??
                    'requests.leave'.tr(),
                style: FontStyles.sansBold(
                  context,
                  fontSize: 26.sp,
                  color: colors.onBackground,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoBanner(
    BuildContext context,
    AppColorsExtension colors,
    String message,
  ) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
      decoration: BoxDecoration(
        color: colors.border.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: colors.border, width: 1),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.info_outline_rounded,
            color: colors.textSecondary,
            size: 20.sp,
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              message,
              style: FontStyles.sansMedium(
                context,
                fontSize: 12.5.sp,
                color: colors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeaveTypeDropdown(
    BuildContext context,
    AppColorsExtension colors,
    List<LeaveTypeEntity> leaveTypes,
    LeaveTypeEntity? selectedType,
    bool isArabic,
  ) {
    return Container(
      height: 54.h,
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: colors.border, width: 1),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: selectedType?.id,
          hint: Text(
            'requests.selectLeaveType'.tr(),
            style: FontStyles.sansRegular(
              context,
              fontSize: 15.sp,
              color: colors.textSecondary,
            ),
          ),
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: colors.textSecondary,
            size: 22.sp,
          ),
          isExpanded: true,
          dropdownColor: colors.surface,
          borderRadius: BorderRadius.circular(14.r),
          items: leaveTypes
              .map(
                (LeaveTypeEntity type) => DropdownMenuItem<int>(
                  value: type.id,
                  child: Text(
                    _localized(
                          isArabic ? type.nameAr : type.nameEn,
                          type.name,
                          '',
                        ) ??
                        '',
                    style: FontStyles.sansRegular(
                      context,
                      fontSize: 15.sp,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              )
              .toList(),
          onChanged: (int? value) {
            setState(() {
              _selectedLeaveTypeId = value;
              _validationError = null;
            });
            context.read<RequestsCubit>().clearSubmissionError();
          },
        ),
      ),
    );
  }

  Widget _buildReasonField(BuildContext context, AppColorsExtension colors) {
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: colors.border, width: 1),
      ),
      child: TextFormField(
        controller: _reasonController,
        validator: _validateOptionalReason,
        maxLines: 4,
        onChanged: (_) => context.read<RequestsCubit>().clearSubmissionError(),
        style: FontStyles.sansRegular(
          context,
          fontSize: 15.sp,
          color: colors.textPrimary,
        ),
        decoration: InputDecoration(
          hintText: 'requests.addReason'.tr(),
          hintStyle: FontStyles.sansRegular(
            context,
            fontSize: 15.sp,
            color: colors.textSecondary,
          ),
          contentPadding: EdgeInsets.all(16.w),
          border: InputBorder.none,
        ),
      ),
    );
  }

  String? _validateOptionalReason(String? value) {
    if (value == null || value.isEmpty || value.trim().isNotEmpty) return null;
    return 'requests.invalidReason'.tr();
  }

  Widget _buildSubmitButton(
    BuildContext context,
    AppColorsExtension colors,
    RequestsState state,
    VoidCallback onSubmit,
  ) {
    return SizedBox(
      width: double.infinity,
      height: 54.h,
      child: ElevatedButton(
        onPressed: state.isSubmitting ? null : onSubmit,
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.brandNavy,
          foregroundColor: colors.onBrand,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14.r),
          ),
        ),
        child: state.isSubmitting
            ? SizedBox(
                width: 22.r,
                height: 22.r,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colors.onBrand,
                ),
              )
            : Text(
                'requests.submitRequest'.tr(),
                style: FontStyles.sansSemiBold(
                  context,
                  fontSize: 16.sp,
                  color: colors.onBrand,
                ),
              ),
      ),
    );
  }

  Widget _buildFieldLabel(
    BuildContext context,
    AppColorsExtension colors,
    String key,
  ) {
    return Text(
      key.tr(),
      style: FontStyles.sansSemiBold(
        context,
        fontSize: 14.sp,
        color: colors.textPrimary,
      ),
    );
  }

  Widget _buildClickableField({
    required BuildContext context,
    required AppColorsExtension colors,
    required String hintText,
    required String? value,
    required VoidCallback onTap,
    required IconData icon,
  }) {
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14.r),
        side: BorderSide(color: colors.border, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14.r),
        child: Container(
          height: 54.h,
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  value ?? hintText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FontStyles.sansRegular(
                    context,
                    fontSize: 15.sp,
                    color: value != null
                        ? colors.textPrimary
                        : colors.textSecondary,
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              Icon(icon, color: colors.textSecondary, size: 20.sp),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildServerFieldError(
    BuildContext context,
    Map<String, List<String>> errors,
    List<String> keys,
  ) {
    for (final String key in keys) {
      final List<String>? messages = errors[key];
      if (messages != null && messages.isNotEmpty) {
        return Padding(
          padding: EdgeInsets.only(top: 5.h),
          child: Text(
            messages.first,
            style: FontStyles.sansRegular(
              context,
              fontSize: 12.sp,
              color: context.colors.error,
            ),
          ),
        );
      }
    }
    return const SizedBox.shrink();
  }

  Widget _buildValidationFieldError(BuildContext context, String message) {
    return Padding(
      padding: EdgeInsets.only(top: 5.h),
      child: Text(
        message,
        style: FontStyles.sansRegular(
          context,
          fontSize: 12.sp,
          color: context.colors.error,
        ),
      ),
    );
  }

  Widget _buildErrorMessage(
    BuildContext context,
    String message,
    AppColorsExtension colors,
  ) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: Text(
        message,
        style: FontStyles.sansMedium(
          context,
          fontSize: 13.sp,
          color: colors.error,
        ),
      ),
    );
  }
}

LeaveBalanceEntity? _balanceFor(List<LeaveBalanceEntity> balances, int id) {
  for (final LeaveBalanceEntity balance in balances) {
    if (balance.leaveTypeId == id) return balance;
  }
  return null;
}

LeaveTypeEntity? _findLeaveType(List<LeaveTypeEntity> types, int? id) {
  if (id == null) return null;
  for (final LeaveTypeEntity type in types) {
    if (type.id == id) return type;
  }
  return null;
}

bool _isPermissionType(LeaveTypeEntity type) {
  final String identity =
      '${type.name ?? ''} ${type.nameAr ?? ''} ${type.nameEn ?? ''} '
              '${type.type ?? ''}'
          .toLowerCase();
  return type.isHourly ||
      identity.contains('permission') ||
      identity.contains('hourly') ||
      identity.contains('استئذان') ||
      identity.contains('إذن');
}

String? _localized(String? preferred, String? alternate, String? fallback) {
  for (final String? value in <String?>[preferred, alternate, fallback]) {
    if (value != null && value.trim().isNotEmpty) return value.trim();
  }
  return null;
}

String _dateString(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
