// Builds the single ThemeData that MaterialApp uses for the whole app.
// It sets the Material 3 colors, the page background, the bottom navigation
// bar look and the shared text field style, so screens stay short.

import 'package:flutter/material.dart';

import 'package:final_project/theme/app_colors.dart';

/// The one font family of the app: Roboto, the Android system font. It is
/// named everywhere a style replaces the theme's text style completely
/// (button labels, the animated card labels), so every text in the app uses
/// the same family on every phone instead of falling back to whatever the
/// platform picks for a style without one.
const String appFontFamily = 'Roboto';

/// Creates the one light theme of ASL Coms.
class AppTheme {
  // This class only builds a theme, so it is never created.
  AppTheme._();

  /// Returns the theme used by MaterialApp.
  static ThemeData buildLightTheme() {
    ColorScheme baseColors = ColorScheme.fromSeed(seedColor: AppColors.primary);
    ColorScheme appColors = baseColors.copyWith(
      primary: AppColors.primary,
      surface: AppColors.surface,
      error: AppColors.danger,
    );

    TextTheme baseTextTheme = ThemeData.light().textTheme;
    TextTheme appTextTheme = baseTextTheme.apply(
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: appFontFamily,
      colorScheme: appColors,
      textTheme: appTextTheme,
      scaffoldBackgroundColor: AppColors.background,
      navigationBarTheme: _buildNavigationBarTheme(),
      inputDecorationTheme: _buildInputDecorationTheme(),
    );
  }

  /// The look of the 6-tab bottom navigation bar.
  static NavigationBarThemeData _buildNavigationBarTheme() {
    return const NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      indicatorColor: AppColors.primaryLight,
      surfaceTintColor: AppColors.surface,
      height: 72,
      elevation: 2,
    );
  }

  /// The shared look of every TextField and TextFormField.
  static InputDecorationTheme _buildInputDecorationTheme() {
    return InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      hintStyle: const TextStyle(color: AppColors.textMuted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: _buildInputBorder(AppColors.border),
      enabledBorder: _buildInputBorder(AppColors.border),
      focusedBorder: _buildInputBorder(AppColors.primary),
      errorBorder: _buildInputBorder(AppColors.danger),
      focusedErrorBorder: _buildInputBorder(AppColors.danger),
    );
  }

  /// Builds one rounded text field outline in the given color.
  static OutlineInputBorder _buildInputBorder(Color color) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color),
    );
  }
}
