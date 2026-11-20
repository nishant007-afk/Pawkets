import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/game_theme.dart';
import '../widgets/pawkets_mascot.dart';
import '../widgets/sanctuary_scenery_painter.dart';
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
      duration: const Duration(milliseconds: 2700),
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

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 220), () {
        if (!mounted) return;
        _animCtl.forward();
        _scheduleNavigation();
      });
    });
  }

  void _scheduleNavigation() {
    if (!widget.autoNavigate) return;
    _navigationTimer = Timer(const Duration(milliseconds: 2800), () {
      if (!mounted) return;

      final storage = ref.read(storageServiceProvider);
      final hasCompletedOnboarding = storage.loadHasSelectedStarterPet();

      final destination = !hasCompletedOnboarding
          ? const OnboardingFlow()
          : const MainNavigationScreen(initialIndex: 0);

      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 450),
          pageBuilder: (context, animation, secondaryAnimation) => destination,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            );
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.0, 0.03),
                end: Offset.zero,
              ).animate(curved),
              child: FadeTransition(opacity: curved, child: child),
            );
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
                isComplex: true,
                willChange: true,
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
                        width: 128,
                        height: 128,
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
                        child: Center(
                          child: PawketsMascot(
                            size: 92,
                            mood: progress > 0.65
                                ? MascotMood.waving
                                : MascotMood.calm,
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
    SanctuarySceneryPainter.paintAtmosphere(
      canvas,
      size,
      isDark: isDark,
      phase: progress * 0.35,
      horizonBias: 0.68,
      reveal: progress,
    );
  }

  @override
  bool shouldRepaint(covariant _SanctuarySplashLandscapePainter old) =>
      old.isDark != isDark || old.progress != progress;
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

    final moundWidth = 18.0 + 26.0 * progress.clamp(0.0, 1.0);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, groundY + 2),
        width: moundWidth,
        height: 11,
      ),
      moundPaint,
    );

    if (progress <= 0.02) return;

    final stemT = (progress / 0.58).clamp(0.0, 1.0);
    final stemHeight = 50.0 * stemT;
    final stemTop = groundY - stemHeight;

    final stemPaint = Paint()
      ..color = GameTheme.primaryOf(isDark)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.6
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
