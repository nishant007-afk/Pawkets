import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/game_theme.dart';
import '../../providers/app_providers.dart';
import 'main_navigation_screen.dart';
import 'onboarding_flow.dart';

class SplashScreen extends ConsumerStatefulWidget {
  final bool autoNavigate;
  const SplashScreen({super.key, this.autoNavigate = true});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  Timer? _navigationTimer;
  late final AnimationController _animCtl;
  late final Animation<double> _sproutAnim;
  late final Animation<double> _textFadeAnim;
  late final Animation<double> _textSlideAnim;

  @override
  void initState() {
    super.initState();
    _animCtl = AnimationController(
      duration: const Duration(milliseconds: 950),
      vsync: this,
    );

    _sproutAnim = CurvedAnimation(
      parent: _animCtl,
      curve: const Interval(0.0, 0.75, curve: Curves.easeOutCubic),
    );

    _textFadeAnim = CurvedAnimation(
      parent: _animCtl,
      curve: const Interval(0.40, 0.95, curve: Curves.easeOut),
    );

    _textSlideAnim = Tween<double>(begin: 14.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _animCtl,
        curve: const Interval(0.40, 0.95, curve: Curves.easeOutCubic),
      ),
    );

    _animCtl.forward();
    _scheduleNavigation();
  }

  void _scheduleNavigation() {
    if (!widget.autoNavigate) return;
    _navigationTimer = Timer(const Duration(milliseconds: 1100), () {
      if (!mounted) return;

      final storage = ref.read(storageServiceProvider);
      final hasCompletedOnboarding = storage.loadHasSelectedStarterPet();

      final destination = !hasCompletedOnboarding
          ? const OnboardingFlow()
          : const MainNavigationScreen(initialIndex: 0);

      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 320),
          pageBuilder: (context, animation, secondaryAnimation) => destination,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      );
    });
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _animCtl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return Scaffold(
      backgroundColor: isDark ? GameTheme.darkBackground : GameTheme.canvas,
      body: Stack(
        children: [
          // 1. Serene Sanctuary Horizon & Rolling Meadow Landscape
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _animCtl,
              builder: (context, _) => CustomPaint(
                painter: _SanctuarySplashLandscapePainter(
                  isDark: isDark,
                  progress: reduceMotion ? 1.0 : _sproutAnim.value,
                ),
              ),
            ),
          ),

          // 2. Center Branding & Organic Growth Sprout
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Animated Growth Sprout
                AnimatedBuilder(
                  animation: _animCtl,
                  builder: (context, _) {
                    final progress = reduceMotion ? 1.0 : _sproutAnim.value;
                    return CustomPaint(
                      size: const Size(110, 110),
                      painter: _SanctuaryGrowingSproutPainter(
                        progress: progress,
                        isDark: isDark,
                      ),
                    );
                  },
                ),

                const SizedBox(height: 14),

                // Brand Title & Tagline
                AnimatedBuilder(
                  animation: _animCtl,
                  builder: (context, child) {
                    final opacity = reduceMotion ? 1.0 : _textFadeAnim.value;
                    final slide = reduceMotion ? 0.0 : _textSlideAnim.value;
                    return Transform.translate(
                      offset: Offset(0, slide),
                      child: Opacity(
                        opacity: opacity,
                        child: child,
                      ),
                    );
                  },
                  child: Column(
                    children: [
                      Text(
                        'Pawkets',
                        style: TextStyle(
                          fontFamily: GameTextStyles.displayFamily,
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                          color: isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Daily rituals, living sanctuary',
                        style: TextStyle(
                          fontFamily: GameTextStyles.bodyFamily,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.1,
                          color: isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 60),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Paints the warm sunlit meadow horizon with a cozy sanctuary barn cottage and pines
class _SanctuarySplashLandscapePainter extends CustomPainter {
  final bool isDark;
  final double progress;

  const _SanctuarySplashLandscapePainter({
    required this.isDark,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Sky Gradient: Warm Oat Morning Glow / Deep Roasted Cacao Twilight
    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? const [Color(0xFF0F0D0C), Color(0xFF191412), Color(0xFF261D19)]
            : const [Color(0xFFFBF4ED), Color(0xFFF7E9DC), Color(0xFFF5E4D3)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), skyPaint);

    // 2. Soft Ambient Sun / Moon Glow in top-right
    final celestialCenter = Offset(w * 0.78, h * 0.22);
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          (isDark ? const Color(0xFFE87A54) : const Color(0xFFF5B041))
              .withValues(alpha: isDark ? 0.22 : 0.35),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(center: celestialCenter, radius: 65),
      );
    canvas.drawCircle(celestialCenter, 65, glowPaint);

    final celestialDisc = Paint()
      ..color = (isDark ? const Color(0xFFFDEBD0) : const Color(0xFFFFF9F0))
          .withValues(alpha: 0.90)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(celestialCenter, 18, celestialDisc);

    // 3. Gentle Distant Cloud
    final cloudPaint = Paint()
      ..color = (isDark ? const Color(0xFF2B201B) : Colors.white)
          .withValues(alpha: isDark ? 0.30 : 0.55)
      ..style = PaintingStyle.fill;

    void drawCloud(double cx, double cy, double scale) {
      canvas.drawCircle(Offset(cx, cy), 14 * scale, cloudPaint);
      canvas.drawCircle(Offset(cx + 12 * scale, cy - 2 * scale), 18 * scale, cloudPaint);
      canvas.drawCircle(Offset(cx + 26 * scale, cy + 2 * scale), 13 * scale, cloudPaint);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - 4 * scale, cy + 2 * scale, 34 * scale, 12 * scale),
          Radius.circular(6 * scale),
        ),
        cloudPaint,
      );
    }

    drawCloud(w * 0.18, h * 0.20, 0.9);
    drawCloud(w * 0.52, h * 0.15, 0.75);

    // 4. Distant Meadow Ridge (Soft Sage / Moss)
    final distantRidgePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? const [Color(0xFF1E2A20), Color(0xFF151E17)]
            : const [Color(0xFF88B383), Color(0xFF6F9B73)],
      ).createShader(Rect.fromLTWH(0, h * 0.70, w, h * 0.30));

    final distantRidge = Path()
      ..moveTo(0, h * 0.78)
      ..quadraticBezierTo(w * 0.30, h * 0.73, w * 0.60, h * 0.76)
      ..quadraticBezierTo(w * 0.85, h * 0.78, w, h * 0.74)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(distantRidge, distantRidgePaint);

    // 5. Illustrated Sanctuary Cottage Barn on the hill (like the Farmly video)
    final barnX = w * 0.75;
    final barnY = h * 0.74;

    // Barn Red/Terracotta Main Body
    final barnBodyPaint = Paint()
      ..color = isDark ? const Color(0xFF421E14) : const Color(0xFFC85A32)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(barnX - 16, barnY - 14, 32, 22),
        const Radius.circular(2),
      ),
      barnBodyPaint,
    );

    // Barn Roof (Gambrel Roof with white trim)
    final roofPaint = Paint()
      ..color = isDark ? const Color(0xFF28130C) : const Color(0xFFA64420)
      ..style = PaintingStyle.fill;
    final roofPath = Path()
      ..moveTo(barnX - 19, barnY - 14)
      ..lineTo(barnX - 9, barnY - 26)
      ..lineTo(barnX + 9, barnY - 26)
      ..lineTo(barnX + 19, barnY - 14)
      ..close();
    canvas.drawPath(roofPath, roofPaint);

    // Barn Door with white 'X' brace
    final doorPaint = Paint()
      ..color = isDark ? const Color(0xFF1C0D08) : const Color(0xFF6B2B15);
    canvas.drawRect(Rect.fromLTWH(barnX - 5, barnY - 2, 10, 10), doorPaint);

    final trimPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(barnX - 5, barnY - 2), Offset(barnX + 5, barnY + 8), trimPaint);
    canvas.drawLine(Offset(barnX + 5, barnY - 2), Offset(barnX - 5, barnY + 8), trimPaint);

    // Silo next to Barn
    final siloPaint = Paint()
      ..color = isDark ? const Color(0xFF2D2420) : const Color(0xFFF3ECE3)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(barnX + 18, barnY - 18, 11, 26),
        const Radius.circular(2),
      ),
      siloPaint,
    );
    // Silo Dome
    canvas.drawArc(
      Rect.fromLTWH(barnX + 18, barnY - 23, 11, 10),
      math.pi,
      math.pi,
      true,
      roofPaint,
    );

    // Tiny pine beside barn
    final treePaint = Paint()
      ..color = isDark ? const Color(0xFF1B2E1E) : const Color(0xFF4E6E52)
      ..style = PaintingStyle.fill;
    final treePath = Path()
      ..moveTo(barnX - 25, barnY - 24)
      ..lineTo(barnX - 18, barnY - 4)
      ..lineTo(barnX - 32, barnY - 4)
      ..close();
    canvas.drawPath(treePath, treePaint);

    // 6. Foreground Rolling Terracotta Dune
    final fgHillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? const [Color(0xFF2A1B15), Color(0xFF17100D)]
            : const [Color(0xFF6F9B73), Color(0xFF4E6E52)],
      ).createShader(Rect.fromLTWH(0, h * 0.79, w, h * 0.21));

    final fgHill = Path()
      ..moveTo(0, h * 0.83)
      ..quadraticBezierTo(w * 0.28, h * 0.79, w * 0.55, h * 0.82)
      ..quadraticBezierTo(w * 0.80, h * 0.85, w, h * 0.80)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(fgHill, fgHillPaint);
  }

  @override
  bool shouldRepaint(covariant _SanctuarySplashLandscapePainter oldDelegate) =>
      oldDelegate.isDark != isDark || oldDelegate.progress != progress;
}

/// Paints the animated seedling growing upward and unfurling botanical leaves
class _SanctuaryGrowingSproutPainter extends CustomPainter {
  final double progress;
  final bool isDark;

  const _SanctuaryGrowingSproutPainter({
    required this.progress,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.50;
    final groundY = h * 0.82;

    // 1. Soft Warm Glowing Mound at Ground
    final moundPaint = Paint()
      ..color = (isDark ? const Color(0xFF42281E) : const Color(0xFF8C5338))
          .withValues(alpha: 0.85)
      ..style = PaintingStyle.fill;

    final moundWidth = 38.0 * progress.clamp(0.0, 1.0);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, groundY + 2),
        width: moundWidth,
        height: 10,
      ),
      moundPaint,
    );

    if (progress <= 0.05) return;

    // 2. Rising Botanical Stem
    // Stem shoots up from groundY to (groundY - 48)
    final stemT = (progress / 0.60).clamp(0.0, 1.0);
    final stemHeight = 44.0 * stemT;
    final stemTop = groundY - stemHeight;

    final stemPaint = Paint()
      ..color = const Color(0xFF4E6E52) // Olive Sage
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;

    final stemPath = Path();
    stemPath.moveTo(cx, groundY);
    // Subtle organic curve
    stemPath.quadraticBezierTo(
      cx - 2.5 * math.sin(stemT * math.pi),
      groundY - stemHeight * 0.5,
      cx,
      stemTop,
    );
    canvas.drawPath(stemPath, stemPaint);

    // 3. Left Leaf Unfurling (Botanical Sage)
    if (progress > 0.35) {
      final leaf1T = ((progress - 0.35) / 0.35).clamp(0.0, 1.0);
      final scale1 = Curves.easeOutBack.transform(leaf1T);

      final leftLeafPaint = Paint()
        ..color = const Color(0xFF4E6E52)
        ..style = PaintingStyle.fill;

      canvas.save();
      final attachY = groundY - stemHeight * 0.72;
      canvas.translate(cx - 1, attachY);
      canvas.scale(scale1, scale1);

      final leftLeaf = Path()
        ..moveTo(0, 0)
        ..cubicTo(-14, -4, -22, -18, -14, -26)
        ..cubicTo(-4, -24, 0, -10, 0, 0)
        ..close();
      canvas.drawPath(leftLeaf, leftLeafPaint);
      canvas.restore();
    }

    // 4. Right Leaf Unfurling (Warm Honey Gold)
    if (progress > 0.45) {
      final leaf2T = ((progress - 0.45) / 0.35).clamp(0.0, 1.0);
      final scale2 = Curves.easeOutBack.transform(leaf2T);

      final rightLeafPaint = Paint()
        ..color = const Color(0xFFDFA038) // Warm Honey Gold
        ..style = PaintingStyle.fill;

      canvas.save();
      final attachY = groundY - stemHeight * 0.88;
      canvas.translate(cx + 1, attachY);
      canvas.scale(scale2, scale2);

      final rightLeaf = Path()
        ..moveTo(0, 0)
        ..cubicTo(12, -4, 20, -16, 14, -24)
        ..cubicTo(4, -22, 0, -10, 0, 0)
        ..close();
      canvas.drawPath(rightLeaf, rightLeafPaint);
      canvas.restore();
    }

    // 5. Sparkle Habit Star at Top
    if (progress > 0.70) {
      final starT = ((progress - 0.70) / 0.30).clamp(0.0, 1.0);
      final starPaint = Paint()
        ..color = const Color(0xFFFDEBD0).withValues(alpha: starT)
        ..style = PaintingStyle.fill;

      final starPath = Path();
      final sx = cx + 18;
      final sy = stemTop - 10;
      final sr = 5.0 * starT;
      starPath.moveTo(sx, sy - sr);
      starPath.quadraticBezierTo(sx, sy, sx + sr, sy);
      starPath.quadraticBezierTo(sx, sy, sx, sy + sr);
      starPath.quadraticBezierTo(sx, sy, sx - sr, sy);
      starPath.quadraticBezierTo(sx, sy, sx, sy - sr);
      starPath.close();
      canvas.drawPath(starPath, starPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SanctuaryGrowingSproutPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.isDark != isDark;
}
