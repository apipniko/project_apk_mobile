import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_typography.dart';

abstract final class AppRadius {
  static const card = 16.0;
  static const input = 12.0;
  static const chip = 999.0;
}

ThemeData buildAppTheme() {
  final textTheme = AppTypography.textTheme;

  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.bgCanvas,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primaryAction,
      primary: AppColors.primaryAction,
      surface: AppColors.surfaceWhite,
    ),
    fontFamily: 'Plus Jakarta Sans',
    textTheme: textTheme,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.primaryDark,
      foregroundColor: AppColors.surfaceWhite,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceWhite,
      hintStyle: textTheme.bodyMedium,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        borderSide: const BorderSide(color: AppColors.borderSubtle),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        borderSide: const BorderSide(color: AppColors.borderSubtle),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        borderSide: const BorderSide(color: AppColors.primaryAction, width: 1.5),
      ),
    ),
  );
}
