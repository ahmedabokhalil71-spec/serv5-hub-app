import 'package:flutter/material.dart';

/// Single source of truth for application colors.
abstract class AppColors {
  AppColors._();

  // Brand.
  static const Color primary = Color(0xFF2558A7);
  static const Color brandNavy = Color(0xFF16205C);
  static const Color secondary = Color(0xFFDD8548);

  // Background and surfaces.
  static const Color background = Color(0xFFF7F7F3);
  static const Color surface = Color(0xFFFFFFFF);

  // Text.
  static const Color textPrimary = Color(0xFF24342F);
  static const Color textSecondary = Color(0xFF718078);

  // Borders.
  static const Color border = Color(0xFFE2E1D9);

  // Status.
  static const Color successTint = Color(0xFFE7EFE9);
  static const Color warning = Color(0xFF94621F);
  static const Color warningTint = Color(0xFFF7F0DF);

  // AI.
  static const Color aiAccent = Color(0xFF665A91);
  static const Color aiTint = Color(0xFFF0EDF7);

  // Semantic component aliases.
  static const Color iconColor = brandNavy;
  static const Color buttonColor = primary;
  static const Color disabledColor = border;
  static const Color error = Color(0xFFB42318);
  static const Color success = Color(0xFF1F7A4C);

  // Legacy aliases.
  static const Color lapis = primary;
  static const Color gold = secondary;

  static const Color ink = textPrimary;
  static const Color inkSoft = textSecondary;

  static const Color parchment = background;
  static const Color parchmentLight = surface;
  static const Color parchmentDeep = border;

  static const Color goldDark = secondary;
  static const Color goldBorder = border;

  static const Color badgeGold = warningTint;
  static const Color badgeGoldText = warning;
  static const Color badgeGoldSubtext = warning;

  static const Color sand = border;

  static const Color badgeOpenBg = successTint;
  static const Color badgeOpenText = textPrimary;

  static const Color badgeUpcomingBg = aiTint;
  static const Color badgeUpcomingText = aiAccent;

  // Semantic on-colors.
  static const Color onBackground = brandNavy;
  static const Color onPrimary = surface;
  static const Color onSecondary = surface;
  static const Color onBrand = surface;

  // Semantic component colors.
  static const Color divider = border;
  static const Color scrim = Color(0xFF000000);
  static const Color shadow = brandNavy;
  static const Color progressTrack = Color(0xFFDCE7F8);
  static const Color mutedSurface = Color(0xFFE9EEEB);
  static const Color successStrong = Color(0xFF527261);
  static const Color selectedTint = Color(0xFFD5E1F4);

  // Dark brand: lighter tints of Lapis and Gold keep the brand identity while
  // remaining legible on deep navy surfaces.
  static const Color darkPrimary = Color(0xFF8FB4FF);
  static const Color darkBrandNavy = Color(0xFF1B2B57);
  static const Color darkSecondary = Color(0xFFEBA96F);

  // Dark backgrounds and surface elevations.
  static const Color darkBackground = Color(0xFF0B1229);
  static const Color darkSurface = Color(0xFF131D38);
  static const Color darkSurfaceElevated = Color(0xFF1A2647);
  static const Color darkSurfaceHighest = Color(0xFF243257);

  // Dark text and on-colors.
  static const Color darkTextPrimary = Color(0xFFEDF2FF);
  static const Color darkTextSecondary = Color(0xFFA7B4D0);
  static const Color darkOnBackground = Color(0xFFEDF2FF);
  static const Color darkOnPrimary = Color(0xFF0B1229);
  static const Color darkOnSecondary = Color(0xFF0B1229);
  static const Color darkOnBrand = Color(0xFFEDF2FF);

  // Dark borders and effects.
  static const Color darkBorder = Color(0xFF304060);
  static const Color darkDivider = Color(0xFF263354);
  static const Color darkIconColor = Color(0xFFB9C8E8);
  static const Color darkDisabled = Color(0xFF33405F);
  static const Color darkScrim = Color(0xFF050914);
  static const Color darkShadow = Color(0xFF050914);

  // Dark status colors.
  static const Color darkSuccessTint = Color(0xFF16392E);
  static const Color darkSuccess = Color(0xFF7FD1A6);
  static const Color darkSuccessStrong = Color(0xFF7FD1A6);
  static const Color darkWarning = Color(0xFFE8B36C);
  static const Color darkWarningTint = Color(0xFF3A2E1B);
  static const Color darkError = Color(0xFFFF8F82);

  // Dark AI colors.
  static const Color darkAiAccent = Color(0xFFBCA9F2);
  static const Color darkAiTint = Color(0xFF272348);

  // Dark component colors.
  static const Color darkProgressTrack = Color(0xFF24345C);
  static const Color darkMutedSurface = Color(0xFF2A3A5C);
  static const Color darkSelectedTint = Color(0xFF22345F);
}
