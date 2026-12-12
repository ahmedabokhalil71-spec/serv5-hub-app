import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serv5_hub/core/theming/app_colors_extension.dart';
import 'package:serv5_hub/core/theming/app_theme.dart';
import 'package:serv5_hub/core/utils/time_formatters.dart';
import 'package:serv5_hub/core/widgets/pickers/app_picker_sheets.dart';
import 'package:serv5_hub/core/widgets/pickers/date_range_input_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('showTime returns the confirmed time and null on cancel', (
    WidgetTester tester,
  ) async {
    final BuildContext hostContext = await _pumpHost(tester);

    Future<TimeOfDay?> result = AppPickerSheets.showTime(
      context: hostContext,
      initialTime: const TimeOfDay(hour: 14, minute: 5),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(await result, const TimeOfDay(hour: 14, minute: 5));

    result = AppPickerSheets.showTime(
      context: hostContext,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await result, isNull);
  });

  testWidgets('showDate returns the selected day within bounds', (
    WidgetTester tester,
  ) async {
    final BuildContext hostContext = await _pumpHost(tester);

    final Future<DateTime?> result = AppPickerSheets.showDate(
      context: hostContext,
      firstDate: DateTime(2026, 12, 12),
      lastDate: DateTime(2027, 12, 12),
      initialDate: DateTime(2026, 12, 12),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('20'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(await result, DateTime(2026, 12, 20));
  });

  testWidgets('pickers use the theme onPrimary token in dark mode', (
    WidgetTester tester,
  ) async {
    final BuildContext hostContext = await _pumpHost(
      tester,
      theme: AppTheme.dark,
    );
    final AppColorsExtension colors = hostContext.colors;

    AppPickerSheets.showTime(
      context: hostContext,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    await tester.pumpAndSettle();
    final ColorScheme timeScheme = Theme.of(
      tester.element(find.byType(TimePickerDialog)),
    ).colorScheme;
    expect(timeScheme.primary, colors.primary);
    expect(timeScheme.onPrimary, colors.onPrimary);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    AppPickerSheets.showDate(
      context: hostContext,
      firstDate: DateTime(2026, 12, 12),
      lastDate: DateTime(2027, 12, 12),
      initialDate: DateTime(2026, 12, 12),
    );
    await tester.pumpAndSettle();
    final ThemeData dateTheme = Theme.of(
      tester.element(find.byType(DatePickerDialog)),
    );
    expect(dateTheme.colorScheme.onPrimary, colors.onPrimary);
    expect(dateTheme.datePickerTheme.headerForegroundColor, colors.onPrimary);
  });

  testWidgets('formatTimeOfDay formats a 12-hour clock in both languages', (
    WidgetTester tester,
  ) async {
    final BuildContext hostContext = await _pumpHost(tester);

    expect(formatTimeOfDay(const TimeOfDay(hour: 0, minute: 5)), '12:05 AM');
    expect(formatTimeOfDay(const TimeOfDay(hour: 12, minute: 0)), '12:00 PM');
    expect(formatTimeOfDay(const TimeOfDay(hour: 22, minute: 30)), '10:30 PM');

    await hostContext.setLocale(const Locale('ar'));
    await tester.pumpAndSettle();
    expect(formatTimeOfDay(const TimeOfDay(hour: 9, minute: 7)), '9:07 ص');
    expect(formatTimeOfDay(const TimeOfDay(hour: 21, minute: 7)), '9:07 م');
  });

  test(
    'SlashDateTextInputFormatter inserts slashes and supports backspace',
    () {
      const SlashDateTextInputFormatter formatter =
          SlashDateTextInputFormatter();

      TextEditingValue value = TextEditingValue.empty;
      for (final String char in <String>[
        '0',
        '5',
        '1',
        '2',
        '2',
        '0',
        '2',
        '6',
      ]) {
        final String next = value.text + char;
        value = formatter.formatEditUpdate(
          value,
          TextEditingValue(
            text: next,
            selection: TextSelection.collapsed(offset: next.length),
          ),
        );
      }
      expect(value.text, '05/12/2026');

      // Automatically adds trailing slash after 2 and 4 digits when typing.
      final TextEditingValue afterTwo = formatter.formatEditUpdate(
        const TextEditingValue(
          text: '1',
          selection: TextSelection.collapsed(offset: 1),
        ),
        const TextEditingValue(
          text: '12',
          selection: TextSelection.collapsed(offset: 2),
        ),
      );
      expect(afterTwo.text, '12/');
      expect(afterTwo.selection.baseOffset, 3);

      // Deleting the trailing slash does not immediately re-insert it.
      final TextEditingValue afterBackspace = formatter.formatEditUpdate(
        afterTwo,
        const TextEditingValue(
          text: '12',
          selection: TextSelection.collapsed(offset: 2),
        ),
      );
      expect(afterBackspace.text, '12');
      expect(afterBackspace.selection.baseOffset, 2);

      // Normalizes Arabic-Indic digits.
      final TextEditingValue arabicDigits = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: '١٢٠٥٢٠٢٦',
          selection: TextSelection.collapsed(offset: 8),
        ),
      );
      expect(arabicDigits.text, '12/05/2026');
    },
  );

  test('parseSlashDate validates real calendar dates', () {
    expect(parseSlashDate('12/12/2026'), DateTime(2026, 12, 12));
    expect(parseSlashDate('29/02/2024'), DateTime(2024, 2, 29));
    expect(parseSlashDate('31/02/2026'), isNull);
    expect(parseSlashDate('12/13/2026'), isNull);
    expect(parseSlashDate('12/12/26'), isNull);
    expect(formatSlashDate(DateTime(2026, 5, 9)), '09/05/2026');
  });

  testWidgets(
    'showDateRange switches to manual auto-slash dialog and validates range',
    (WidgetTester tester) async {
      final BuildContext hostContext = await _pumpHost(tester);

      final Future<DateTimeRange?> result = AppPickerSheets.showDateRange(
        context: hostContext,
        firstDate: DateTime(2024, 1, 1),
        lastDate: DateTime(2027, 12, 31),
        initialDateRange: DateTimeRange(
          start: DateTime(2026, 12, 12),
          end: DateTime(2026, 12, 12),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('date-range-switch-to-manual')),
      );
      await tester.pumpAndSettle();

      final Finder fromInput = find.byKey(
        const ValueKey<String>('date-range-from-input'),
      );
      final Finder toInput = find.byKey(
        const ValueKey<String>('date-range-to-input'),
      );
      final Finder confirmButton = find.byKey(
        const ValueKey<String>('date-range-manual-confirm'),
      );

      // Typing digits without slashes formats automatically.
      await tester.enterText(fromInput, '10122026');
      await tester.enterText(toInput, '05122026');
      await tester.pumpAndSettle();

      final TextFormField fromField = tester.widget<TextFormField>(fromInput);
      final TextFormField toField = tester.widget<TextFormField>(toInput);
      expect(fromField.controller?.text, '10/12/2026');
      expect(toField.controller?.text, '05/12/2026');

      // End date before start date is rejected.
      await tester.tap(confirmButton);
      await tester.pumpAndSettle();
      expect(
        find.text('End date must be on or after start date.'),
        findsOneWidget,
      );

      // Invalid calendar date is rejected.
      await tester.enterText(toInput, '31022026');
      await tester.tap(confirmButton);
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid date (dd/MM/yyyy).'), findsOneWidget);

      // Valid range succeeds.
      await tester.enterText(toInput, '15122026');
      await tester.tap(confirmButton);
      await tester.pumpAndSettle();

      final DateTimeRange? picked = await result;
      expect(picked, isNotNull);
      expect(picked!.start, DateTime(2026, 12, 10));
      expect(picked.end, DateTime(2026, 12, 15));
    },
  );
}

Future<BuildContext> _pumpHost(WidgetTester tester, {ThemeData? theme}) async {
  late BuildContext hostContext;
  addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
  await _pumpWithTranslations(
    tester,
    _Host(
      theme: theme,
      onContext: (BuildContext context) => hostContext = context,
    ),
  );
  return hostContext;
}

class _Host extends StatelessWidget {
  const _Host({required this.onContext, this.theme});

  final ValueChanged<BuildContext> onContext;
  final ThemeData? theme;

  @override
  Widget build(BuildContext context) {
    return EasyLocalization(
      supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      startLocale: const Locale('en'),
      child: Builder(
        builder: (BuildContext context) => ScreenUtilPlusInit(
          designSize: const Size(390, 844),
          builder: (BuildContext context, Widget? _) => MaterialApp(
            locale: context.locale,
            supportedLocales: context.supportedLocales,
            localizationsDelegates: context.localizationDelegates,
            theme: theme ?? AppTheme.light,
            home: Builder(
              builder: (BuildContext context) {
                onContext(context);
                return const Scaffold();
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// EasyLocalization reads its JSON assets with real async work (large assets
/// are decoded off the fake-async zone), so pump inside `runAsync` and give
/// the load a moment before settling.
Future<void> _pumpWithTranslations(WidgetTester tester, Widget app) async {
  await tester.runAsync(() async {
    await tester.pumpWidget(app);
    await Future<void>.delayed(const Duration(milliseconds: 300));
  });
  await tester.pumpAndSettle();
}
