import 'package:flutter/material.dart';

class GameTheme {
  GameTheme._();

  // Dark Mode Palette ("Forest Night")
  static const Color darkBackground = Color(0xFF0E1511);
  static const Color darkSurface = Color(0xFF151F1A);
  static const Color darkSurfaceCard = Color(0xFF151F1A);
  static const Color darkSurfaceElevated = Color(0xFF1B2821);
  static const Color darkSurfaceBorder = Color(0xFF25352C);
  static const Color darkSurfaceBorderSubtle = Color(0xFF25352C);

  // Light Mode Palette ("Warm Parchment")
  static const Color lightBackground = Color(0xFFF6F4EE);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceCard = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFEFECE4);
  static const Color lightSurfaceBorder = Color(0xFFE2DFD7);
  static const Color lightSurfaceBorderSubtle = Color(0xFFE2DFD7);

  // Accents
  static const Color primary = Color(0xFF58B37C); // dark mode primary accent
  static const Color primaryLight = Color(0xFF58B37C);
  static const Color lightPrimary = Color(0xFF1B4332);
  static const Color secondarySage = Color(0xFF40916C);
  static const Color accentMintFill = Color(0xFF1E3528);
  static const Color accentMintText = Color(0xFF6FD095);
  static const Color accentGold = Color(0xFFE09F3E);
  static const Color accentGoldTint = Color(0xFF2B2318);
  static const Color accentRuby = Color(0xFFD9534F);
  static const Color accentRubyTint = Color(0xFF2C1A1B);
  static const Color accentRubyBorder = Color(0xFF6E2B2B);
  static const Color accentEmerald = Color(0xFF58B37C);
  static const Color accentCyan = Color(0xFF6FD095);
  static const Color primaryCyan = Color(0xFF6FD095);
  static const Color accentPurple = Color(0xFF40916C);

  // Text Tokens
  static const Color darkTextPrimary = Color(0xFFF1F5F2);
  static const Color darkTextSecondary = Color(0xFF94A69B);
  static const Color darkTextMuted = Color(0xFF5C6E64);

  static const Color lightTextPrimary = Color(0xFF16211B);
  static const Color lightTextSecondary = Color(0xFF5C6B62);
  static const Color lightTextMuted = Color(0xFF95A199);

  // Backward compatibility getters
  static const Color background = darkBackground;
  static const Color surface = darkSurface;
  static const Color surfaceCard = darkSurfaceCard;
  static const Color surfaceBorder = darkSurfaceBorder;
  static const Color surfaceBorderSubtle = darkSurfaceBorderSubtle;
  static const Color textPrimary = darkTextPrimary;
  static const Color textSecondary = darkTextSecondary;
  static const Color textMuted = darkTextMuted;

  static ThemeData get lightTheme {
    final scheme = const ColorScheme.light(
      primary: lightPrimary,
      secondary: secondarySage,
      surface: lightSurface,
      error: accentRuby,
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onSurface: lightTextPrimary,
      onError: Colors.white,
    );
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: lightBackground,
      primaryColor: lightPrimary,
      fontFamily: 'Inter',
      colorScheme: scheme,
      dividerColor: lightSurfaceBorder,
      cardTheme: CardThemeData(
        color: lightSurfaceCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: lightSurfaceBorder, width: 1.0),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: lightTextPrimary),
        titleTextStyle: TextStyle(
          color: lightTextPrimary,
          fontSize: 26,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
          fontFamily: 'Inter',
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: lightPrimary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: lightSurfaceElevated,
          disabledForegroundColor: lightTextMuted,
          elevation: 0,
          minimumSize: const Size.fromHeight(54),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, fontFamily: 'Inter'),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: lightTextPrimary,
          side: const BorderSide(color: lightSurfaceBorder),
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, fontFamily: 'Inter'),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: lightSurface,
        labelStyle: const TextStyle(color: lightTextSecondary, fontFamily: 'Inter'),
        hintStyle: const TextStyle(color: lightTextMuted, fontFamily: 'Inter'),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: lightSurfaceBorder)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: lightSurfaceBorder)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: lightPrimary, width: 1.4)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : lightTextMuted),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? lightPrimary : lightSurfaceBorder),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: lightTextPrimary,
        contentTextStyle: const TextStyle(color: Colors.white, fontFamily: 'Inter'),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  static ThemeData get darkTheme {
    final scheme = const ColorScheme.dark(
      primary: primary,
      secondary: accentMintText,
      surface: darkSurface,
      error: accentRuby,
      onPrimary: Color(0xFF0E1511),
      onSecondary: Color(0xFF0E1511),
      onSurface: darkTextPrimary,
      onError: Colors.white,
    );
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkBackground,
      primaryColor: primary,
      fontFamily: 'Inter',
      colorScheme: scheme,
      dividerColor: darkSurfaceBorder,
      cardTheme: CardThemeData(
        color: darkSurfaceCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: darkSurfaceBorder, width: 1.0),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: darkTextPrimary),
        titleTextStyle: TextStyle(
          color: darkTextPrimary,
          fontSize: 26,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
          fontFamily: 'Inter',
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: const Color(0xFF0E1511),
          disabledBackgroundColor: darkSurfaceElevated,
          disabledForegroundColor: darkTextMuted,
          elevation: 0,
          minimumSize: const Size.fromHeight(54),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, fontFamily: 'Inter'),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: darkTextPrimary,
          side: const BorderSide(color: darkSurfaceBorder),
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, fontFamily: 'Inter'),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkSurfaceElevated,
        labelStyle: const TextStyle(color: darkTextSecondary, fontFamily: 'Inter'),
        hintStyle: const TextStyle(color: darkTextMuted, fontFamily: 'Inter'),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: darkSurfaceBorder)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: darkSurfaceBorder)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: primary, width: 1.4)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? const Color(0xFF0E1511) : darkTextMuted),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? primary : darkSurfaceBorder),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: darkSurfaceElevated,
        contentTextStyle: const TextStyle(color: darkTextPrimary, fontFamily: 'Inter'),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
