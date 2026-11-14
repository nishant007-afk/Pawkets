import 'package:flutter/material.dart';

class GameTheme {
  GameTheme._();

  // ─── Cozy Pop Aesthetic System ──────────────────────────────────
  // Vibrant, friendly, approachable & high-contrast.
  // Light: Clean warm pearl porcelain canvas, energetic emerald mint primary, sunny amber gold, soft coral hearts.
  // Dark: Rich deep obsidian midnight background, luminous emerald accents, high-contrast crisp text.

  // Light Surfaces
  static const Color canvas = Color(0xFFF8FAFC); // Slate 50: clean porcelain, warm, not dingy
  static const Color surface = Color(0xFFFFFFFF); // Pure white card surface
  static const Color surfaceRaised = Color(0xFFF1F5F9); // Slate 100: elevated card / pill background
  static const Color surfaceBorder = Color(0xFFE2E8F0); // Slate 200: clean subtle boundary
  static const Color surfaceBorderSubtle = Color(0xFFEDF2F7);

  // Dark Surfaces (Rich deep obsidian midnight, zero murky swamp tones)
  static const Color darkBackground = Color(0xFF0B0F19); // Deep midnight slate
  static const Color darkSurface = Color(0xFF111827); // Slate 900
  static const Color darkSurfaceCard = Color(0xFF1E293B); // Slate 800: distinct, elevated card
  static const Color darkSurfaceElevated = Color(0xFF334155); // Slate 700: modals & popovers
  static const Color darkSurfaceBorder = Color(0xFF334155); // Slate 700: high contrast border
  static const Color darkSurfaceBorderSubtle = Color(0xFF243046); // Slate 750

  // Primary: Fresh Vibrant Mint & Emerald
  static const Color primary = Color(0xFF10B981); // Emerald 500 (Vibrant, motivating, accessible)
  static const Color primaryLight = Color(0xFF34D399); // Mint 400 (Luminous on dark surfaces)
  static const Color primaryDark = Color(0xFF059669); // Emerald 600
  static const Color primaryContainer = Color(0xFFD1FAE5); // Emerald 100
  static const Color darkPrimaryContainer = Color(0xFF064E3B); // Dark mode container

  // Accent: Sunny Warm Honey Gold (for Streaks, XP, and Level Ups)
  static const Color accent = Color(0xFFF59E0B); // Amber 500
  static const Color accentLight = Color(0xFFFEF3C7); // Amber 100
  static const Color accentDark = Color(0xFFD97706); // Amber 600
  static const Color accentGold = Color(0xFFF59E0B);
  static const Color accentGoldLight = Color(0xFFFEF3C7);

  // Semantic & Mood Accents
  static const Color accentCyan = Color(0xFF06B6D4); // Cyan 500: Info, adventures, focus
  static const Color accentRuby = Color(0xFFF43F5E); // Rose 500: Alerts, warnings, missed habits
  static const Color accentHeart = Color(0xFFFB7185); // Rose 400: Pet affection & vitality

  // Semantic: Pet mood colors
  static const Color petHappy = Color(0xFF10B981); // Emerald
  static const Color petNeutral = Color(0xFFF59E0B); // Amber
  static const Color petSad = Color(0xFFF43F5E); // Rose

  // Text Tokens - Light Mode (High Contrast, Slate 900/600/400)
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF475569);
  static const Color lightTextMuted = Color(0xFF94A3B8);

  // Text Tokens - Dark Mode (Pristine, Slate 50/300/400)
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFFCBD5E1);
  static const Color darkTextMuted = Color(0xFF94A3B8);

  static ThemeData get lightTheme {
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: canvas,
      primaryColor: primary,
      fontFamily: GameTextStyles.bodyFamily,
      colorScheme: const ColorScheme.light(
        primary: primary,
        secondary: accent,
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
          borderRadius: BorderRadius.circular(GameRadius.xl),
          side: const BorderSide(color: surfaceBorder, width: 1.0),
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
          fontSize: 26,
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
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryDark,
          textStyle: const TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryDark,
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
          borderSide: const BorderSide(color: surfaceBorder, width: 1.0),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(GameRadius.md),
          borderSide: const BorderSide(color: surfaceBorder, width: 1.0),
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
          side: const BorderSide(color: surfaceBorder, width: 0.8),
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
        secondary: accentGold,
        surface: darkSurfaceCard,
        error: accentRuby,
        onPrimary: Color(0xFF0B0F19),
        onSecondary: Color(0xFF0B0F19),
        onSurface: darkTextPrimary,
        onError: Colors.white,
      ),
      cardTheme: CardThemeData(
        color: darkSurfaceCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(GameRadius.xl),
          side: const BorderSide(color: darkSurfaceBorder, width: 1.0),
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
          fontSize: 26,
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
            fontWeight: FontWeight.w600,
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
          borderSide: const BorderSide(color: darkSurfaceBorder, width: 1.0),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(GameRadius.md),
          borderSide: const BorderSide(color: darkSurfaceBorder, width: 1.0),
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
        fillColor: darkSurfaceCard,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        labelStyle: GameTextStyles.labelMd.copyWith(color: darkTextSecondary),
        hintStyle: GameTextStyles.pMd.copyWith(color: darkTextMuted),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: darkSurface,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        disabledColor: accentGoldLight,
        labelStyle: GameTextStyles.labelMd.copyWith(color: darkTextPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(GameRadius.pill),
          side: const BorderSide(color: darkSurfaceBorder, width: 0.8),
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

/// Cozy Pop type scale.
/// Uses DM Sans for both Display and Body to ensure a clean, friendly, modern rounded geometric feel.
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
