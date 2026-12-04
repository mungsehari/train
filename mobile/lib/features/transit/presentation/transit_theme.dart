import 'package:flutter/material.dart';

import '../data/models/transit_line.dart';

/// Colours for the Local and Metro tabs, so each feels different.
class TransitTheme {
  const TransitTheme(this.gradient, this.accent, this.icon);

  final List<Color> gradient;
  final Color accent;
  final IconData icon;

  static const local = TransitTheme(
    [Color(0xFF7A1414), Color(0xFFE64A19)],
    Color(0xFFFFB199),
    Icons.directions_railway,
  );

  static const metro = TransitTheme(
    [Color(0xFF1A237E), Color(0xFF7B1FA2)],
    Color(0xFFD1B3FF),
    Icons.subway,
  );

  static TransitTheme of(TransitMode mode) =>
      mode == TransitMode.metro ? metro : local;
}
