import 'package:flutter/material.dart';

class GameTheme {
  GameTheme._();

  // ─── Warm Woodland Tactile Aesthetic System ─────────────────────────
  // Duolingo-style tactile warmth: botanical forest greens, warm alabaster cream,
  // rich pine charcoal, soft sage, and sunny honey amber. Zero radioactive neon glow!

  // Light Surfaces ("Warm Alabaster & Sage")
  static const Color canvas = Color(0xFFFAF7F2); // Warm alabaster cream — never cold blue-grey
  static const Color surface = Color(0xFFFFFFFF); // Pure white card surface
  static const Color surfaceRaised = Color(0xFFF3ECE3); // Secondary surface / unselected pill fill
  static const Color surfaceBorder = Color(0xFFEAE3D9); // Tactile subtle card border (1.5px)
  static const Color surfaceBorderBottom = Color(0xFFDDD4C8); // Tactile 3D bottom lip (3.5px)
  static const Color surfaceBorderSubtle = Color(0xFFEAE3D9);

  // Dark Surfaces ("Deep Moss & Soft Sage" — ZERO Neon Glow)
  static const Color darkBackground = Color(0xFF141110); // Warm deep pine charcoal — NOT cold navy #0B111A
  static const Color darkSurface = Color(0xFF1D1816); // Card / Surface Fill
  static const Color darkSurfaceCard = Color(0xFF1D1816); // Card / Surface Fill
  static const Color darkSurfaceElevated = Color(0xFF241E1C); // Secondary surface / input fill
  static const Color darkSurfaceBorder = Color(0xFF2C2522); // Card Border (1.5px)
  static const Color darkSurfaceBorderBottom = Color(0xFF181311); // Tactile bottom lip on dark buttons (3.5px)
  static const Color darkSurfaceBorderSubtle = Color(0xFF2C2522);

  // Primary: Rich Botanical Forest Green (Light) / Desaturated Soft Sage (Dark)
  static const Color primary = Color(0xFFC85A32); // Rich botanical forest green
  static const Color primaryBottom = Color(0xFFA64420); // 3px bottom lip in Light Mode
  static const Color primaryLight = Color(0xFFE87A54); // Desaturated soft sage (No neon!)
  static const Color darkPrimaryBottom = Color(0xFFB85632); // 3px bottom lip in Dark Mode
  static const Color primaryDark = Color(0xFFA64420);
  static const Color primaryContainer = Color(0xFFFBECE6); // Soft pale sage tint
  static const Color darkPrimaryContainer = Color(0xFF2D1E19); // Subtle elevated moss tint

  // Selected Card Tokens (CRITICAL CONTRAST FIX)
  static const Color selectedFillLight = Color(0xFFFBECE6);
  static const Color selectedBorderLight = Color(0xFFC85A32);
  static const Color selectedTitleLight = Color(0xFF28221F);
  static const Color selectedSubtitleLight = Color(0xFF7A6F68);

  static const Color selectedFillDark = Color(0xFF2D1E19);
  static const Color selectedBorderDark = Color(0xFFE87A54);
  static const Color selectedTitleDark = Color(0xFFF6F2EC);
  static const Color selectedSubtitleDark = Color(0xFFA0948C);

  // Accent: Warm Amber (for Streaks, XP, and Highlights)
  static const Color accentAmberFillLight = Color(0xFFFFF3D6);
  static const Color accentAmberBorderLight = Color(0xFFF4A261);
  static const Color accentAmberTextLight = Color(0xFFD97706);

  static const Color accentAmberFillDark = Color(0xFF2A2116);
  static const Color accentAmberBorderDark = Color(0xFF85581A);
  static const Color accentAmberTextDark = Color(0xFFF3A847);

  static const Color accent = Color(0xFFD97706);
  static const Color accentLight = Color(0xFFFFF3D6);
  static const Color accentDark = Color(0xFFB45309);
  static const Color accentGold = Color(0xFFD97706);
  static const Color accentGoldLight = Color(0xFFFFF3D6);

  // Semantic Accents
  static const Color accentForest = Color(0xFF4E6E52); // Olive Sage for mindful habit completions
  static const Color accentForestDark = Color(0xFF6F9B73); // Olive Sage light/dark mode accent
  static const Color accentCyan = Color(0xFF2A9D8F); // Forest teal
  static const Color accentRuby = Color(0xFFD9534F); // Warm terracotta rose
  static const Color accentHeart = Color(0xFFE56B6F); // Soft rose coral

  // Semantic: Pet mood colors
  static const Color petHappy = Color(0xFFC85A32);
  static const Color petNeutral = Color(0xFFD97706);
  static const Color petSad = Color(0xFFD9534F);

  // Text Tokens - Light Mode (High Contrast Woodland Charcoal)
  static const Color lightTextPrimary = Color(0xFF28221F);
  static const Color lightTextSecondary = Color(0xFF61564F);
  static const Color lightTextMuted = Color(0xFF8C7F77);

  // Text Tokens - Dark Mode (Pristine Crisp Off-White)
  static const Color darkTextPrimary = Color(0xFFF6F2EC);
  static const Color darkTextSecondary = Color(0xFFA0948C);
  static const Color darkTextMuted = Color(0xFF695F59);

  // ─── Helpers for theme-aware colors ──────────────────────────────────
  static Color textPrimaryOf(bool isDark) => isDark ? darkTextPrimary : lightTextPrimary;
  static Color textSecondaryOf(bool isDark) => isDark ? darkTextSecondary : lightTextSecondary;
  static Color textMutedOf(bool isDark) => isDark ? darkTextMuted : lightTextMuted;
  static Color surfaceOf(bool isDark) => isDark ? darkSurfaceCard : surface;
  static Color surfaceElevatedOf(bool isDark) => isDark ? darkSurfaceElevated : surfaceRaised;
  static Color borderOf(bool isDark) => isDark ? darkSurfaceBorder : surfaceBorder;
  static Color borderBottomOf(bool isDark) => isDark ? darkSurfaceBorderBottom : surfaceBorderBottom;
  static Color primaryOf(bool isDark) => isDark ? primaryLight : primary;
  static Color onPrimaryOf(bool isDark) => isDark ? const Color(0xFF141110) : Colors.white;
  static Color primaryBottomOf(bool isDark) => isDark ? darkPrimaryBottom : primaryBottom;

  static Color selectedCardFill(bool isDark) => isDark ? selectedFillDark : selectedFillLight;
  static Color selectedCardBorder(bool isDark) => isDark ? selectedBorderDark : selectedBorderLight;
  static Color selectedCardTitle(bool isDark) => isDark ? selectedTitleDark : selectedTitleLight;
  static Color selectedCardSubtitle(bool isDark) => isDark ? selectedSubtitleDark : selectedSubtitleLight;

  static Color amberFill(bool isDark) => isDark ? accentAmberFillDark : accentAmberFillLight;
  static Color amberBorder(bool isDark) => isDark ? accentAmberBorderDark : accentAmberBorderLight;
  static Color amberText(bool isDark) => isDark ? accentAmberTextDark : accentAmberTextLight;

  static ThemeData get lightTheme {
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: canvas,
      primaryColor: primary,
      fontFamily: GameTextStyles.bodyFamily,
      colorScheme: const ColorScheme.light(
        primary: primary,
        secondary: accentGold,
        surface: surface,
        error: accentRuby,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: lightTextPrimary,
        onError: Colors.white,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(GameRadius.lg),
          side: const BorderSide(color: surfaceBorder, width: 1.5),
        ),
        margin: EdgeInsets.zero,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: lightTextPrimary),
        titleTextStyle: TextStyle(
          fontFamily: GameTextStyles.displayFamily,
          color: lightTextPrimary,
          fontSize: 24,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(44, 48),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(GameRadius.pill)),
          ),
          textStyle: const TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          textStyle: const TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: const BorderSide(color: primary, width: 1.5),
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(GameRadius.pill),
          ),
          textStyle: const TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(GameRadius.md),
          borderSide: const BorderSide(color: surfaceBorder, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(GameRadius.md),
          borderSide: const BorderSide(color: surfaceBorder, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(GameRadius.md),
          borderSide: const BorderSide(color: primary, width: 2.0),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(GameRadius.md),
          borderSide: const BorderSide(color: accentRuby, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(GameRadius.md),
          borderSide: const BorderSide(color: accentRuby, width: 2.0),
        ),
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        labelStyle: GameTextStyles.labelMd.copyWith(color: lightTextSecondary),
        hintStyle: GameTextStyles.pMd.copyWith(color: lightTextMuted),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceRaised,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        disabledColor: accentGoldLight,
        labelStyle: GameTextStyles.labelMd.copyWith(color: lightTextPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(GameRadius.pill),
          side: const BorderSide(color: surfaceBorder, width: 1.0),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: lightTextPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(GameRadius.lg),
        ),
        contentTextStyle: const TextStyle(
          fontFamily: GameTextStyles.bodyFamily,
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: SmoothPageTransitionsBuilder(),
          TargetPlatform.iOS: SmoothPageTransitionsBuilder(),
          TargetPlatform.windows: SmoothPageTransitionsBuilder(),
          TargetPlatform.macOS: SmoothPageTransitionsBuilder(),
          TargetPlatform.linux: SmoothPageTransitionsBuilder(),
        },
      ),
      useMaterial3: true,
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkBackground,
      primaryColor: primaryLight,
      fontFamily: GameTextStyles.bodyFamily,
      colorScheme: const ColorScheme.dark(
        primary: primaryLight,
        secondary: accentAmberTextDark,
        surface: darkSurfaceCard,
        error: accentRuby,
        onPrimary: Color(0xFF141110),
        onSecondary: Color(0xFF141110),
        onSurface: darkTextPrimary,
        onError: Colors.white,
      ),
      cardTheme: CardThemeData(
        color: darkSurfaceCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(GameRadius.lg),
          side: const BorderSide(color: darkSurfaceBorder, width: 1.5),
        ),
        margin: EdgeInsets.zero,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: darkTextPrimary),
        titleTextStyle: TextStyle(
          fontFamily: GameTextStyles.displayFamily,
          color: darkTextPrimary,
          fontSize: 24,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryLight,
          foregroundColor: const Color(0xFF141110),
          elevation: 0,
          minimumSize: const Size(44, 48),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(GameRadius.pill)),
          ),
          textStyle: const TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryLight,
          textStyle: const TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryLight,
          side: const BorderSide(color: primaryLight, width: 1.5),
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(GameRadius.pill),
          ),
          textStyle: const TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(GameRadius.md),
          borderSide: const BorderSide(color: darkSurfaceBorder, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(GameRadius.md),
          borderSide: const BorderSide(color: darkSurfaceBorder, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(GameRadius.md),
          borderSide: const BorderSide(color: primaryLight, width: 2.0),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(GameRadius.md),
          borderSide: const BorderSide(color: accentRuby, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(GameRadius.md),
          borderSide: const BorderSide(color: accentRuby, width: 2.0),
        ),
        filled: true,
        fillColor: darkSurfaceElevated,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        labelStyle: GameTextStyles.labelMd.copyWith(color: darkTextSecondary),
        hintStyle: GameTextStyles.pMd.copyWith(color: darkTextMuted),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: darkSurfaceElevated,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        disabledColor: accentAmberFillDark,
        labelStyle: GameTextStyles.labelMd.copyWith(color: darkTextPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(GameRadius.pill),
          side: const BorderSide(color: darkSurfaceBorder, width: 1.0),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: darkSurfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(GameRadius.lg),
        ),
        contentTextStyle: const TextStyle(
          fontFamily: GameTextStyles.bodyFamily,
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: darkTextPrimary,
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: SmoothPageTransitionsBuilder(),
          TargetPlatform.iOS: SmoothPageTransitionsBuilder(),
          TargetPlatform.windows: SmoothPageTransitionsBuilder(),
          TargetPlatform.macOS: SmoothPageTransitionsBuilder(),
          TargetPlatform.linux: SmoothPageTransitionsBuilder(),
        },
      ),
      useMaterial3: true,
    );
  }
}

/// Warm Woodland Tactile type scale.
/// Uses DM Sans for both Display and Body for clean, friendly, modern rounded geometric warmth.
/// Uses JetBrains Mono strictly for stats, XP, and streak counts.
class GameTextStyles {
  GameTextStyles._();

  static const String displayFamily = 'DMSans';
  static const String bodyFamily = 'DMSans';
  static const String monoFamily = 'JetBrains Mono';

  // ─── Display / Headlines (Clean modern geometric punch) ─────────────
  static const TextStyle h0 = TextStyle(
    fontFamily: displayFamily,
    fontSize: 34,
    fontWeight: FontWeight.w700,
    height: 1.15,
    letterSpacing: -0.6,
  );
  static const TextStyle h1 = TextStyle(
    fontFamily: displayFamily,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.4,
  );
  static const TextStyle h2 = TextStyle(
    fontFamily: displayFamily,
    fontSize: 21,
    fontWeight: FontWeight.w700,
    height: 1.3,
    letterSpacing: -0.3,
  );
  static const TextStyle h3 = TextStyle(
    fontFamily: displayFamily,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 1.35,
    letterSpacing: -0.2,
  );
  static const TextStyle h4 = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.4,
  );

  // ─── Body (DM Sans) ─────────────────────────────────────────────────
  static const TextStyle pLg = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 17,
    fontWeight: FontWeight.w400,
    height: 1.5,
  );
  static const TextStyle pMd = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.55,
  );
  static const TextStyle pSm = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.5,
  );
  static const TextStyle pXs = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 11,
    fontWeight: FontWeight.w400,
    height: 1.4,
  );

  // ─── Sub-body sizes (covering common raw literals 10-18px) ───────────
  static const TextStyle bodyXs = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 10,
    fontWeight: FontWeight.w400,
    height: 1.3,
  );
  static const TextStyle bodySm = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.4,
  );
  static const TextStyle bodyMd = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.5,
  );
  static const TextStyle bodyLg = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.5,
  );
  static const TextStyle bodyXl = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 18,
    fontWeight: FontWeight.w400,
    height: 1.5,
  );

  // ─── Labels (DM Sans) ───────────────────────────────────────────────
  static const TextStyle labelLg = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );
  static const TextStyle labelMd = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
  );
  static const TextStyle labelSm = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 11,
    fontWeight: FontWeight.w600,
  );
  static const TextStyle labelXs = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 9,
    fontWeight: FontWeight.w600,
  );

  // ─── Mono (streak numbers, XP counters) ─────────────────────────────
  static const TextStyle monoLg = TextStyle(
    fontFamily: monoFamily,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.0,
  );
  static const TextStyle monoMd = TextStyle(
    fontFamily: monoFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.0,
  );
  static const TextStyle monoSm = TextStyle(
    fontFamily: monoFamily,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.0,
  );
}

/// Corner-radius scale.
class GameRadius {
  GameRadius._();

  /// Small controls: checkboxes, tiny chips, compact pills.
  static const double sm = 8;

  /// Default controls: buttons, inputs, segmented controls.
  static const double md = 12;

  /// Cards and sheets.
  static const double lg = 16;

  /// Large panels and hero surfaces.
  static const double xl = 20;

  /// Modals and floating layers.
  static const double xxl = 28;

  /// Fully rounded - badges, avatars, pill buttons.
  static const double pill = 9999;

  /// Extra-small radius for tight spaces.
  static const double xs = 6;

  /// Medium-small radius for chips and quick controls.
  static const double mdSmall = 10;

  /// Large radius for cards and modals.
  static const double lgSmall = 14;

  /// Extra-large radius for major panels.
  static const double xxlSmall = 18;
}

/// Motion vocabulary.
class GameMotion {
  GameMotion._();

  // Durations
  static const Duration micro = Duration(milliseconds: 80);
  static const Duration quick = Duration(milliseconds: 150);
  static const Duration base = Duration(milliseconds: 200);
  static const Duration slow = Duration(milliseconds: 300);
  static const Duration deliberate = Duration(milliseconds: 500);

  // Curves
  static const Curve standard = Curves.easeOutCubic;
  static const Curve exit = Curves.easeInCubic;
  static const Curve overshoot = Curves.easeOutBack;
  static const Curve emphasized = Curves.elasticOut;
}

/// Ultra-smooth 60/120fps page transition builder with subtle slide and fade.
/// Wrapped with RepaintBoundary to eliminate frame drops and raster jank.
class SmoothPageTransitionsBuilder extends PageTransitionsBuilder {
  const SmoothPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curvedAnimation = CurvedAnimation(
      parent: animation,
      curve: GameMotion.standard,
      reverseCurve: GameMotion.exit,
    );
    final secondaryCurved = CurvedAnimation(
      parent: secondaryAnimation,
      curve: GameMotion.standard,
      reverseCurve: GameMotion.exit,
    );

    return RepaintBoundary(
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.08, 0.0),
          end: Offset.zero,
        ).animate(curvedAnimation),
        child: FadeTransition(
          opacity: Tween<double>(begin: 0.0, end: 1.0).animate(curvedAnimation),
          child: SlideTransition(
            position: Tween<Offset>(
              begin: Offset.zero,
              end: const Offset(-0.04, 0.0),
            ).animate(secondaryCurved),
            child: FadeTransition(
              opacity: Tween<double>(
                begin: 1.0,
                end: 0.85,
              ).animate(secondaryCurved),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
