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
  late final Animation<double> _badgeScaleAnim;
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
      curve: const Interval(0.0, 0.85, curve: Curves.easeOutCubic),
    );

    _badgeScaleAnim = Tween<double>(begin: 0.78, end: 1.0).animate(
      CurvedAnimation(
        parent: _animCtl,
        curve: const Interval(0.0, 0.65, curve: Curves.easeOutBack),
      ),
    );

    _textFadeAnim = CurvedAnimation(
      parent: _animCtl,
      curve: const Interval(0.32, 0.95, curve: Curves.easeOut),
    );

    _textSlideAnim = Tween<double>(begin: 16.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _animCtl,
        curve: const Interval(0.32, 0.95, curve: Curves.easeOutCubic),
      ),
    );

    _animCtl.forward();
    _scheduleNavigation();
  }

  void _scheduleNavigation() {
    if (!widget.autoNavigate) return;
    _navigationTimer = Timer(const Duration(milliseconds: 950), () {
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
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            );
            return FadeTransition(opacity: curved, child: child);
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
          // 1. Animated Sunlit / Starlit Sanctuary Horizon & Rolling Meadow Landscape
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

          // 2. Center Branding & Animated Sanctuary Sprout Emblem
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedBuilder(
                  animation: _animCtl,
                  builder: (context, _) {
                    final progress = reduceMotion ? 1.0 : _sproutAnim.value;
                    final scale = reduceMotion ? 1.0 : _badgeScaleAnim.value;
                    return Transform.scale(
                      scale: scale,
                      child: Container(
                        width: 118,
                        height: 118,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: (isDark
                                  ? const Color(0xFF241C19)
                                  : Colors.white)
                              .withValues(alpha: isDark ? 0.85 : 0.88),
                          border: Border.all(
                            color: (isDark
                                    ? GameTheme.primaryLight
                                    : GameTheme.primary)
                                .withValues(alpha: 0.28),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: (isDark
                                      ? GameTheme.primaryLight
                                      : GameTheme.primary)
                                  .withValues(alpha: isDark ? 0.18 : 0.14),
                              blurRadius: 28,
                              spreadRadius: 2,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: CustomPaint(
                          size: const Size(118, 118),
                          painter: _SanctuaryGrowingSproutPainter(
                            progress: progress,
                            isDark: isDark,
                          ),
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 18),

                // Brand Title, Subtitle & Animated Progress Pill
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
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.7,
                          color: isDark
                              ? GameTheme.darkTextPrimary
                              : GameTheme.lightTextPrimary,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Daily rituals, living sanctuary',
                        style: TextStyle(
                          fontFamily: GameTextStyles.bodyFamily,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.2,
                          color: isDark
                              ? GameTheme.darkTextSecondary
                              : GameTheme.lightTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 18),
                      // Subtle animated warm loading bar
                      AnimatedBuilder(
                        animation: _animCtl,
                        builder: (context, _) {
                          final fillW =
                              (reduceMotion ? 1.0 : _animCtl.value) * 48.0;
                          return Container(
                            width: 48,
                            height: 4,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF2C2522)
                                  : const Color(0xFFEAE3D9),
                              borderRadius:
                                  BorderRadius.circular(GameRadius.pill),
                            ),
                            alignment: Alignment.centerLeft,
                            child: Container(
                              width: fillW,
                              height: 4,
                              decoration: BoxDecoration(
                                color: isDark
                                    ? GameTheme.primaryLight
                                    : GameTheme.primary,
                                borderRadius:
                                    BorderRadius.circular(GameRadius.pill),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 56),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Paints the animated sunlit/starlit meadow horizon with parallax hills, drifting clouds, and a sanctuary cottage barn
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
    final p = progress.clamp(0.0, 1.0);

    // 1. Sky Gradient: Warm Oat Morning Glow / Deep Roasted Cacao Twilight
    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? const [
                Color(0xFF0F0D0C),
                Color(0xFF191412),
                Color(0xFF261D19),
                Color(0xFF31231E),
              ]
            : const [
                Color(0xFFFBF4ED),
                Color(0xFFF7E9DC),
                Color(0xFFF6E3CF),
                Color(0xFFFCE8CF),
              ],
        stops: const [0.0, 0.4, 0.75, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), skyPaint);

    // 2. Animated Rising Sun / Moon in top-right
    final celestialY = h * (0.27 - 0.06 * p);
    final celestialCenter = Offset(w * 0.78, celestialY);
    final haloRadius = 52.0 + 18.0 * p;
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          (isDark ? const Color(0xFFE87A54) : const Color(0xFFF5B041))
              .withValues(alpha: (isDark ? 0.26 : 0.38) * p),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(center: celestialCenter, radius: haloRadius),
      );
    canvas.drawCircle(celestialCenter, haloRadius, glowPaint);

    final celestialDisc = Paint()
      ..color = (isDark ? const Color(0xFFFDEBD0) : const Color(0xFFFFFBF4))
          .withValues(alpha: 0.4 + 0.55 * p)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(celestialCenter, 16 + 2 * p, celestialDisc);

    // Twinkling stars in dark mode
    if (isDark) {
      final starPaint = Paint()
        ..color = const Color(0xFFFDEBD0).withValues(alpha: 0.75 * p);
      const stars = [
        Offset(0.14, 0.12),
        Offset(0.28, 0.08),
        Offset(0.45, 0.14),
        Offset(0.64, 0.09),
        Offset(0.88, 0.13),
        Offset(0.22, 0.26),
      ];
      for (final s in stars) {
        canvas.drawCircle(Offset(w * s.dx, h * s.dy), 1.5, starPaint);
      }
    }

    // 3. Gently Drifting Clouds
    final cloudPaint = Paint()
      ..color = (isDark ? const Color(0xFF332620) : Colors.white)
          .withValues(alpha: (isDark ? 0.32 : 0.62) * p)
      ..style = PaintingStyle.fill;

    void drawCloud(double cx, double cy, double scale) {
      canvas.drawCircle(Offset(cx, cy), 14 * scale, cloudPaint);
      canvas.drawCircle(
          Offset(cx + 12 * scale, cy - 2 * scale), 18 * scale, cloudPaint);
      canvas.drawCircle(
          Offset(cx + 26 * scale, cy + 2 * scale), 13 * scale, cloudPaint);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - 4 * scale, cy + 2 * scale, 34 * scale, 12 * scale),
          Radius.circular(6 * scale),
        ),
        cloudPaint,
      );
    }

    drawCloud(w * 0.15 + 14 * p, h * 0.20, 0.9);
    drawCloud(w * 0.54 - 10 * p, h * 0.14, 0.75);

    // 4. Parallax Layer 1: Distant Mountain Silhouettes
    final mtnShift = (1.0 - p) * 22.0;
    final distMtnPaint = Paint()
      ..color = (isDark ? const Color(0xFF1F1714) : const Color(0xFFDCC2B2))
          .withValues(alpha: isDark ? 0.65 : 0.45)
      ..style = PaintingStyle.fill;
    final distMtnPath = Path()
      ..moveTo(0, h * 0.72 + mtnShift)
      ..quadraticBezierTo(
          w * 0.22, h * 0.65 + mtnShift, w * 0.48, h * 0.70 + mtnShift)
      ..quadraticBezierTo(
          w * 0.76, h * 0.64 + mtnShift, w, h * 0.69 + mtnShift)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(distMtnPath, distMtnPaint);

    // 5. Parallax Layer 2: Midground Meadow Ridge (Soft Sage / Moss)
    final ridgeShift = (1.0 - p) * 14.0;
    final distantRidgePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? const [Color(0xFF1F2B21), Color(0xFF151E17)]
            : const [Color(0xFF88B383), Color(0xFF6F9B73)],
      ).createShader(Rect.fromLTWH(0, h * 0.70, w, h * 0.30));

    final distantRidge = Path()
      ..moveTo(0, h * 0.78 + ridgeShift)
      ..quadraticBezierTo(
          w * 0.30, h * 0.72 + ridgeShift, w * 0.60, h * 0.76 + ridgeShift)
      ..quadraticBezierTo(
          w * 0.85, h * 0.78 + ridgeShift, w, h * 0.74 + ridgeShift)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(distantRidge, distantRidgePaint);

    // 6. Illustrated Sanctuary Cottage Barn on the hill
    final barnX = w * 0.75;
    final barnY = h * 0.74 + ridgeShift;

    // Barn Terracotta Main Body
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

    // Barn Roof (Gambrel Roof)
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

    // Warm Glowing Loft Window
    final loftWindowPaint = Paint()
      ..color = isDark
          ? const Color(0xFFF5B041).withValues(alpha: 0.90)
          : const Color(0xFFFFF3D6);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(barnX, barnY - 19), width: 6, height: 5),
        const Radius.circular(1.5),
      ),
      loftWindowPaint,
    );

    // Barn Door with white 'X' brace
    final doorPaint = Paint()
      ..color = isDark ? const Color(0xFF1C0D08) : const Color(0xFF6B2B15);
    canvas.drawRect(Rect.fromLTWH(barnX - 5, barnY - 2, 10, 10), doorPaint);

    final trimPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
        Offset(barnX - 5, barnY - 2), Offset(barnX + 5, barnY + 8), trimPaint);
    canvas.drawLine(
        Offset(barnX + 5, barnY - 2), Offset(barnX - 5, barnY + 8), trimPaint);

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
    canvas.drawArc(
      Rect.fromLTWH(barnX + 18, barnY - 23, 11, 10),
      math.pi,
      math.pi,
      true,
      roofPaint,
    );

    // Pine trees beside barn and left ridge
    final treePaint = Paint()
      ..color = isDark ? const Color(0xFF1B2E1E) : const Color(0xFF4E6E52)
      ..style = PaintingStyle.fill;
    void drawPine(double tx, double ty, double tw, double th) {
      final path = Path()
        ..moveTo(tx, ty - th)
        ..lineTo(tx + tw * 0.65, ty - th * 0.4)
        ..lineTo(tx + tw * 0.35, ty - th * 0.4)
        ..lineTo(tx + tw, ty)
        ..lineTo(tx - tw, ty)
        ..lineTo(tx - tw * 0.35, ty - th * 0.4)
        ..lineTo(tx - tw * 0.65, ty - th * 0.4)
        ..close();
      canvas.drawPath(path, treePaint);
    }

    drawPine(barnX - 25, barnY - 2, 7.5, 22);
    drawPine(w * 0.16, h * 0.76 + ridgeShift, 8.5, 25);
    drawPine(w * 0.23, h * 0.75 + ridgeShift, 6.5, 19);

    // 7. Foreground Rolling Sanctuary Dune
    final fgShift = (1.0 - p) * 8.0;
    final fgHillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? const [Color(0xFF2A1B15), Color(0xFF17100D)]
            : const [Color(0xFF6F9B73), Color(0xFF4E6E52)],
      ).createShader(Rect.fromLTWH(0, h * 0.79, w, h * 0.21));

    final fgHill = Path()
      ..moveTo(0, h * 0.83 + fgShift)
      ..quadraticBezierTo(
          w * 0.28, h * 0.79 + fgShift, w * 0.55, h * 0.82 + fgShift)
      ..quadraticBezierTo(
          w * 0.80, h * 0.85 + fgShift, w, h * 0.80 + fgShift)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(fgHill, fgHillPaint);
  }

  @override
  bool shouldRepaint(covariant _SanctuarySplashLandscapePainter oldDelegate) =>
      oldDelegate.isDark != isDark || oldDelegate.progress != progress;
}

/// Paints the animated seedling growing upward and unfurling botanical leaves with sparkles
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
    final groundY = h * 0.76;

    // 1. Soft Warm Glowing Mound at Ground
    final moundPaint = Paint()
      ..color = (isDark ? const Color(0xFF523225) : const Color(0xFF8C5338))
          .withValues(alpha: 0.90)
      ..style = PaintingStyle.fill;

    final moundWidth = 42.0 * progress.clamp(0.0, 1.0);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, groundY + 2),
        width: moundWidth,
        height: 11,
      ),
      moundPaint,
    );

    if (progress <= 0.05) return;

    // 2. Rising Botanical Stem
    final stemT = (progress / 0.58).clamp(0.0, 1.0);
    final stemHeight = 44.0 * stemT;
    final stemTop = groundY - stemHeight;

    final stemPaint = Paint()
      ..color = isDark ? const Color(0xFF6F9B73) : const Color(0xFF4E6E52)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round;

    final stemPath = Path()
      ..moveTo(cx, groundY)
      ..quadraticBezierTo(
        cx - 2.5 * math.sin(stemT * math.pi),
        groundY - stemHeight * 0.5,
        cx,
        stemTop,
      );
    canvas.drawPath(stemPath, stemPaint);

    // 3. Left Leaf Unfurling (Botanical Sage)
    if (progress > 0.30) {
      final leaf1T = ((progress - 0.30) / 0.38).clamp(0.0, 1.0);
      final scale1 = Curves.easeOutBack.transform(leaf1T);

      final leftLeafPaint = Paint()
        ..color = isDark ? const Color(0xFF6F9B73) : const Color(0xFF4E6E52)
        ..style = PaintingStyle.fill;

      canvas.save();
      final attachY = groundY - stemHeight * 0.72;
      canvas.translate(cx - 1, attachY);
      canvas.scale(scale1, scale1);

      final leftLeaf = Path()
        ..moveTo(0, 0)
        ..cubicTo(-15, -4, -24, -18, -15, -27)
        ..cubicTo(-4, -24, 0, -10, 0, 0)
        ..close();
      canvas.drawPath(leftLeaf, leftLeafPaint);
      canvas.restore();
    }

    // 4. Right Leaf Unfurling (Warm Honey Gold)
    if (progress > 0.42) {
      final leaf2T = ((progress - 0.42) / 0.38).clamp(0.0, 1.0);
      final scale2 = Curves.easeOutBack.transform(leaf2T);

      final rightLeafPaint = Paint()
        ..color = const Color(0xFFE5A93C)
        ..style = PaintingStyle.fill;

      canvas.save();
      final attachY = groundY - stemHeight * 0.88;
      canvas.translate(cx + 1, attachY);
      canvas.scale(scale2, scale2);

      final rightLeaf = Path()
        ..moveTo(0, 0)
        ..cubicTo(13, -4, 22, -16, 15, -25)
        ..cubicTo(4, -22, 0, -10, 0, 0)
        ..close();
      canvas.drawPath(rightLeaf, rightLeafPaint);
      canvas.restore();
    }

    // 5. Twinkling Habit Sparkle Stars at Top
    if (progress > 0.62) {
      final starT = ((progress - 0.62) / 0.38).clamp(0.0, 1.0);
      void drawSparkle(double sx, double sy, double maxR, Color col) {
        final sr = maxR * Curves.easeOutBack.transform(starT);
        final starPaint = Paint()
          ..color = col.withValues(alpha: starT)
          ..style = PaintingStyle.fill;
        final starPath = Path()
          ..moveTo(sx, sy - sr)
          ..quadraticBezierTo(sx, sy, sx + sr, sy)
          ..quadraticBezierTo(sx, sy, sx, sy + sr)
          ..quadraticBezierTo(sx, sy, sx - sr, sy)
          ..quadraticBezierTo(sx, sy, sx, sy - sr)
          ..close();
        canvas.drawPath(starPath, starPaint);
      }

      drawSparkle(
        cx + 20,
        stemTop - 10,
        5.5,
        isDark ? const Color(0xFFF5B851) : const Color(0xFFE87A54),
      );
      drawSparkle(
        cx - 21,
        stemTop - 4,
        4.0,
        const Color(0xFFE5A93C),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SanctuaryGrowingSproutPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.isDark != isDark;
}
