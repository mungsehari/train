import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTheme {
  static ThemeData get light => _build(Brightness.light, Palette.light);
  static ThemeData get dark => _build(Brightness.dark, Palette.dark);

  static ThemeData _build(Brightness brightness, Palette p) {
    final isDark = brightness == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.brand,
        brightness: brightness,
        primary: isDark ? const Color(0xFF8FA6FF) : AppColors.brand,
        secondary: AppColors.accent,
        surface: p.surface,
      ),
      scaffoldBackgroundColor: p.background,
      appBarTheme: AppBarTheme(
        backgroundColor: isDark ? AppColors.brandDark : AppColors.brand,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      dividerColor: p.border,
      chipTheme: ChipThemeData(
        backgroundColor: p.surface,
        selectedColor: AppColors.brand,
        side: BorderSide(color: p.border),
        labelStyle:
            TextStyle(fontWeight: FontWeight.w600, color: p.textPrimary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }
}
