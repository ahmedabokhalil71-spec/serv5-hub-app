import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors_extension.dart';
import 'app_text_theme.dart';
import 'app_theme_mode.dart';

abstract class AppTheme {
  AppTheme._();

  static ThemeData get light => lightForLocale(const Locale('en'));

  static ThemeData lightForLocale(Locale locale) => _buildTheme(
    brightness: Brightness.light,
    colors: AppColorsExtension.light,
    locale: locale,
  );

  static ThemeData get dark => darkForLocale(const Locale('en'));

  static ThemeData darkForLocale(Locale locale) => _buildTheme(
    brightness: Brightness.dark,
    colors: AppColorsExtension.dark,
    locale: locale,
  );

  static ThemeData themeFor(
    AppThemeMode mode,
    Brightness platformBrightness,
    Locale locale,
  ) {
    return mode.resolvedIsDark(platformBrightness)
        ? darkForLocale(locale)
        : lightForLocale(locale);
  }

  static SystemUiOverlayStyle overlayStyleFor(
    AppThemeMode mode,
    Brightness platformBrightness,
  ) {
    final AppColorsExtension colors = mode.resolvedIsDark(platformBrightness)
        ? AppColorsExtension.dark
        : AppColorsExtension.light;
    return systemOverlayStyle(colors);
  }

  static SystemUiOverlayStyle systemOverlayStyle(AppColorsExtension colors) {
    final Brightness iconBrightness = colors.isDark
        ? Brightness.light
        : Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: iconBrightness,
      statusBarBrightness: iconBrightness == Brightness.light
          ? Brightness.dark
          : Brightness.light,
      systemNavigationBarColor: colors.background,
      systemNavigationBarIconBrightness: iconBrightness,
      systemNavigationBarDividerColor: colors.divider,
    );
  }

  static ThemeData _buildTheme({
    required Brightness brightness,
    required AppColorsExtension colors,
    required Locale locale,
  }) {
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: colors.background,
      canvasColor: colors.background,
      primaryColor: colors.primary,

      colorScheme: ColorScheme(
        brightness: brightness,
        primary: colors.primary,
        onPrimary: colors.onPrimary,
        secondary: colors.secondary,
        onSecondary: colors.onSecondary,
        error: colors.error,
        onError: colors.onPrimary,
        surface: colors.surface,
        onSurface: colors.textPrimary,
        outline: colors.border,
        outlineVariant: colors.divider,
        primaryContainer: colors.aiTint,
        onPrimaryContainer: colors.aiAccent,
        secondaryContainer: colors.warningTint,
        onSecondaryContainer: colors.warning,
        surfaceContainerHighest: colors.surfaceHighest,
      ),

      extensions: <ThemeExtension<dynamic>>[colors],

      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (BuildContext context) =>
            const Icon(Icons.arrow_back_ios_new_rounded),
      ),

      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: colors.onBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: systemOverlayStyle(colors),
        iconTheme: IconThemeData(color: colors.onBackground),
        titleTextStyle: TextStyle(
          color: colors.onBackground,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          fontFamily: AppFonts.forLocale(locale),
        ),
      ),

      cardTheme: CardThemeData(
        color: colors.surfaceElevated,
        elevation: 0,
        shadowColor: colors.shadow.withValues(
          alpha: colors.isDark ? 0.28 : 0.08,
        ),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: colors.border),
        ),
      ),

      dividerTheme: DividerThemeData(color: colors.divider, thickness: 1),

      iconTheme: IconThemeData(color: colors.iconColor),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.buttonColor,
          foregroundColor: colors.onPrimary,
          disabledBackgroundColor: colors.disabledColor,
          disabledForegroundColor: colors.textSecondary,
          elevation: 0,
          shadowColor: colors.primary.withValues(alpha: 0.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colors.buttonColor,
          foregroundColor: colors.onPrimary,
          disabledBackgroundColor: colors.disabledColor,
          disabledForegroundColor: colors.textSecondary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.primary,
          side: BorderSide(color: colors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: colors.primary),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surface,
        hintStyle: TextStyle(
          color: colors.textSecondary,
          fontFamily: AppFonts.forLocale(locale),
        ),
        labelStyle: TextStyle(
          color: colors.textSecondary,
          fontFamily: AppFonts.forLocale(locale),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: colors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: colors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: colors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: colors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: colors.error, width: 1.5),
        ),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: colors.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titleTextStyle: TextStyle(
          color: colors.textPrimary,
          fontFamily: AppFonts.forLocale(locale),
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: TextStyle(
          color: colors.textPrimary,
          fontFamily: AppFonts.forLocale(locale),
          fontSize: 14,
          height: 1.5,
        ),
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: colors.surfaceElevated,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: colors.brandNavy,
        contentTextStyle: TextStyle(
          color: colors.onBrand,
          fontFamily: AppFonts.forLocale(locale),
        ),
        behavior: SnackBarBehavior.floating,
      ),

      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.primary,
        circularTrackColor: colors.progressTrack,
        linearTrackColor: colors.progressTrack,
      ),

      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith<Color?>(
          (states) => states.contains(WidgetState.selected)
              ? colors.primary
              : colors.surface,
        ),
        checkColor: WidgetStateProperty.all(colors.onPrimary),
        side: BorderSide(color: colors.border),
      ),

      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith<Color?>(
          (states) => states.contains(WidgetState.selected)
              ? colors.onPrimary
              : colors.textSecondary,
        ),
        trackColor: WidgetStateProperty.resolveWith<Color?>(
          (states) => states.contains(WidgetState.selected)
              ? colors.primary
              : colors.border,
        ),
      ),

      listTileTheme: ListTileThemeData(
        iconColor: colors.iconColor,
        textColor: colors.textPrimary,
        selectedColor: colors.primary,
        selectedTileColor: colors.selectedTint.withValues(alpha: 0.3),
      ),

      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: colors.surfaceElevated,
        selectedItemColor: colors.primary,
        unselectedItemColor: colors.textSecondary,
      ),

      textTheme: buildAppTextTheme(colors, locale),

      splashColor: colors.primary.withValues(alpha: 0.08),
      highlightColor: colors.primary.withValues(alpha: 0.04),
      hoverColor: colors.primary.withValues(alpha: 0.04),
      focusColor: colors.primary.withValues(alpha: 0.08),
    );
  }
}
