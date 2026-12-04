import 'package:flutter/material.dart';

abstract final class RawanColors {
  static const Color primaryDark = Color(0xFF0E3A2F);
  static const Color primaryAction = Color(0xFF147A65);
  static const Color bgCanvas = Color(0xFFF5F7F7);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color borderSubtle = Color(0xFFDCE4E2);
  static const Color textPrimary = Color(0xFF10201C);
  static const Color textSecondary = Color(0xFF5B6B67);
  static const Color statusSuccess = Color(0xFF16A34A);
  static const Color statusSuccessSurface = Color(0xFFE7F7EE);
  static const Color statusWarning = Color(0xFFD97706);
  static const Color statusWarningSurface = Color(0xFFFEF3C7);
  static const Color statusDanger = Color(0xFFDC2626);
  static const Color statusDangerSurface = Color(0xFFFEE2E2);
  static const Color infoSurface = Color(0xFFEFF2FF);
}

abstract final class RawanRadius {
  static const double card = 16;
  static const double input = 12;
  static const double chip = 999;
}

ThemeData buildRawanTheme() {
  final colorScheme = ColorScheme.fromSeed(
    seedColor: RawanColors.primaryAction,
    primary: RawanColors.primaryAction,
    surface: RawanColors.surfaceWhite,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: RawanColors.bgCanvas,
    fontFamily: 'Inter',
    appBarTheme: const AppBarTheme(
      backgroundColor: RawanColors.primaryDark,
      foregroundColor: RawanColors.surfaceWhite,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: RawanColors.surfaceWhite,
      hintStyle: const TextStyle(color: RawanColors.textSecondary),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(RawanRadius.input),
        borderSide: const BorderSide(color: RawanColors.borderSubtle),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: RawanColors.primaryAction,
        foregroundColor: RawanColors.surfaceWhite,
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(RawanRadius.input),
        ),
      ),
    ),
  );
}
