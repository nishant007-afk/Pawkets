import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';
import '../../services/feedback_service.dart';

/// An organic burning flame widget with authentic fire gradient and animated flicker.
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
      duration: const Duration(milliseconds: 700),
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
    final isLit = widget.streakDays > 0;

    if (!isLit) {
      return Icon(
        Icons.local_fire_department_rounded,
        size: widget.size,
        color: GameTheme.textMutedOf(isDark),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final val = _controller.value;
        // Compound realistic flame flicker harmonics (micro-licks and rapid height fluctuations)
        final flicker = 0.50 * math.sin(val * 2 * math.pi) +
            0.30 * math.sin(val * 6 * math.pi) +
            0.20 * math.cos(val * 10 * math.pi);
        // Normalized 0.0 to 1.0 (smoothly continuous at loop wrap)
        final norm = (flicker + 1.0) / 2.0;

        // Rapid vertical licking stretch: 0.90 to 1.10
        final flameScaleY = 0.90 + (0.20 * norm);
        // Anti-phase horizontal pinching (fire narrows as tongues flare upward): 1.04 to 0.95
        final flameScaleX = 1.04 - (0.09 * norm);

        // Two-layered flame: incandescent golden-white core underneath shining through the cutout,
        // and molten red-orange fire on top!
        Widget flameContent = SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Incandescent inner core dancing vertically with the heat
              Positioned(
                bottom: widget.size * (0.08 + (0.06 * norm)),
                child: Container(
                  width: widget.size * (0.34 + (0.04 * norm)),
                  height: widget.size * (0.46 + (0.08 * norm)),
                  decoration: BoxDecoration(
                    gradient: const RadialGradient(
                      colors: [
                        Color(0xFFFFFFFF), // White-hot core
                        Color(0xFFFFEA00), // Brilliant yellow
                        Color(0xFFFF9100), // Fire amber
                      ],
                      stops: [0.0, 0.40, 1.0],
                    ),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(widget.size * 0.18),
                      bottom: Radius.circular(widget.size * 0.22),
                    ),
                  ),
                ),
              ),
              // Molten fiery outer flame
              ShaderMask(
                blendMode: BlendMode.srcIn,
                shaderCallback: (bounds) {
                  return const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFFFF9100), // Fire amber-orange crest
                      Color(0xFFFF3D00), // Radiant flame
                      Color(0xFFC62828), // Deep ember crimson base
                    ],
                    stops: [0.0, 0.50, 1.0],
                  ).createShader(bounds);
                },
                child: Icon(
                  Icons.local_fire_department_rounded,
                  size: widget.size,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        );

        return Transform(
          transform: Matrix4.identity()
            ..scale(flameScaleX, flameScaleY),
          alignment: Alignment.bottomCenter,
          child: widget.showOuterGlow
              ? DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFF5722).withValues(
                          alpha: 0.16 + (0.22 * norm),
                        ),
                        blurRadius: 6.0 + (7.0 * norm),
                        spreadRadius: 0.5 + (2.0 * norm),
                      ),
                    ],
                  ),
                  child: flameContent,
                )
              : flameContent,
        );
      },
    );
  }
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
