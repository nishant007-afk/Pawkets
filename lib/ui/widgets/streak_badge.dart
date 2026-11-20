import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';
import '../../services/feedback_service.dart';

/// Unified burning flame icon & animation used across the entire app.
class BurningFlame extends StatefulWidget {
  final int streakDays;
  final double size;
  final bool showOuterGlow;
  final bool animate;

  const BurningFlame({
    super.key,
    required this.streakDays,
    this.size = 16,
    this.showOuterGlow = true,
    this.animate = true,
  });

  @override
  State<BurningFlame> createState() => _BurningFlameState();
}

class _BurningFlameState extends State<BurningFlame>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    if (widget.streakDays > 0 && widget.animate) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(BurningFlame oldWidget) {
    super.didUpdateWidget(oldWidget);
    final shouldAnim = widget.streakDays > 0 && widget.animate;
    if (shouldAnim && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!shouldAnim && _controller.isAnimating) {
      _controller.stop();
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isLit = widget.streakDays > 0;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: CustomPaint(
            painter: _UnifiedFlamePainter(
              phase: isLit && widget.animate ? _controller.value : 0.0,
              isLit: isLit,
              mutedColor: GameTheme.textMutedOf(isDark),
              showOuterGlow: widget.showOuterGlow && isLit,
            ),
          ),
        );
      },
    );
  }
}

class _UnifiedFlamePainter extends CustomPainter {
  final double phase;
  final bool isLit;
  final Color mutedColor;
  final bool showOuterGlow;

  const _UnifiedFlamePainter({
    required this.phase,
    required this.isLit,
    required this.mutedColor,
    required this.showOuterGlow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final t = phase * math.pi * 2;
    final sway = isLit ? math.sin(t) * w * 0.045 : 0.0;
    final breathe = isLit ? math.sin(t * 2.0) * h * 0.025 : 0.0;

    if (showOuterGlow) {
      final glowCenter = Offset(w * 0.50, h * 0.60);
      canvas.drawCircle(
        glowCenter,
        w * 0.58,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFF8A1F).withValues(alpha: 0.25 + 0.06 * math.sin(t * 2)),
              const Color(0xFFFF8A1F).withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromCircle(center: glowCenter, radius: w * 0.58)),
      );
    }

    // Iconic 2-tongue curved flame silhouette (plump base + graceful main tongue + side lick)
    final outer = Path()
      ..moveTo(w * 0.50, h * 0.94)
      ..cubicTo(w * 0.18, h * 0.93, w * 0.14, h * 0.58, w * 0.30, h * 0.38)
      ..quadraticBezierTo(w * 0.34, h * 0.48, w * 0.39, h * 0.46)
      ..cubicTo(w * 0.38, h * 0.28, w * 0.47 + sway, h * 0.15 - breathe, w * 0.53 + sway, h * 0.07 - breathe)
      ..cubicTo(w * 0.62 + sway, h * 0.22 - breathe, w * 0.66, h * 0.34, w * 0.72, h * 0.42)
      ..cubicTo(w * 0.85, h * 0.58, w * 0.82, h * 0.93, w * 0.50, h * 0.94)
      ..close();

    final inner = Path()
      ..moveTo(w * 0.50, h * 0.89)
      ..cubicTo(w * 0.34, h * 0.88, w * 0.33, h * 0.64, w * 0.44, h * 0.49)
      ..quadraticBezierTo(w * 0.50 + sway * 0.6, h * 0.36, w * 0.52 + sway * 0.6, h * 0.35)
      ..quadraticBezierTo(w * 0.58, h * 0.47, w * 0.60, h * 0.53)
      ..cubicTo(w * 0.67, h * 0.66, w * 0.66, h * 0.88, w * 0.50, h * 0.89)
      ..close();

    if (!isLit) {
      final unlitFlame = Path.combine(PathOperation.difference, outer, inner);
      canvas.drawPath(unlitFlame, Paint()..color = mutedColor);
      return;
    }

    canvas.drawPath(
      outer,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFFD166),
            Color(0xFFFF7B00),
            Color(0xFFE63946),
          ],
          stops: [0.0, 0.55, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // Smooth inner golden-cream core

    canvas.drawPath(
      inner,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFFFBEB),
            Color(0xFFFDE047),
            Color(0xFFFB923C),
          ],
          stops: [0.0, 0.55, 1.0],
        ).createShader(Rect.fromLTWH(0, h * 0.32, w, h * 0.58)),
    );
  }

  @override
  bool shouldRepaint(covariant _UnifiedFlamePainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.isLit != isLit ||
      oldDelegate.mutedColor != mutedColor ||
      oldDelegate.showOuterGlow != showOuterGlow;
}

/// A tactile streak badge with real fire palette and live burning flame animation.
class DuoStreakFlameBadge extends StatefulWidget {
  final int streakDays;
  final int shields;
  final VoidCallback? onTap;

  const DuoStreakFlameBadge({
    super.key,
    required this.streakDays,
    this.shields = 0,
    this.onTap,
  });

  @override
  State<DuoStreakFlameBadge> createState() => _DuoStreakFlameBadgeState();
}

class _DuoStreakFlameBadgeState extends State<DuoStreakFlameBadge> {
  void _showStreakSheet(BuildContext context) {
    FeedbackService.lightTap();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = GameTheme.textPrimaryOf(isDark);
    final textSecondary = GameTheme.textSecondaryOf(isDark);
    final primaryCol = GameTheme.primaryOf(isDark);
    final onPrimaryCol = GameTheme.onPrimaryOf(isDark);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: GameTheme.surfaceOf(isDark),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(GameRadius.xxl),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white24 : Colors.black12,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  color: widget.streakDays > 0
                      ? (isDark
                          ? const Color(0xFF2A170A)
                          : const Color(0xFFFFF7ED))
                      : GameTheme.surfaceElevatedOf(isDark),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: widget.streakDays > 0
                        ? (isDark
                            ? const Color(0xFF7C2D12)
                            : const Color(0xFFFED7AA))
                        : GameTheme.borderOf(isDark),
                    width: 1.5,
                  ),
                  boxShadow: widget.streakDays > 0
                      ? [
                          BoxShadow(
                            color: const Color(0xFFFF5722)
                                .withValues(alpha: isDark ? 0.35 : 0.22),
                            blurRadius: 28,
                            spreadRadius: 3,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: BurningFlame(
                    streakDays: widget.streakDays,
                    size: 52,
                    showOuterGlow: true,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                '${widget.streakDays} Day Streak!',
                style: TextStyle(
                  fontFamily: GameTextStyles.displayFamily,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.streakDays > 0
                    ? 'You are on fire! Complete your daily habits today to keep your companion motivated and streak alive.'
                    : 'Complete your first habit today to light the streak flame!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: GameTextStyles.bodyFamily,
                  fontSize: 13.5,
                  height: 1.4,
                  color: textSecondary,
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: GameTheme.surfaceElevatedOf(isDark),
                  borderRadius: BorderRadius.circular(GameRadius.lg),
                  border: Border.all(
                    color: GameTheme.borderOf(isDark),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: (isDark
                                ? const Color(0xFF60A5FA)
                                : const Color(0xFF2563EB))
                            .withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.shield_rounded,
                        color: isDark
                            ? const Color(0xFF60A5FA)
                            : const Color(0xFF2563EB),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${widget.shields} Streak Shields Active',
                            style: TextStyle(
                              fontFamily: GameTextStyles.bodyFamily,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Protects your streak if you miss a day.',
                            style: TextStyle(
                              fontFamily: GameTextStyles.bodyFamily,
                              fontSize: 12,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryCol,
                    foregroundColor: onPrimaryCol,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(GameRadius.pill),
                    ),
                  ),
                  child: const Text(
                    'Keep Going',
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasStreak = widget.streakDays > 0;

    final pillBg = hasStreak
        ? (isDark ? const Color(0xFF2A170A) : const Color(0xFFFFF7ED))
        : GameTheme.surfaceElevatedOf(isDark);

    final borderColor = hasStreak
        ? (isDark
            ? const Color(0xFF7C2D12).withValues(alpha: 0.7)
            : const Color(0xFFFED7AA))
        : GameTheme.borderOf(isDark);

    final textPrimary = hasStreak
        ? (isDark ? const Color(0xFFFFB74D) : const Color(0xFFC2410C))
        : GameTheme.textMutedOf(isDark);

    return Semantics(
      label: '${widget.streakDays} day streak',
      button: true,
      child: GestureDetector(
        onTap: () {
          if (widget.onTap != null) {
            widget.onTap!();
          } else {
            _showStreakSheet(context);
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: pillBg,
            borderRadius: BorderRadius.circular(GameRadius.pill),
            border: Border.all(color: borderColor, width: 1.0),
            boxShadow: hasStreak
                ? [
                    BoxShadow(
                      color: const Color(0xFFEA580C)
                          .withValues(alpha: isDark ? 0.28 : 0.16),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              BurningFlame(
                streakDays: widget.streakDays,
                size: 16.5,
                showOuterGlow: hasStreak,
              ),
              const SizedBox(width: 5),
              Text(
                '${widget.streakDays}',
                style: TextStyle(
                  fontFamily: GameTextStyles.monoFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
              if (widget.shields > 0) ...[
                const SizedBox(width: 6),
                Container(
                  width: 1,
                  height: 10,
                  color: borderColor,
                ),
                const SizedBox(width: 5),
                Icon(
                  Icons.shield_rounded,
                  size: 13,
                  color: isDark
                      ? const Color(0xFF60A5FA)
                      : const Color(0xFF2563EB),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class StreakBadge extends StatelessWidget {
  final int streakDays;
  final int shields;

  const StreakBadge({super.key, required this.streakDays, this.shields = 0});

  @override
  Widget build(BuildContext context) {
    return DuoStreakFlameBadge(streakDays: streakDays, shields: shields);
  }
}
