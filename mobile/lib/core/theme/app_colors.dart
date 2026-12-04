import 'package:flutter/material.dart';

/// Colors that stay the same in light and dark mode.
class AppColors {
  static const Color brand = Color(0xFF1F3A93);
  static const Color brandDark = Color(0xFF14266B);
  static const Color accent = Color(0xFFFF6B35);
  static const Color success = Color(0xFF1E9E5A);
  static const Color warning = Color(0xFFE08A00);
}

/// Colors that change with the theme. Get them with `context.pal`.
class Palette {
  const Palette({
    required this.background,
    required this.surface,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.muted,
  });

  final Color background;
  final Color surface;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;

  /// Soft fill for small badges.
  final Color muted;

  static const light = Palette(
    background: Color(0xFFF4F6FB),
    surface: Colors.white,
    border: Color(0xFFE5E8F0),
    textPrimary: Color(0xFF1B1E2B),
    textSecondary: Color(0xFF6B7280),
    muted: Color(0xFFF1F3F9),
  );

  static const dark = Palette(
    background: Color(0xFF0E1220),
    surface: Color(0xFF181D31),
    border: Color(0xFF2A3050),
    textPrimary: Color(0xFFEAEDF7),
    textSecondary: Color(0xFF9AA3BC),
    muted: Color(0xFF222842),
  );
}

extension PaletteContext on BuildContext {
  Palette get pal => Theme.of(this).brightness == Brightness.dark
      ? Palette.dark
      : Palette.light;
}
