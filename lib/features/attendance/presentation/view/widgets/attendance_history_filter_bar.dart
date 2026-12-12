import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import '../../../../../core/theming/app_colors_extension.dart';
import '../../../../../core/theming/font_styles.dart';
import '../../../../../core/widgets/dropdowns/app_dropdown_menu.dart';
import '../../manager/attendance_details_state.dart';

class AttendanceHistoryFilterBar extends StatelessWidget {
  const AttendanceHistoryFilterBar({
    required this.state,
    required this.onMonthChanged,
    required this.onStatusChanged,
    required this.onRangeChanged,
    required this.onClearFilters,
    super.key,
  });

  final AttendanceDetailsState state;
  final ValueChanged<String?> onMonthChanged;
  final ValueChanged<String> onStatusChanged;
  final void Function(String? from, String? to) onRangeChanged;
  final VoidCallback onClearFilters;

  static const List<String> _statuses = <String>[
    'all',
    'present',
    'late',
    'absent',
    'permission',
    'leave',
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: SizedBox(
                height: 48.h,
                child: KeyedSubtree(
                  key: const ValueKey<String>('attendance-history-month'),
                  child: AppDropdownMenu<String>(
                    value: state.selectedHistoryMonth ?? 'all',
                    items: _monthItems(context),
                    onChanged: (String? value) =>
                        onMonthChanged(value == 'all' ? null : value),
                    hintLabel: 'attendance.all'.tr(),
                    compact: true,
                    active: state.selectedHistoryMonth != null,
                  ),
                ),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: SizedBox(
                height: 48.h,
                child: _FilterButton(
                  keyValue: 'attendance-history-range',
                  label:
                      state.historyFromDate != null &&
                          state.historyToDate != null
                      ? '${state.historyFromDate} → ${state.historyToDate}'
                      : 'attendance.dateRange'.tr(),
                  active:
                      state.historyFromDate != null ||
                      state.historyToDate != null,
                  icon: Icons.date_range_outlined,
                  onPressed: () => _pickRange(context),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 10.h),
        SizedBox(
          width: double.infinity,
          child: _FilterButton(
            keyValue: 'attendance-history-clear',
            label: 'attendance.clearFilters'.tr(),
            active: false,
            icon: Icons.filter_alt_off_outlined,
            onPressed: onClearFilters,
          ),
        ),
        SizedBox(height: 12.h),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _statuses
                .map(
                  (String status) => Padding(
                    padding: EdgeInsetsDirectional.only(end: 8.w),
                    child: _StatusChip(
                      status: status,
                      label: _statusLabel(context, status),
                      selected: state.selectedHistoryStatus == status,
                      onSelected: () => onStatusChanged(status),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }

  List<AppDropdownItem<String>> _monthItems(BuildContext context) {
    final DateTime now = DateTime.now();
    final List<DateTime> months = List<DateTime>.generate(
      12,
      (int index) => DateTime(now.year, now.month - index),
    );
    final DateTime? selected = _parseMonth(state.selectedHistoryMonth);
    if (selected != null &&
        !months.any(
          (DateTime month) =>
              month.year == selected.year && month.month == selected.month,
        )) {
      months.insert(0, selected);
    }

    return <AppDropdownItem<String>>[
      AppDropdownItem<String>(value: 'all', label: 'attendance.all'.tr()),
      ...months.map(
        (DateTime month) => AppDropdownItem<String>(
          value: _formatMonth(month),
          label: DateFormat(
            'MMMM yyyy',
            context.locale.toString(),
          ).format(month),
        ),
      ),
    ];
  }

  Future<void> _pickRange(BuildContext context) async {
    final DateTime now = DateTime.now();
    final DateTime minDate = DateTime(now.year - 1);
    final DateTime maxDate = DateTime(now.year + 1);
    final DateTime parsedFrom =
        DateTime.tryParse(state.historyFromDate ?? '') ?? now;
    final DateTime initialFrom = parsedFrom.isBefore(minDate)
        ? minDate
        : parsedFrom.isAfter(maxDate)
        ? maxDate
        : parsedFrom;
    final DateTime? from = await showDatePicker(
      context: context,
      locale: context.locale,
      initialDate: initialFrom,
      firstDate: minDate,
      lastDate: maxDate,
    );
    if (!context.mounted || from == null) return;
    final DateTime? parsedTo = DateTime.tryParse(state.historyToDate ?? '');
    final DateTime unclampedTo = (parsedTo != null && !parsedTo.isBefore(from))
        ? parsedTo
        : from;
    final DateTime initialTo = unclampedTo.isAfter(maxDate)
        ? maxDate
        : unclampedTo;
    final DateTime? to = await showDatePicker(
      context: context,
      locale: context.locale,
      initialDate: initialTo,
      firstDate: from,
      lastDate: maxDate,
    );
    if (!context.mounted || to == null) return;
    onRangeChanged(_formatDate(from), _formatDate(to));
  }

  String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  String _formatMonth(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}';
  }

  DateTime? _parseMonth(String? value) {
    if (value == null) return null;
    final List<String> parts = value.split('-');
    if (parts.length != 2) return null;
    final int? year = int.tryParse(parts[0]);
    final int? month = int.tryParse(parts[1]);
    if (year == null || month == null) return null;
    return DateTime(year, month);
  }

  String _statusLabel(BuildContext context, String status) {
    switch (status) {
      case 'all':
        return 'attendance.all'.tr();
      case 'present':
        return 'attendance.present'.tr();
      case 'late':
        return 'attendance.late'.tr();
      case 'absent':
        return 'attendance.absent'.tr();
      case 'permission':
        return 'attendance.permission'.tr();
      case 'leave':
        return 'attendance.leave'.tr();
      default:
        return status;
    }
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.keyValue,
    required this.label,
    required this.active,
    required this.icon,
    required this.onPressed,
  });

  final String keyValue;
  final String label;
  final bool active;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40.h,
      child: OutlinedButton.icon(
        key: ValueKey<String>(keyValue),
        onPressed: onPressed,
        icon: Icon(icon, size: 14.r),
        label: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: FontStyles.sansMedium(
            context,
            fontSize: 11.sp,
            color: active ? context.colors.surface : context.colors.textPrimary,
          ),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: active
              ? context.colors.surface
              : context.colors.textPrimary,
          backgroundColor: active
              ? context.colors.primary
              : context.colors.surface,
          side: BorderSide(color: context.colors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(9.r),
          ),
          padding: EdgeInsets.symmetric(horizontal: 8.w),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.status,
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String status;
  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return Material(
      key: ValueKey<String>('attendance-history-status-$status'),
      color: selected ? context.colors.primary : context.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18.r),
        side: BorderSide(color: context.colors.border),
      ),
      child: InkWell(
        onTap: onSelected,
        borderRadius: BorderRadius.circular(18.r),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 7.h),
          child: Text(
            label,
            style: FontStyles.sansMedium(
              context,
              fontSize: 11.sp,
              color: selected
                  ? context.colors.surface
                  : context.colors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
