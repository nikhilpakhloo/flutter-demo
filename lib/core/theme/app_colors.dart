import 'package:flutter/material.dart';

/// Central palette for the app: dark & moody.
///
/// Note colors are deep, desaturated jewel tones. They stand out from the
/// near-black background without glowing, and keep strong contrast with
/// the warm off-white card text.
abstract final class AppColors {
  // Surfaces
  static const Color lightBackground = Color(0xFFF7F5F0);
  static const Color darkBackground = Color(0xFF0E0E11); // near-black
  static const Color darkSurface = Color(0xFF1A1A1F); // search, chips

  // Text
  static const Color ink = Color(0xFF1B1B1F); // dark text on light accents
  static const Color cream = Color(0xFFF3EEE6); // primary text on cards
  static Color creamMuted = cream.withValues(alpha: 0.68);

  // Accent (FAB, selected chip): warm cream on dark
  static const Color accent = cream;

  /// Moody note colors.
  static const List<Color> notePalette = [
    Color(0xFF24504C), // deep teal
    Color(0xFF4A3354), // plum
    Color(0xFF4B4D2C), // olive
    Color(0xFF5A3428), // rust
    Color(0xFF263A5E), // midnight blue
    Color(0xFF34503A), // moss
    Color(0xFF552E3B), // wine
    Color(0xFF5E4A24), // ochre
  ];

  static Color noteColor(int index) => notePalette[index % notePalette.length];
}
