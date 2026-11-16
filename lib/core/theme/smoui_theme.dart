import 'package:flutter/material.dart';

import 'game_theme.dart';

/// smoui design tokens and motion specifications adapted for Pawkets Flutter app.
///
/// Based on smoui's craft principles:
/// - Flat fills, spring motion, no harsh strokes or drop shadows.
/// - Focus shown as a smooth change of fill rather than outline rings.
/// - Generous squircle radii (28px for cards, 18px for inputs, 20px for buttons).
/// - Calm, breathing spacing (28px card padding, 14-16px input gaps).
/// - Responsive spring physics and error shake micro-interactions.
abstract final class SmouiTheme {
  // ── Radii ──
  static const double radiusCard = 28.0;
  static const double radiusInput = 18.0;
  static const double radiusButton = 20.0;
  static const double radiusPill = 999.0;
  static const double radiusTag = 12.0;

  // ── Spacing ──
  static const double cardPadding = 28.0;
  static const double itemSpacing = 14.0;
  static const double sectionSpacing = 22.0;

  // ── Flat Fills ──
  static Color surfaceOf(bool isDark) {
    return isDark ? const Color(0xFF1B221E) : const Color(0xFFF6F8F5);
  }

  static Color surfaceElevatedOf(bool isDark) {
    return isDark ? const Color(0xFF222B26) : const Color(0xFFEDF1EC);
  }

  static Color inputFillOf(bool isDark) {
    return isDark ? const Color(0xFF222B26) : const Color(0xFFF0F4EE);
  }

  static Color inputFocusFillOf(bool isDark) {
    return isDark ? const Color(0xFF2A3630) : const Color(0xFFE5EDE3);
  }

  static Color accentOf(bool isDark) {
    return isDark ? const Color(0xFF68B684) : const Color(0xFF2D5A46);
  }

  static Color onAccentOf(bool isDark) {
    return Colors.white;
  }

  static Color borderSubtleOf(bool isDark) {
    return isDark
        ? const Color(0xFF2E3831)
        : const Color(0xFFE2E7DF);
  }

  static Color textPrimaryOf(bool isDark) {
    return isDark ? const Color(0xFFF1F5F2) : const Color(0xFF1A261F);
  }

  static Color textSecondaryOf(bool isDark) {
    return isDark ? const Color(0xFF9CAD9F) : const Color(0xFF536758);
  }

  static Color textMutedOf(bool isDark) {
    return isDark ? const Color(0xFF6B7E6F) : const Color(0xFF8A9C8E);
  }

  // ── Spring Motion Timing ──
  static const Duration springDuration = Duration(milliseconds: 320);
  static const Duration shakeDuration = Duration(milliseconds: 400);
  static const Curve springCurve = Curves.easeOutCubic;
}
