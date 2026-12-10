import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import 'package:serv5_hub/core/theming/app_colors_extension.dart';
import 'package:serv5_hub/core/theming/font_styles.dart';
import 'package:serv5_hub/features/requests/domain/entities/requests_entity.dart';
import 'package:serv5_hub/features/requests/presentation/manager/requests_cubit.dart';
import 'package:serv5_hub/features/requests/presentation/manager/requests_state.dart';

class PermissionRequestScreen extends StatefulWidget {
  const PermissionRequestScreen({super.key});

  @override
  State<PermissionRequestScreen> createState() =>
      _PermissionRequestScreenState();
}

class _PermissionRequestScreenState extends State<PermissionRequestScreen> {
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _durationController = TextEditingController();
  final TextEditingController _reasonController = TextEditingController();

  @override
  void dispose() {
    _durationController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(
    BuildContext context,
    AppColorsExtension colors,
    ValueChanged<DateTime> onSelected,
  ) async {
    final DateTime today = DateUtils.dateOnly(DateTime.now());
    final DateTime lastDate = today.add(const Duration(days: 365));
    final DateTime candidateInitial = DateUtils.dateOnly(
      _selectedDate ?? today,
    );
    final DateTime initialDate = candidateInitial.isBefore(today)
        ? today
        : candidateInitial.isAfter(lastDate)
        ? lastDate
        : candidateInitial;

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: today,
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
    final DateTime normalizedPicked = DateUtils.dateOnly(picked);
    setState(() {
      _selectedDate = normalizedPicked;
    });
    onSelected(normalizedPicked);
    if (!context.mounted) return;
    context.read<RequestsCubit>().clearSubmissionError();
  }

  Future<void> _pickTime(
    BuildContext context,
    AppColorsExtension colors,
    ValueChanged<TimeOfDay> onSelected,
  ) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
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
    setState(() {
      _selectedTime = picked;
    });
    onSelected(picked);
    if (!context.mounted) return;
    context.read<RequestsCubit>().clearSubmissionError();
  }

  void _submit(BuildContext context) {
    final bool isFormValid = _formKey.currentState!.validate();
    final num? duration = num.tryParse(_durationController.text.trim());
    if (!isFormValid ||
        _selectedDate == null ||
        _selectedTime == null ||
        duration == null) {
      return;
    }

    context.read<RequestsCubit>().createPermissionRequest(
      CreatePermissionRequestEntity(
        date: _dateString(_selectedDate!),
        requestedTime:
            '${_selectedTime!.hour.toString().padLeft(2, '0')}:'
            '${_selectedTime!.minute.toString().padLeft(2, '0')}',
        duration: duration,
        reason: _reasonController.text,
      ),
      languageCode: context.locale.languageCode,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;
    final RequestsState state = context.watch<RequestsCubit>().state;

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
                  _buildHeader(context, colors),
                  SizedBox(height: 28.h),
                  _buildFieldLabel(context, colors, 'requests.date'),
                  SizedBox(height: 8.h),
                  FormField<DateTime>(
                    initialValue: _selectedDate,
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
                              _pickDate(context, colors, field.didChange),
                          icon: Icons.calendar_today_rounded,
                        ),
                        if (field.errorText != null)
                          Padding(
                            padding: EdgeInsets.only(top: 5.h),
                            child: Text(
                              field.errorText!,
                              style: FontStyles.sansRegular(
                                context,
                                fontSize: 12.sp,
                                color: colors.error,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  _buildServerFieldError(
                    context,
                    state.fieldErrors,
                    const <String>['date'],
                  ),
                  SizedBox(height: 20.h),
                  _buildFieldLabel(context, colors, 'requests.requestedTime'),
                  SizedBox(height: 8.h),
                  FormField<TimeOfDay>(
                    initialValue: _selectedTime,
                    validator: (TimeOfDay? value) => value == null
                        ? 'requests.requestedTimeRequired'.tr()
                        : null,
                    builder: (FormFieldState<TimeOfDay> field) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        _buildClickableField(
                          context: context,
                          colors: colors,
                          hintText: 'requests.selectTime'.tr(),
                          value: field.value?.format(context),
                          onTap: () =>
                              _pickTime(context, colors, field.didChange),
                          icon: Icons.access_time_rounded,
                        ),
                        if (field.errorText != null)
                          Padding(
                            padding: EdgeInsets.only(top: 5.h),
                            child: Text(
                              field.errorText!,
                              style: FontStyles.sansRegular(
                                context,
                                fontSize: 12.sp,
                                color: colors.error,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  _buildServerFieldError(
                    context,
                    state.fieldErrors,
                    const <String>['requested_time', 'requestedTime'],
                  ),
                  SizedBox(height: 20.h),
                  _buildFieldLabel(context, colors, 'requests.duration'),
                  SizedBox(height: 8.h),
                  _buildTextField(
                    context,
                    colors,
                    controller: _durationController,
                    hint: 'requests.enterDuration'.tr(),
                    keyboardType: TextInputType.number,
                    validator: _validateDuration,
                    onChanged: () =>
                        context.read<RequestsCubit>().clearSubmissionError(),
                  ),
                  _buildServerFieldError(
                    context,
                    state.fieldErrors,
                    const <String>['duration'],
                  ),
                  SizedBox(height: 20.h),
                  _buildFieldLabel(context, colors, 'requests.reasonOptional'),
                  SizedBox(height: 8.h),
                  _buildTextField(
                    context,
                    colors,
                    controller: _reasonController,
                    hint: 'requests.addReason'.tr(),
                    maxLines: 4,
                    validator: _validateOptionalReason,
                    onChanged: () =>
                        context.read<RequestsCubit>().clearSubmissionError(),
                  ),
                  _buildServerFieldError(
                    context,
                    state.fieldErrors,
                    const <String>['reason'],
                  ),
                  SizedBox(height: 24.h),
                  _buildInfoBanner(context, colors),
                  SizedBox(height: 16.h),
                  if (state.submissionError != null)
                    _buildErrorMessage(context, state.submissionError!, colors),
                  _buildSubmitButton(
                    context,
                    colors,
                    state,
                    () => _submit(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String? _validateDuration(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'requests.durationRequired'.tr();
    }

    final num? duration = num.tryParse(value.trim());
    if (duration == null || !duration.isFinite || duration <= 0) {
      return 'requests.invalidDuration'.tr();
    }
    return null;
  }

  String? _validateOptionalReason(String? value) {
    if (value == null || value.isEmpty || value.trim().isNotEmpty) return null;
    return 'requests.invalidReason'.tr();
  }

  Widget _buildHeader(BuildContext context, AppColorsExtension colors) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        InkWell(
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
                'requests.permission'.tr(),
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

  Widget _buildInfoBanner(BuildContext context, AppColorsExtension colors) {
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
              'requests.permissionInfo'.tr(),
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14.r),
      child: Container(
        height: 54.h,
        padding: EdgeInsets.symmetric(horizontal: 16.w),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: colors.border, width: 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(
              value ?? hintText,
              style: FontStyles.sansRegular(
                context,
                fontSize: 15.sp,
                color: value != null
                    ? colors.textPrimary
                    : colors.textSecondary,
              ),
            ),
            Icon(icon, color: colors.textSecondary, size: 20.sp),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(
    BuildContext context,
    AppColorsExtension colors, {
    required TextEditingController controller,
    required String hint,
    required VoidCallback onChanged,
    String? Function(String?)? validator,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: colors.border, width: 1),
      ),
      child: TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: keyboardType,
        maxLines: maxLines,
        onChanged: (_) => onChanged(),
        style: FontStyles.sansRegular(
          context,
          fontSize: 15.sp,
          color: colors.textPrimary,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: FontStyles.sansRegular(
            context,
            fontSize: 15.sp,
            color: colors.textSecondary,
          ),
          contentPadding: EdgeInsets.symmetric(
            horizontal: 16.w,
            vertical: 16.h,
          ),
          border: InputBorder.none,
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
}

String _dateString(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
