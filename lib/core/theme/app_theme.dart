import 'package:flutter/material.dart';

/// Colours for light and dark themes.
class AppColors {
  static const primary = Color(0xFF667EEA);
  static const primaryDark = Color(0xFF764BA2);
  static const accent = Color(0xFF4F46E5);
  static const accentDark = Color(0xFF818CF8);

  static const background = Color(0xFFF5F7FB);
  static const backgroundDark = Color(0xFF0F172A);

  static const surfaceDark = Color(0xFF1E293B);

  static const field = Color(0xFFF0F4FF);
  static const fieldDark = Color(0xFF273549);

  static const border = Color(0xFFE5E7EB);
  static const borderDark = Color(0xFF334155);

  static const textPrimary = Color(0xFF111827);
  static const textPrimaryDark = Color(0xFFF8FAFC);

  static const textSecondary = Color(0xFF6B7280);
  static const textSecondaryDark = Color(0xFF94A3B8);

  static const success = Color(0xFF10B981);
  static const warning = Color(0xFFF59E0B);
  static const danger = Color(0xFFEF4444);

  static const dangerBg = Color(0xFFFEE2E2);
  static const dangerBgDark = Color(0xFF3B1820);
  static const dangerText = Color(0xFFB91C1C);
  static const dangerTextDark = Color(0xFFFCA5A5);

  static const info = Color(0xFF3B82F6);
  static const infoBg = Color(0xFFE8EEFF);
  static const infoBgDark = Color(0xFF253055);

  static const gradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [primary, primaryDark],
  );

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color bgOf(BuildContext context) =>
      isDark(context) ? backgroundDark : background;

  static Color surfaceOf(BuildContext context) =>
      isDark(context) ? surfaceDark : Colors.white;

  static Color fieldOf(BuildContext context) =>
      isDark(context) ? fieldDark : field;

  static Color borderOf(BuildContext context) =>
      isDark(context) ? borderDark : border;

  static Color textPrimaryOf(BuildContext context) =>
      isDark(context) ? textPrimaryDark : textPrimary;

  static Color textSecondaryOf(BuildContext context) =>
      isDark(context) ? textSecondaryDark : textSecondary;

  static Color accentOf(BuildContext context) =>
      isDark(context) ? accentDark : accent;

  static Color infoBgOf(BuildContext context) =>
      isDark(context) ? infoBgDark : infoBg;

  static Color dangerBgOf(BuildContext context) =>
      isDark(context) ? dangerBgDark : dangerBg;

  static Color dangerTextOf(BuildContext context) =>
      isDark(context) ? dangerTextDark : dangerText;
}

class AppTheme {
  static ThemeData get light => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        fontFamily: 'Inter',
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.accent,
          brightness: Brightness.light,
        ).copyWith(
          primary: AppColors.accent,
          surface: Colors.white,
          onSurface: AppColors.textPrimary,
        ),
        dividerColor: AppColors.border,
        dialogTheme: const DialogThemeData(
          backgroundColor: Colors.white,
        ),
        popupMenuTheme: const PopupMenuThemeData(
          color: Colors.white,
        ),
      );

  static ThemeData get dark => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        fontFamily: 'Inter',
        scaffoldBackgroundColor: AppColors.backgroundDark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.accentDark,
          brightness: Brightness.dark,
        ).copyWith(
          primary: AppColors.accentDark,
          surface: AppColors.surfaceDark,
          onSurface: AppColors.textPrimaryDark,
        ),
        dividerColor: AppColors.borderDark,
        dialogTheme: const DialogThemeData(
          backgroundColor: AppColors.surfaceDark,
        ),
        popupMenuTheme: const PopupMenuThemeData(
          color: AppColors.surfaceDark,
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.textPrimaryDark,
            side: const BorderSide(color: AppColors.borderDark),
          ),
        ),
      );
}
