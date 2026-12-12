import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import '../../theming/app_colors_extension.dart';
import '../../theming/font_styles.dart';
import 'date_range_input_dialog.dart';

/// Shared date, time, and option pickers used by the app flows.
///
/// Feature screens provide translated labels and values while this widget owns
/// the visual style, selection state, and RTL behavior.
class AppPickerSheets {
  const AppPickerSheets._();

  static Future<DateTime?> showDate({
    required BuildContext context,
    required DateTime firstDate,
    required DateTime lastDate,
    required DateTime initialDate,
  }) {
    return showDatePicker(
      context: context,
      firstDate: firstDate,
      lastDate: lastDate,
      initialDate: initialDate,
      builder: (BuildContext pickerContext, Widget? child) {
        final ThemeData theme = Theme.of(pickerContext);
        return Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(
              primary: pickerContext.colors.lapis,
              onPrimary: pickerContext.colors.onPrimary,
              surface: pickerContext.colors.parchmentLight,
              onSurface: pickerContext.colors.ink,
            ),
            datePickerTheme: theme.datePickerTheme.copyWith(
              backgroundColor: pickerContext.colors.parchmentLight,
              headerBackgroundColor: pickerContext.colors.lapis,
              headerForegroundColor: pickerContext.colors.onPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22.r),
              ),
              todayBorder: BorderSide(color: pickerContext.colors.gold),
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }

  static Future<DateTimeRange?> showDateRange({
    required BuildContext context,
    required DateTime firstDate,
    required DateTime lastDate,
    DateTimeRange? initialDateRange,
    Locale? locale,
  }) async {
    bool useManualInput = false;
    DateTimeRange? currentRange = initialDateRange;

    while (true) {
      if (!context.mounted) return null;
      if (!useManualInput) {
        bool switchToManual = false;
        final DateTimeRange? picked = await showDateRangePicker(
          context: context,
          locale: locale,
          firstDate: firstDate,
          lastDate: lastDate,
          initialDateRange: currentRange,
          initialEntryMode: DatePickerEntryMode.calendarOnly,
          builder: (BuildContext pickerContext, Widget? child) {
            final ThemeData theme = Theme.of(pickerContext);
            final AppColorsExtension colors = pickerContext.colors;
            return Theme(
              data: theme.copyWith(
                colorScheme: theme.colorScheme.copyWith(
                  primary: colors.lapis,
                  onPrimary: colors.onPrimary,
                  surface: colors.parchmentLight,
                  onSurface: colors.ink,
                ),
                datePickerTheme: theme.datePickerTheme.copyWith(
                  backgroundColor: colors.parchmentLight,
                  headerBackgroundColor: colors.lapis,
                  headerForegroundColor: colors.onPrimary,
                  todayBorder: BorderSide(color: colors.gold),
                ),
              ),
              child: Column(
                children: <Widget>[
                  Expanded(child: child ?? const SizedBox.shrink()),
                  Material(
                    color: colors.parchmentLight,
                    elevation: 4,
                    child: SafeArea(
                      top: false,
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(
                          horizontal: 16.w,
                          vertical: 8.h,
                        ),
                        decoration: BoxDecoration(
                          border: Border(top: BorderSide(color: colors.border)),
                        ),
                        child: TextButton.icon(
                          key: const ValueKey<String>(
                            'date-range-switch-to-manual',
                          ),
                          onPressed: () {
                            switchToManual = true;
                            Navigator.of(pickerContext).pop();
                          },
                          icon: Icon(
                            Icons.edit_calendar_outlined,
                            size: 18.r,
                            color: colors.lapis,
                          ),
                          label: Text(
                            'attendance.overview.enterDatesManually'.tr(),
                            style: FontStyles.sansSemiBold(
                              pickerContext,
                              fontSize: 13.sp,
                              color: colors.lapis,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
        if (switchToManual) {
          useManualInput = true;
          continue;
        }
        return picked;
      }

      final DateRangeInputResult? manualResult =
          await showDialog<DateRangeInputResult>(
            context: context,
            builder: (_) => DateRangeInputDialog(
              firstDate: firstDate,
              lastDate: lastDate,
              initialDateRange: currentRange,
            ),
          );
      if (manualResult == null) return null;
      if (manualResult.switchToCalendar) {
        useManualInput = false;
        continue;
      }
      return manualResult.range;
    }
  }

  static Future<TimeOfDay?> showTime({
    required BuildContext context,
    required TimeOfDay initialTime,
    String? title,
  }) {
    return showTimePicker(
      context: context,
      initialTime: initialTime,
      helpText: title,
      builder: (BuildContext pickerContext, Widget? child) {
        final ThemeData theme = Theme.of(pickerContext);
        return Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(
              primary: pickerContext.colors.lapis,
              onPrimary: pickerContext.colors.onPrimary,
              surface: pickerContext.colors.parchmentLight,
              onSurface: pickerContext.colors.ink,
            ),
            timePickerTheme: theme.timePickerTheme.copyWith(
              backgroundColor: pickerContext.colors.parchmentLight,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22.r),
              ),
              dialHandColor: pickerContext.colors.lapis,
              hourMinuteColor: pickerContext.colors.parchment,
              dayPeriodColor: pickerContext.colors.parchment,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }

  static Future<T?> showOptions<T>({
    required BuildContext context,
    required String title,
    required String subtitle,
    required List<AppPickerOption<T>> options,
    T? selectedValue,
    IconData? headerIcon,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: context.colors.lapis.withValues(alpha: 0.32),
      builder: (BuildContext sheetContext) => _AppOptionsSheet<T>(
        title: title,
        subtitle: subtitle,
        options: options,
        selectedValue: selectedValue,
        headerIcon: headerIcon,
      ),
    );
  }
}

class AppPickerOption<T> {
  const AppPickerOption({
    required this.value,
    required this.label,
    this.secondaryLabel,
    this.icon,
  });

  final T value;
  final String label;
  final String? secondaryLabel;
  final IconData? icon;
}

class _AppOptionsSheet<T> extends StatelessWidget {
  const _AppOptionsSheet({
    required this.title,
    required this.subtitle,
    required this.options,
    required this.selectedValue,
    required this.headerIcon,
  });

  final String title;
  final String subtitle;
  final List<AppPickerOption<T>> options;
  final T? selectedValue;
  final IconData? headerIcon;

  @override
  Widget build(BuildContext context) {
    final bool isArabic = AppTextStyles.isArabic(context);
    final TextDirection direction = Directionality.of(context);

    return Directionality(
      textDirection: direction,
      child: SafeArea(
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.72,
          ),
          padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 12.h),
          decoration: BoxDecoration(
            color: context.colors.surfaceElevated,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
            border: Border.all(
              color: context.colors.gold.withValues(alpha: 0.3),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: context.colors.gold.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
              ),
              SizedBox(height: 12.h),
              Row(
                textDirection: direction,
                children: <Widget>[
                  if (headerIcon != null) ...<Widget>[
                    Container(
                      width: 38.r,
                      height: 38.r,
                      decoration: BoxDecoration(
                        color: context.colors.gold.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        headerIcon,
                        color: context.colors.goldDark,
                        size: 21.r,
                      ),
                    ),
                    SizedBox(width: 10.w),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          title,
                          textAlign: TextAlign.start,
                          style: isArabic
                              ? FontStyles.kufiBold(
                                  context,
                                  fontSize: 14.sp,
                                  color: context.colors.ink,
                                )
                              : FontStyles.sansBold(
                                  context,
                                  fontSize: 14.sp,
                                  color: context.colors.ink,
                                ),
                        ),
                        Text(
                          subtitle,
                          textAlign: TextAlign.start,
                          style: FontStyles.sansRegular(
                            context,
                            fontSize: 11.5.sp,
                            color: context.colors.inkSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12.h),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: options.length,
                  separatorBuilder: (_, _) => SizedBox(height: 7.h),
                  itemBuilder: (BuildContext itemContext, int index) {
                    final AppPickerOption<T> option = options[index];
                    final bool selected = option.value == selectedValue;
                    final Color foreground = selected
                        ? context.colors.parchmentLight
                        : context.colors.ink;
                    return Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () =>
                            Navigator.of(itemContext).pop(option.value),
                        borderRadius: BorderRadius.circular(11.r),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 8.h,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? context.colors.lapis
                                : context.colors.parchment,
                            borderRadius: BorderRadius.circular(11.r),
                            border: Border.all(
                              color: selected
                                  ? context.colors.lapis
                                  : context.colors.parchmentDeep,
                            ),
                          ),
                          child: Row(
                            textDirection: direction,
                            children: <Widget>[
                              if (option.icon != null) ...<Widget>[
                                Icon(
                                  option.icon,
                                  size: 21.r,
                                  color: selected
                                      ? context.colors.parchmentLight
                                      : context.colors.goldDark,
                                ),
                                SizedBox(width: 9.w),
                              ],
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      option.label,
                                      textAlign: TextAlign.start,
                                      style: isArabic
                                          ? FontStyles.kufiMedium(
                                              context,
                                              fontSize: 12.5.sp,
                                              color: foreground,
                                            )
                                          : FontStyles.sansMedium(
                                              context,
                                              fontSize: 12.5.sp,
                                              color: foreground,
                                            ),
                                    ),
                                    if (option.secondaryLabel != null)
                                      Text(
                                        option.secondaryLabel!,
                                        textAlign: TextAlign.start,
                                        style: FontStyles.sansRegular(
                                          context,
                                          fontSize: 11.sp,
                                          color: selected
                                              ? context.colors.parchmentLight
                                                    .withValues(alpha: 0.85)
                                              : context.colors.inkSoft,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              if (selected)
                                Icon(
                                  Icons.check_circle_rounded,
                                  size: 20.r,
                                  color: context.colors.parchmentLight,
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
