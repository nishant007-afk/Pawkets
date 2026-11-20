import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';
import '../../services/feedback_service.dart';

/// An organic, multi-layered CustomPainter burning flame with rising embers.
class BurningFlame extends StatefulWidget {
  final int streakDays;
  final double size;
  final bool showOuterGlow;

  const BurningFlame({
    super.key,
    required this.streakDays,
    this.size = 16,
    this.showOuterGlow = true,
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
      duration: const Duration(milliseconds: 1400),
    );
    if (widget.streakDays > 0) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(BurningFlame oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.streakDays > 0 && !_controller.isAnimating) {
      _controller.repeat();
    } else if (widget.streakDays == 0 && _controller.isAnimating) {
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
    if (widget.streakDays <= 0) {
      return Icon(
        Icons.local_fire_department_rounded,
        size: widget.size,
        color: GameTheme.textMutedOf(isDark),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: CustomPaint(
            painter: _OrganicFlamePainter(
              phase: _controller.value,
              showOuterGlow: widget.showOuterGlow,
            ),
          ),
        );
      },
    );
  }
}

class _OrganicFlamePainter extends CustomPainter {
  final double phase;
  final bool showOuterGlow;

  const _OrganicFlamePainter({
    required this.phase,
    required this.showOuterGlow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final t = phase * math.pi * 2;

    final sway1 = math.sin(t) * w * 0.055 + math.sin(t * 2.0 + 0.8) * w * 0.025;
    final sway2 = math.sin(t - 0.9) * w * 0.04;
    final stretch = 1.0 + math.sin(t * 2.0) * 0.045;

    if (showOuterGlow) {
      final glowCenter = Offset(w * 0.5, h * 0.58);
      canvas.drawCircle(
        glowCenter,
        w * 0.62,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFF7A1A).withValues(alpha: 0.28 + 0.08 * math.sin(t * 2)),
              const Color(0xFFFF7A1A).withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromCircle(center: glowCenter, radius: w * 0.62)),
      );
    }

    // Outer molten flame silhouette
    final tipY = h * (0.08 / stretch).clamp(0.04, 0.14);
    final outer = Path()
      ..moveTo(w * 0.50, h * 0.92)
      ..cubicTo(w * 0.16, h * 0.90, w * 0.12, h * 0.54, w * 0.34, h * 0.32)
      ..quadraticBezierTo(w * 0.42, h * 0.22, w * 0.50 + sway1, tipY)
      ..quadraticBezierTo(w * 0.62, h * 0.24, w * 0.68, h * 0.36)
      ..cubicTo(w * 0.88, h * 0.56, w * 0.84, h * 0.90, w * 0.50, h * 0.92)
      ..close();

    canvas.drawPath(
      outer,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFFB020),
            Color(0xFFF97316),
            Color(0xFFDC2626),
          ],
          stops: [0.0, 0.52, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // Inner bright golden tongue
    final inner = Path()
      ..moveTo(w * 0.50, h * 0.88)
      ..cubicTo(w * 0.31, h * 0.86, w * 0.30, h * 0.60, w * 0.43, h * 0.44)
      ..quadraticBezierTo(w * 0.49 + sway2, h * 0.30, w * 0.52 + sway2, h * 0.28)
      ..quadraticBezierTo(w * 0.60, h * 0.42, w * 0.62, h * 0.50)
      ..cubicTo(w * 0.71, h * 0.64, w * 0.69, h * 0.86, w * 0.50, h * 0.88)
      ..close();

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
        ).createShader(Rect.fromLTWH(0, h * 0.25, w, h * 0.65)),
    );

    // Subtle rising ember sparks (continuous wrap)
    for (int i = 0; i < 2; i++) {
      final p = (phase + i * 0.5) % 1.0;
      final ex = w * (i == 0 ? 0.36 : 0.64) + math.sin(p * math.pi * 2) * w * 0.06;
      final ey = h * (0.42 - p * 0.36);
      final alpha = (1.0 - p).clamp(0.0, 1.0) * 0.85;
      canvas.drawCircle(
        Offset(ex, ey),
        (w * 0.055 * (1.0 - p * 0.5)).clamp(0.8, 2.6),
        Paint()..color = const Color(0xFFFDE047).withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _OrganicFlamePainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.showOuterGlow != showOuterGlow;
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
