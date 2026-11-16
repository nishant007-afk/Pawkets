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
      duration: const Duration(milliseconds: 1400),
      vsync: this,
    );

    _sproutAnim = CurvedAnimation(
      parent: _animCtl,
      curve: const Interval(0.0, 0.85, curve: Curves.easeOutCubic),
    );

    _badgeScaleAnim = Tween<double>(begin: 0.78, end: 1.0).animate(
      CurvedAnimation(
        parent: _animCtl,
        curve: const Interval(0.0, 0.60, curve: Curves.easeOutBack),
      ),
    );

    _textFadeAnim = CurvedAnimation(
      parent: _animCtl,
      curve: const Interval(0.28, 0.90, curve: Curves.easeOut),
    );

    _textSlideAnim = Tween<double>(begin: 16.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _animCtl,
        curve: const Interval(0.28, 0.90, curve: Curves.easeOutCubic),
      ),
    );

    _animCtl.forward();
    _scheduleNavigation();
  }

  void _scheduleNavigation() {
    if (!widget.autoNavigate) return;
    _navigationTimer = Timer(const Duration(milliseconds: 1450), () {
      if (!mounted) return;

      final storage = ref.read(storageServiceProvider);
      final hasCompletedOnboarding = storage.loadHasSelectedStarterPet();

      final destination = !hasCompletedOnboarding
          ? const OnboardingFlow()
          : const MainNavigationScreen(initialIndex: 0);

      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 300),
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
    final primaryCol = GameTheme.primaryOf(isDark);

    return Scaffold(
      backgroundColor: GameTheme.canvasOf(isDark),
      body: Stack(
        children: [
          // 1. Calm, ~20% Opacity Gamified Sanctuary Horizon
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
                                  ? const Color(0xFF171C19)
                                  : Colors.white)
                              .withValues(alpha: 0.90),
                          border: Border.all(
                            color: primaryCol.withValues(alpha: 0.28),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: primaryCol.withValues(
                                alpha: isDark ? 0.16 : 0.12,
                              ),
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

                // Brand Title, Subtitle & Wider Full-Filling Progress Bar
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
                          color: GameTheme.textPrimaryOf(isDark),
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
                          color: GameTheme.textSecondaryOf(isDark),
                        ),
                      ),
                      const SizedBox(height: 22),
                      // Wider, smooth progress bar filling to 100%
                      AnimatedBuilder(
                        animation: _animCtl,
                        builder: (context, _) {
                          const totalW = 128.0;
                          final fillW =
                              (reduceMotion ? 1.0 : _animCtl.value) * totalW;
                          return Container(
                            width: totalW,
                            height: 5,
                            decoration: BoxDecoration(
                              color: GameTheme.xpTrackOf(isDark),
                              borderRadius:
                                  BorderRadius.circular(GameRadius.pill),
                            ),
                            alignment: Alignment.centerLeft,
                            child: Container(
                              width: fillW,
                              height: 5,
                              decoration: BoxDecoration(
                                color: primaryCol,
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

                const SizedBox(height: 52),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Calm ~20% opacity gamified sanctuary landscape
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

    // 1. Calm Misty Sky Gradient
    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? const [
                Color(0xFF0E1210),
                Color(0xFF131916),
                Color(0xFF18201B),
              ]
            : const [
                Color(0xFFF5F6F2),
                Color(0xFFEEF2EB),
                Color(0xFFE7EDE3),
              ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), skyPaint);

    // 2. Soft Celestial Halo (~20% opacity)
    final celestialY = h * (0.26 - 0.05 * p);
    final celestialCenter = Offset(w * 0.78, celestialY);
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          (isDark ? const Color(0xFF73A983) : const Color(0xFF4A7C59))
              .withValues(alpha: 0.16 * p),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(center: celestialCenter, radius: 68),
      );
    canvas.drawCircle(celestialCenter, 68, glowPaint);

    final celestialDisc = Paint()
      ..color = (isDark ? const Color(0xFFD8E8DC) : Colors.white)
          .withValues(alpha: 0.35 * p);
    canvas.drawCircle(celestialCenter, 16, celestialDisc);

    // 3. Soft Drifting Clouds (~20% opacity)
    final cloudPaint = Paint()
      ..color = (isDark ? const Color(0xFF73A983) : const Color(0xFF4A7C59))
          .withValues(alpha: 0.12 * p);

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

    // 4. Parallax Layer 1: Distant Misty Hills (~18% opacity)
    final mtnShift = (1.0 - p) * 20.0;
    final distMtnPaint = Paint()
      ..color = (isDark ? const Color(0xFF73A983) : const Color(0xFF4A7C59))
          .withValues(alpha: 0.12);
    final distMtnPath = Path()
      ..moveTo(0, h * 0.72 + mtnShift)
      ..quadraticBezierTo(
          w * 0.24, h * 0.65 + mtnShift, w * 0.50, h * 0.70 + mtnShift)
      ..quadraticBezierTo(
          w * 0.76, h * 0.64 + mtnShift, w, h * 0.69 + mtnShift)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(distMtnPath, distMtnPaint);

    // 5. Parallax Layer 2: Midground Meadow Ridge (~20% opacity)
    final ridgeShift = (1.0 - p) * 12.0;
    final ridgePaint = Paint()
      ..color = (isDark ? const Color(0xFF73A983) : const Color(0xFF4A7C59))
          .withValues(alpha: 0.20);
    final distantRidge = Path()
      ..moveTo(0, h * 0.78 + ridgeShift)
      ..quadraticBezierTo(
          w * 0.30, h * 0.72 + ridgeShift, w * 0.60, h * 0.76 + ridgeShift)
      ..quadraticBezierTo(
          w * 0.85, h * 0.78 + ridgeShift, w, h * 0.74 + ridgeShift)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(distantRidge, ridgePaint);

    // Calm Pine Silhouettes (~22% opacity)
    final treePaint = Paint()
      ..color = (isDark ? const Color(0xFF73A983) : const Color(0xFF355D41))
          .withValues(alpha: 0.22);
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

    drawPine(w * 0.16, h * 0.76 + ridgeShift, 8.5, 25);
    drawPine(w * 0.23, h * 0.75 + ridgeShift, 6.5, 19);
    drawPine(w * 0.78, h * 0.75 + ridgeShift, 9.0, 26);
    drawPine(w * 0.85, h * 0.76 + ridgeShift, 7.0, 20);

    // 6. Foreground Rolling Sanctuary Dune (~24% opacity)
    final fgShift = (1.0 - p) * 6.0;
    final fgHillPaint = Paint()
      ..color = (isDark ? const Color(0xFF73A983) : const Color(0xFF4A7C59))
          .withValues(alpha: 0.24);
    final fgHill = Path()
      ..moveTo(0, h * 0.84 + fgShift)
      ..quadraticBezierTo(
          w * 0.28, h * 0.80 + fgShift, w * 0.55, h * 0.83 + fgShift)
      ..quadraticBezierTo(
          w * 0.80, h * 0.86 + fgShift, w, h * 0.81 + fgShift)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(fgHill, fgHillPaint);
  }

  @override
  bool shouldRepaint(covariant _SanctuarySplashLandscapePainter oldDelegate) =>
      oldDelegate.isDark != isDark || oldDelegate.progress != progress;
}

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

    final moundPaint = Paint()
      ..color = (isDark ? const Color(0xFF3E4E43) : const Color(0xFF738B7A))
          .withValues(alpha: 0.85)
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

    final stemT = (progress / 0.58).clamp(0.0, 1.0);
    final stemHeight = 44.0 * stemT;
    final stemTop = groundY - stemHeight;

    final stemPaint = Paint()
      ..color = GameTheme.primaryOf(isDark)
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

    if (progress > 0.30) {
      final leaf1T = ((progress - 0.30) / 0.38).clamp(0.0, 1.0);
      final scale1 = Curves.easeOutBack.transform(leaf1T);

      final leftLeafPaint = Paint()
        ..color = GameTheme.primaryOf(isDark)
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

    if (progress > 0.42) {
      final leaf2T = ((progress - 0.42) / 0.38).clamp(0.0, 1.0);
      final scale2 = Curves.easeOutBack.transform(leaf2T);

      final rightLeafPaint = Paint()
        ..color = GameTheme.amberText(isDark)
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

      drawSparkle(cx + 20, stemTop - 10, 5.5, GameTheme.primaryOf(isDark));
      drawSparkle(cx - 21, stemTop - 4, 4.0, GameTheme.amberText(isDark));
    }
  }

  @override
  bool shouldRepaint(covariant _SanctuaryGrowingSproutPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.isDark != isDark;
}
