import 'package:flutter/material.dart';

class GameTheme {
  GameTheme._();

  // ─── Calm Botanical Sage & Mist Sanctuary Design System ─────────────
  // Grounded, serene, low-glare botanical sage-pine paired with misty parchment
  // in Light Mode and deep forest obsidian in Dark Mode. Zero harsh orange.

  // Light Surfaces ("Misty Parchment & Stone")
  static const Color canvas = Color(0xFFF5F6F2); // Calm misty parchment
  static const Color surface = Color(0xFFFFFFFF); // Crisp cloud card surface
  static const Color surfaceRaised = Color(0xFFECEFE8); // Soft sage-stone fill
  static const Color surfaceBorder = Color(
    0xFFE6EAE2,
  ); // Subtle botanical border
  static const Color surfaceBorderBottom = Color(
    0xFFCBD4C4,
  ); // Tactile 3D bottom lip
  static const Color surfaceBorderSubtle = Color(0xFFE6EAE2);

  // Dark Surfaces ("Deep Forest Obsidian & Moss Slate")
  static const Color darkBackground = Color(
    0xFF101412,
  ); // Calm deep forest obsidian
  static const Color darkSurface = Color(0xFF171C19); // Card / Surface Fill
  static const Color darkSurfaceCard = Color(0xFF171C19); // Card / Surface Fill
  static const Color darkSurfaceElevated = Color(
    0xFF202723,
  ); // Secondary surface / input fill
  static const Color darkSurfaceBorder = Color(0xFF232B26); // Card Border
  static const Color darkSurfaceBorderBottom = Color(
    0xFF0B0E0C,
  ); // Tactile bottom lip
  static const Color darkSurfaceBorderSubtle = Color(0xFF232B26);

  // Primary: Calm Botanical Sage-Pine (Light) / Soft Misty Sage (Dark)
  static const Color primary = Color(0xFF4A7C59); // Calm botanical sage-pine
  static const Color primaryBottom = Color(
    0xFF355D41,
  ); // 3px bottom lip in Light Mode
  static const Color primaryLight = Color(
    0xFF73A983,
  ); // Soft misty sage for dark mode
  static const Color darkPrimaryBottom = Color(
    0xFF528060,
  ); // 3px bottom lip in Dark Mode
  static const Color primaryDark = Color(0xFF355D41);
  static const Color primaryContainer = Color(
    0xFFE7F1EA,
  ); // Soft mist sage tint
  static const Color darkPrimaryContainer = Color(
    0xFF1B2A21,
  ); // Elevated moss tint

  // Selected Card Tokens
  static const Color selectedFillLight = Color(0xFFE7F1EA);
  static const Color selectedBorderLight = Color(0xFF4A7C59);
  static const Color selectedTitleLight = Color(0xFF1E2420);
  static const Color selectedSubtitleLight = Color(0xFF556058);

  static const Color selectedFillDark = Color(0xFF1D2D23);
  static const Color selectedBorderDark = Color(0xFF73A983);
  static const Color selectedTitleDark = Color(0xFFF1F4F0);
  static const Color selectedSubtitleDark = Color(0xFF9CA89F);

  // Accent: Muted Honey Ochre (for Streaks, XP, and Highlights)
  static const Color accentAmberFillLight = Color(0xFFFBF5E4);
  static const Color accentAmberBorderLight = Color(0xFFDFBE6F);
  static const Color accentAmberTextLight = Color(0xFF9A6B16);

  static const Color accentAmberFillDark = Color(0xFF262115);
  static const Color accentAmberBorderDark = Color(0xFF7A5E22);
  static const Color accentAmberTextDark = Color(0xFFE5BA5C);
  static const Color accentAmber = Color(0xFFD97706);

  static const Color accent = Color(0xFFC48B28);
  static const Color accentLight = Color(0xFFFBF5E4);
  static const Color accentDark = Color(0xFF9A6B16);
  static const Color accentGold = Color(0xFFC48B28);
  static const Color accentGoldLight = Color(0xFFFBF5E4);

  // Semantic Accents
  static const Color accentForest = Color(
    0xFF4A7C59,
  ); // Calm sage for completions
  static const Color accentForestDark = Color(
    0xFF73A983,
  ); // Soft sage for dark mode
  static const Color accentMint = Color(0xFF4A7C59); // Calm botanical mint
  static const Color accentCyan = Color(0xFF3B8EA5); // Calm mist teal
  static const Color accentRuby = Color(0xFFC95B5B); // Soft muted rose
  static const Color accentHeart = Color(0xFFD97378); // Soft rose coral

  // Semantic: Pet mood colors
  static const Color petHappy = Color(0xFF4A7C59);
  static const Color petNeutral = Color(0xFFC48B28);
  static const Color petSad = Color(0xFFC95B5B);

  // Text Tokens - Light Mode
  static const Color lightTextPrimary = Color(0xFF1E2420);
  static const Color lightTextSecondary = Color(0xFF556058);
  static const Color lightTextMuted = Color(0xFF7E8A81);

  // Text Tokens - Dark Mode
  static const Color darkTextPrimary = Color(0xFFF1F4F0);
  static const Color darkTextSecondary = Color(0xFF9CA89F);
  static const Color darkTextMuted = Color(0xFF6E7B72);

  // ─── Helpers for theme-aware colors ──────────────────────────────────
  static Color canvasOf(bool isDark) => isDark ? darkBackground : canvas;
  static Color textPrimaryOf(bool isDark) =>
      isDark ? darkTextPrimary : lightTextPrimary;
  static Color textSecondaryOf(bool isDark) =>
      isDark ? darkTextSecondary : lightTextSecondary;
  static Color textMutedOf(bool isDark) =>
      isDark ? darkTextMuted : lightTextMuted;
  static Color surfaceOf(bool isDark) => isDark ? darkSurfaceCard : surface;
  static Color surfaceElevatedOf(bool isDark) =>
      isDark ? darkSurfaceElevated : surfaceRaised;
  static Color borderOf(bool isDark) =>
      isDark ? darkSurfaceBorder : surfaceBorder;
  static Color borderBottomOf(bool isDark) =>
      isDark ? darkSurfaceBorderBottom : surfaceBorderBottom;
  static Color primaryOf(bool isDark) => isDark ? primaryLight : primary;
  static Color onPrimaryOf(bool isDark) =>
      isDark ? const Color(0xFF101412) : Colors.white;
  static Color primaryBottomOf(bool isDark) =>
      isDark ? darkPrimaryBottom : primaryBottom;
  static Color primarySurfaceOf(bool isDark) =>
      isDark ? darkPrimaryContainer : primaryContainer;
  static Color forestOf(bool isDark) =>
      isDark ? accentForestDark : accentForest;
  static Color xpTrackOf(bool isDark) =>
      isDark ? const Color(0xFF26302A) : const Color(0xFFDFE4DB);
  static Color disabledFillOf(bool isDark) =>
      isDark ? const Color(0xFF1D2420) : const Color(0xFFE3E7DF);

  // Completed Habit Row Tokens
  static Color completedRowFill(bool isDark) =>
      isDark ? const Color(0xFF19241D) : const Color(0xFFEDF4EE);
  static Color completedRowBorder(bool isDark) =>
      isDark ? const Color(0xFF2B3E31) : const Color(0xFFCDE0D1);

  static Color selectedCardFill(bool isDark) =>
      isDark ? selectedFillDark : selectedFillLight;
  static Color selectedCardBorder(bool isDark) =>
      isDark ? selectedBorderDark : selectedBorderLight;
  static Color selectedCardTitle(bool isDark) =>
      isDark ? selectedTitleDark : selectedTitleLight;
  static Color selectedCardSubtitle(bool isDark) =>
      isDark ? selectedSubtitleDark : selectedSubtitleLight;

  static Color amberFill(bool isDark) =>
      isDark ? accentAmberFillDark : accentAmberFillLight;
  static Color amberBorder(bool isDark) =>
      isDark ? accentAmberBorderDark : accentAmberBorderLight;
  static Color amberText(bool isDark) =>
      isDark ? accentAmberTextDark : accentAmberTextLight;

  /// Unified smooth page route with subtle slide + synchronized fade.
  /// Wrapped in RepaintBoundary for 60/120 FPS high-refresh rate fluidity.
  static PageRouteBuilder<T> smoothRoute<T>(Widget page) {
    return PageRouteBuilder<T>(
      settings: RouteSettings(name: page.runtimeType.toString()),
      transitionDuration: const Duration(milliseconds: 280),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        if (MediaQuery.of(context).disableAnimations) {
          return child;
        }
        final primaryCurved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        final secondaryCurved = CurvedAnimation(
          parent: secondaryAnimation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return RepaintBoundary(
          child: SlideTransition(
            position: Tween<Offset>(
              begin: Offset.zero,
              end: const Offset(-0.06, 0.0),
            ).animate(secondaryCurved),
            child: FadeTransition(
              opacity: primaryCurved,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.14, 0.0),
                  end: Offset.zero,
                ).animate(primaryCurved),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }

  /// Unified silky smooth modal dialog with subtle scale + cubic fade and RepaintBoundary.
  static Future<T?> showSmoothDialog<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    bool barrierDismissible = true,
    Color? barrierColor,
    String? barrierLabel,
  }) {
    return showGeneralDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierLabel: barrierLabel ?? 'Dismiss',
      barrierColor: barrierColor ?? Colors.black.withValues(alpha: 0.52),
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (ctx, anim1, anim2) => builder(ctx),
      transitionBuilder: (ctx, anim1, anim2, child) {
        if (MediaQuery.of(ctx).disableAnimations) {
          return child;
        }
        final curved = CurvedAnimation(
          parent: anim1,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return RepaintBoundary(
          child: FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
              child: child,
            ),
          ),
        );
      },
    );
  }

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
          disabledBackgroundColor: const Color(0xFFE3E7DF),
          disabledForegroundColor: lightTextMuted,
          elevation: 0,
          minimumSize: const Size(48, 48),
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
          // 48dp floor for every plain TextButton in the app; call sites
          // that genuinely need a compact inline link opt out explicitly.
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
          minimumSize: const Size(48, 48),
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
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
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
        onPrimary: Color(0xFF101412),
        onSecondary: Color(0xFF101412),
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
          foregroundColor: const Color(0xFF101412),
          disabledBackgroundColor: darkSurfaceElevated,
          disabledForegroundColor: darkTextMuted,
          elevation: 0,
          minimumSize: const Size(48, 48),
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
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
          minimumSize: const Size(48, 48),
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
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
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

  /// Bottom clearance needed so scroll content isn't hidden behind the
  /// floating dock (58dp bar + 6dp margin + safe-area inset), instead of
  /// every screen hardcoding its own guess (44–84dp) that breaks on
  /// 3-button-nav phones where the inset alone is ~48dp.
  static double navBarClearance(BuildContext context) =>
      MediaQuery.paddingOf(context).bottom + 70;
}

/// Calm Botanical Sage type scale.
class GameTextStyles {
  GameTextStyles._();

  // Fraunces is the bundled display serif; body copy stays on DMSans so
  // headings and text have real typographic contrast.
  static const String displayFamily = 'Fraunces';
  static const String bodyFamily = 'DMSans';
  static const String monoFamily = 'JetBrains Mono';

  static TextStyle monoNumber({
    double fontSize = 13,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
  }) => TextStyle(
    fontFamily: monoFamily,
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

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

class GameRadius {
  GameRadius._();

  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 28;
  static const double pill = 9999;
  static const double xs = 6;
  static const double mdSmall = 10;
  static const double lgSmall = 14;
  static const double xxlSmall = 18;
}

class GameMotion {
  GameMotion._();

  static const Duration micro = Duration(milliseconds: 80);
  static const Duration quick = Duration(milliseconds: 150);
  static const Duration base = Duration(milliseconds: 200);
  static const Duration slow = Duration(milliseconds: 300);
  static const Duration deliberate = Duration(milliseconds: 500);

  static const Curve standard = Curves.easeOutCubic;
  static const Curve exit = Curves.easeInCubic;
  static const Curve overshoot = Curves.easeOutBack;
  static const Curve emphasized = Curves.elasticOut;
}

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
          begin: const Offset(0.06, 0.0),
          end: Offset.zero,
        ).animate(curvedAnimation),
        child: FadeTransition(
          opacity: Tween<double>(begin: 0.0, end: 1.0).animate(curvedAnimation),
          child: SlideTransition(
            position: Tween<Offset>(
              begin: Offset.zero,
              end: const Offset(-0.03, 0.0),
            ).animate(secondaryCurved),
            child: FadeTransition(
              opacity: Tween<double>(
                begin: 1.0,
                end: 0.88,
              ).animate(secondaryCurved),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
