import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import 'package:serv5_hub/core/theming/app_colors_extension.dart';
import 'package:serv5_hub/core/theming/font_styles.dart';
import 'package:serv5_hub/core/utils/time_formatters.dart';
import 'package:serv5_hub/core/widgets/pickers/app_picker_sheets.dart';
import 'package:serv5_hub/features/requests/domain/entities/requests_entity.dart';
import 'package:serv5_hub/features/requests/presentation/manager/requests_cubit.dart';
import 'package:serv5_hub/features/requests/presentation/manager/requests_state.dart';

class PermissionRequestScreen extends StatefulWidget {
  const PermissionRequestScreen({super.key, this.now = DateTime.now});

  /// Clock used to validate the selected date and time. Tests override it to
  /// get deterministic "today" and "now" values.
  final DateTime Function() now;

  @override
  State<PermissionRequestScreen> createState() =>
      _PermissionRequestScreenState();
}

class _PermissionRequestScreenState extends State<PermissionRequestScreen> {
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;

  /// Translation key explaining why the selected time was rejected or cleared.
  String? _timeNoticeKey;

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final GlobalKey<FormFieldState<DateTime>> _dateFieldKey =
      GlobalKey<FormFieldState<DateTime>>();
  final GlobalKey<FormFieldState<TimeOfDay>> _timeFieldKey =
      GlobalKey<FormFieldState<TimeOfDay>>();
  final GlobalKey<FormFieldState<String>> _durationFieldKey =
      GlobalKey<FormFieldState<String>>();
  final TextEditingController _durationController = TextEditingController();
  final TextEditingController _reasonController = TextEditingController();

  @override
  void dispose() {
    _durationController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final DateTime today = DateUtils.dateOnly(widget.now());
    final DateTime lastDate = today.add(const Duration(days: 365));
    final DateTime candidateInitial = _selectedDate ?? today;
    final DateTime initialDate = candidateInitial.isBefore(today)
        ? today
        : candidateInitial.isAfter(lastDate)
        ? lastDate
        : candidateInitial;

    final DateTime? picked = await AppPickerSheets.showDate(
      context: context,
      initialDate: initialDate,
      firstDate: today,
      lastDate: lastDate,
    );
    if (picked == null || !mounted) return;
    final DateTime date = DateUtils.dateOnly(picked);
    final TimeOfDay? time = _selectedTime;
    final bool clearsTime = time != null && _isPastTime(time, date);
    setState(() {
      _selectedDate = date;
      if (clearsTime) {
        _selectedTime = null;
        _timeNoticeKey = 'requests.timeClearedAfterDateChange';
      }
    });
    _dateFieldKey.currentState?.validate();
    if (clearsTime) _timeFieldKey.currentState?.validate();
    context.read<RequestsCubit>().clearSubmissionError();
  }

  Future<void> _pickTime() async {
    final TimeOfDay? picked = await AppPickerSheets.showTime(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.fromDateTime(widget.now()),
    );
    if (picked == null || !mounted) return;
    final DateTime? date = _selectedDate;
    final bool isPast = date != null && _isPastTime(picked, date);
    setState(() {
      _selectedTime = isPast ? null : picked;
      _timeNoticeKey = isPast ? 'requests.pastTimeNotAllowed' : null;
    });
    _timeFieldKey.currentState?.validate();
    if (_durationController.text.trim().isNotEmpty) {
      _durationFieldKey.currentState?.validate();
    }
    context.read<RequestsCubit>().clearSubmissionError();
  }

  /// Whether [time] on [date] is already in the past.
  ///
  /// Times in the current minute are still accepted.
  bool _isPastTime(TimeOfDay time, DateTime date) {
    final DateTime now = widget.now();
    final DateTime today = DateUtils.dateOnly(now);
    if (date.isBefore(today)) return true;
    if (!DateUtils.isSameDay(date, today)) return false;
    return _minutesOfDay(time) < now.hour * 60 + now.minute;
  }

  String? _validateDate(DateTime? _) {
    final DateTime? date = _selectedDate;
    if (date == null) return 'requests.requestedDateRequired'.tr();
    if (date.isBefore(DateUtils.dateOnly(widget.now()))) {
      return 'requests.pastDateNotAllowed'.tr();
    }
    return null;
  }

  String? _validateTime(TimeOfDay? _) {
    final TimeOfDay? time = _selectedTime;
    if (time == null) {
      return (_timeNoticeKey ?? 'requests.requestedTimeRequired').tr();
    }
    final DateTime? date = _selectedDate;
    if (date != null && _isPastTime(time, date)) {
      return 'requests.pastTimeNotAllowed'.tr();
    }
    return null;
  }

  void _submit(BuildContext context) {
    // Re-runs every rule (required, past date/time, midnight) against the
    // current clock, so a time that expired while the form was open is caught.
    final bool isFormValid = _formKey.currentState!.validate();
    final num? duration = _parseDuration(_durationController.text);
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
                  _buildPickerFormField<DateTime>(
                    context: context,
                    colors: colors,
                    fieldKey: _dateFieldKey,
                    validator: _validateDate,
                    hintText: 'requests.selectDate'.tr(),
                    value: _selectedDate == null
                        ? null
                        : _dateString(_selectedDate!),
                    onTap: _pickDate,
                    icon: Icons.calendar_today_rounded,
                  ),
                  _buildServerFieldError(
                    context,
                    state.fieldErrors,
                    const <String>['date'],
                  ),
                  SizedBox(height: 20.h),
                  _buildFieldLabel(context, colors, 'requests.requestedTime'),
                  SizedBox(height: 8.h),
                  _buildPickerFormField<TimeOfDay>(
                    context: context,
                    colors: colors,
                    fieldKey: _timeFieldKey,
                    validator: _validateTime,
                    hintText: 'requests.selectTime'.tr(),
                    value: _selectedTime == null
                        ? null
                        : formatTimeOfDay(_selectedTime!),
                    onTap: _pickTime,
                    icon: Icons.access_time_rounded,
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
                    fieldKey: _durationFieldKey,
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

  static num? _parseDuration(String raw) {
    final StringBuffer normalized = StringBuffer();
    for (final int rune in raw.trim().runes) {
      if (rune >= 0x0660 && rune <= 0x0669) {
        normalized.writeCharCode(0x30 + (rune - 0x0660));
      } else if (rune >= 0x06F0 && rune <= 0x06F9) {
        normalized.writeCharCode(0x30 + (rune - 0x06F0));
      } else if (rune == 0x066B || rune == 0x060C) {
        normalized.write('.');
      } else {
        normalized.writeCharCode(rune);
      }
    }
    return num.tryParse(normalized.toString());
  }

  String? _validateDuration(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'requests.durationRequired'.tr();
    }

    final num? duration = _parseDuration(value);
    if (duration == null || !duration.isFinite || duration <= 0) {
      return 'requests.invalidDuration'.tr();
    }

    final TimeOfDay? time = _selectedTime;
    if (time != null &&
        _minutesOfDay(time) + duration * 60 > Duration.minutesPerDay) {
      return 'requests.durationCrossesMidnight'.tr();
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

  Widget _buildPickerFormField<T>({
    required BuildContext context,
    required AppColorsExtension colors,
    required GlobalKey<FormFieldState<T>> fieldKey,
    required FormFieldValidator<T> validator,
    required String hintText,
    required String? value,
    required VoidCallback onTap,
    required IconData icon,
  }) {
    return FormField<T>(
      key: fieldKey,
      validator: validator,
      builder: (FormFieldState<T> field) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _buildClickableField(
            context: context,
            colors: colors,
            hintText: hintText,
            value: value,
            onTap: onTap,
            icon: icon,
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
    final BorderRadius borderRadius = BorderRadius.circular(14.r);
    // The fill lives on the Material so the InkWell ripple paints above it.
    return Material(
      color: colors.surface,
      borderRadius: borderRadius,
      child: InkWell(
        onTap: onTap,
        borderRadius: borderRadius,
        child: Container(
          height: 54.h,
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            border: Border.all(color: colors.border, width: 1),
          ),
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

  Widget _buildTextField(
    BuildContext context,
    AppColorsExtension colors, {
    required TextEditingController controller,
    required String hint,
    required VoidCallback onChanged,
    Key? fieldKey,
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
        key: fieldKey,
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

int _minutesOfDay(TimeOfDay time) => time.hour * 60 + time.minute;

String _dateString(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
