import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import '../../theming/app_colors_extension.dart';
import '../../theming/font_styles.dart';

/// Formats numeric input as `dd/MM/yyyy` by inserting `/` automatically.
///
/// Accepts ASCII, Arabic-Indic (`٠-٩`), and Persian (`۰-۹`) digits and
/// normalizes them to ASCII digits so validation and parsing behave the same
/// across keyboards.
class SlashDateTextInputFormatter extends TextInputFormatter {
  const SlashDateTextInputFormatter();

  static const int _maxDigits = 8;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final bool isDeleting = newValue.text.length < oldValue.text.length;
    final String normalizedNew = _normalizeDigits(newValue.text);
    final int selectionEnd = newValue.selection.end.clamp(
      0,
      normalizedNew.length,
    );

    final int digitsBeforeCursor = _extractDigits(
      normalizedNew.substring(0, selectionEnd),
    ).length.clamp(0, _maxDigits);

    String digits = _extractDigits(normalizedNew);
    if (digits.length > _maxDigits) {
      digits = digits.substring(0, _maxDigits);
    }

    final String formatted = _formatDigits(
      digits,
      appendTrailingSlash: !isDeleting,
    );

    final int cursorOffset = _cursorOffsetForDigits(
      formatted,
      digitsBeforeCursor,
      appendTrailingSlash: !isDeleting,
    );

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: cursorOffset),
    );
  }

  static String _formatDigits(
    String digits, {
    required bool appendTrailingSlash,
  }) {
    if (digits.isEmpty) return '';
    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      buffer.write(digits[i]);
      if (i == 1 && (digits.length > 2 || appendTrailingSlash)) {
        buffer.write('/');
      } else if (i == 3 && (digits.length > 4 || appendTrailingSlash)) {
        buffer.write('/');
      }
    }
    return buffer.toString();
  }

  static int _cursorOffsetForDigits(
    String formatted,
    int digitCount, {
    required bool appendTrailingSlash,
  }) {
    if (digitCount == 0) return 0;
    int seen = 0;
    for (int i = 0; i < formatted.length; i++) {
      if (formatted[i] != '/') {
        seen++;
        if (seen == digitCount) {
          int next = i + 1;
          if (appendTrailingSlash &&
              next < formatted.length &&
              formatted[next] == '/') {
            next++;
          }
          return next;
        }
      }
    }
    return formatted.length;
  }

  static String _normalizeDigits(String input) {
    final StringBuffer buffer = StringBuffer();
    for (final int unit in input.codeUnits) {
      if (unit >= 0x0660 && unit <= 0x0669) {
        buffer.writeCharCode(0x30 + (unit - 0x0660));
      } else if (unit >= 0x06F0 && unit <= 0x06F9) {
        buffer.writeCharCode(0x30 + (unit - 0x06F0));
      } else {
        buffer.writeCharCode(unit);
      }
    }
    return buffer.toString();
  }

  static String _extractDigits(String input) =>
      input.replaceAll(RegExp(r'[^0-9]'), '');
}

/// Formats [date] as `dd/MM/yyyy` for manual date inputs.
String formatSlashDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/'
    '${date.year.toString().padLeft(4, '0')}';

/// Parses a strict `dd/MM/yyyy` string into a local date-only [DateTime].
///
/// Returns `null` if the format is incomplete or the calendar date does not
/// exist (e.g. `31/02/2026`).
DateTime? parseSlashDate(String raw) {
  final String trimmed = SlashDateTextInputFormatter._normalizeDigits(
    raw.trim(),
  );
  final RegExpMatch? match = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$')
      .firstMatch(trimmed);
  if (match == null) return null;

  final int day = int.parse(match.group(1)!);
  final int month = int.parse(match.group(2)!);
  final int year = int.parse(match.group(3)!);
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;

  final DateTime candidate = DateTime(year, month, day);
  if (candidate.year != year ||
      candidate.month != month ||
      candidate.day != day) {
    return null;
  }
  return candidate;
}

/// Result returned by [DateRangeInputDialog].
class DateRangeInputResult {
  const DateRangeInputResult.selected(this.range) : switchToCalendar = false;
  const DateRangeInputResult.switchToCalendar()
    : range = null,
      switchToCalendar = true;

  final DateTimeRange? range;
  final bool switchToCalendar;
}

/// Manual date-range input dialog with auto-slash `dd/MM/yyyy` fields.
class DateRangeInputDialog extends StatefulWidget {
  const DateRangeInputDialog({
    super.key,
    required this.firstDate,
    required this.lastDate,
    this.initialDateRange,
  });

  final DateTime firstDate;
  final DateTime lastDate;
  final DateTimeRange? initialDateRange;

  @override
  State<DateRangeInputDialog> createState() => _DateRangeInputDialogState();
}

class _DateRangeInputDialogState extends State<DateRangeInputDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _fromController;
  late final TextEditingController _toController;

  late final DateTime _firstDate = DateUtils.dateOnly(widget.firstDate);
  late final DateTime _lastDate = DateUtils.dateOnly(widget.lastDate);

  @override
  void initState() {
    super.initState();
    _fromController = TextEditingController(
      text: widget.initialDateRange == null
          ? ''
          : formatSlashDate(widget.initialDateRange!.start),
    );
    _toController = TextEditingController(
      text: widget.initialDateRange == null
          ? ''
          : formatSlashDate(widget.initialDateRange!.end),
    );
  }

  @override
  void dispose() {
    _fromController.dispose();
    _toController.dispose();
    super.dispose();
  }

  String? _validateDateField(String? value, {required bool isEndField}) {
    final String text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'attendance.overview.dateRequired'.tr();
    }
    final DateTime? parsed = parseSlashDate(text);
    if (parsed == null) {
      return 'attendance.overview.invalidDateFormat'.tr();
    }
    if (parsed.isBefore(_firstDate) || parsed.isAfter(_lastDate)) {
      return 'attendance.overview.dateOutOfRange'.tr();
    }
    if (isEndField) {
      final DateTime? start = parseSlashDate(_fromController.text);
      if (start != null && parsed.isBefore(start)) {
        return 'attendance.overview.invalidDateRange'.tr();
      }
    }
    return null;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final DateTime start = parseSlashDate(_fromController.text)!;
    final DateTime end = parseSlashDate(_toController.text)!;
    Navigator.of(
      context,
    ).pop(DateRangeInputResult.selected(DateTimeRange(start: start, end: end)));
  }

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;
    final MaterialLocalizations materialLocalizations =
        MaterialLocalizations.of(context);

    return AlertDialog(
      backgroundColor: colors.parchmentLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22.r)),
      titlePadding: EdgeInsets.fromLTRB(20.w, 18.h, 12.w, 8.h),
      contentPadding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 8.h),
      actionsPadding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 14.h),
      title: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              'attendance.overview.dateRange'.tr(),
              style: FontStyles.sectionTitle(context, fontSize: 16.sp),
            ),
          ),
          IconButton(
            key: const ValueKey<String>('date-range-switch-to-calendar'),
            tooltip: 'attendance.overview.switchToCalendar'.tr(),
            onPressed: () =>
                Navigator.of(context)
                    .pop(const DateRangeInputResult.switchToCalendar()),
            icon: Icon(
              Icons.calendar_today_outlined,
              size: 20.r,
              color: colors.lapis,
            ),
          ),
        ],
      ),
      content: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _buildDateField(
              key: const ValueKey<String>('date-range-from-input'),
              controller: _fromController,
              label: 'attendance.overview.fromDate'.tr(),
              validator: (String? value) =>
                  _validateDateField(value, isEndField: false),
              textInputAction: TextInputAction.next,
            ),
            SizedBox(height: 12.h),
            _buildDateField(
              key: const ValueKey<String>('date-range-to-input'),
              controller: _toController,
              label: 'attendance.overview.toDate'.tr(),
              validator: (String? value) =>
                  _validateDateField(value, isEndField: true),
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(materialLocalizations.cancelButtonLabel),
        ),
        FilledButton(
          key: const ValueKey<String>('date-range-manual-confirm'),
          onPressed: _submit,
          style: FilledButton.styleFrom(
            backgroundColor: colors.lapis,
            foregroundColor: colors.onPrimary,
          ),
          child: Text(materialLocalizations.okButtonLabel),
        ),
      ],
    );
  }

  Widget _buildDateField({
    required Key key,
    required TextEditingController controller,
    required String label,
    required FormFieldValidator<String> validator,
    required TextInputAction textInputAction,
    ValueChanged<String>? onFieldSubmitted,
  }) {
    return TextFormField(
      key: key,
      controller: controller,
      keyboardType: TextInputType.number,
      textDirection: TextDirection.ltr,
      textInputAction: textInputAction,
      onFieldSubmitted: onFieldSubmitted,
      inputFormatters: const <TextInputFormatter>[
        SlashDateTextInputFormatter(),
      ],
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: 'dd/MM/yyyy',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r)),
      ),
    );
  }
}
