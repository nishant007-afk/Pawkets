import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';
import '../../services/feedback_service.dart';

/// A pulsating, tactile streak badge inspired by Duolingo's iconic flame.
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

class _DuoStreakFlameBadgeState extends State<DuoStreakFlameBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animCtl;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _animCtl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _scaleAnim = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _animCtl, curve: Curves.easeInOut),
    );

    if (widget.streakDays > 0) {
      _animCtl.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(DuoStreakFlameBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.streakDays > 0 && !_animCtl.isAnimating) {
      _animCtl.repeat(reverse: true);
    } else if (widget.streakDays == 0 && _animCtl.isAnimating) {
      _animCtl.stop();
      _animCtl.reset();
    }
  }

  @override
  void dispose() {
    _animCtl.dispose();
    super.dispose();
  }

  void _showStreakSheet(BuildContext context) {
    FeedbackService.lightTap();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary;
    final textSecondary =
        isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? GameTheme.darkSurfaceCard : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(GameRadius.xxl)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFF97316), Color(0xFFEA580C)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFEA580C).withValues(alpha: 0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.local_fire_department_rounded,
                  size: 42,
                  color: Colors.white,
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
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: isDark
                      ? GameTheme.darkSurfaceElevated
                      : GameTheme.surfaceRaised,
                  borderRadius: BorderRadius.circular(GameRadius.lg),
                  border: Border.all(
                    color: isDark
                        ? GameTheme.darkSurfaceBorder
                        : GameTheme.surfaceBorder,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: GameTheme.primary.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.shield_rounded,
                        color: GameTheme.primary,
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
                    backgroundColor: GameTheme.primary,
                    foregroundColor: Colors.white,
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

    final flameColor = hasStreak
        ? const Color(0xFFF97316)
        : (isDark ? Colors.white38 : const Color(0xFF94A3B8));

    final pillBg = hasStreak
        ? (isDark
            ? const Color(0xFFEA580C).withValues(alpha: 0.22)
            : const Color(0xFFFFF7ED))
        : (isDark ? Colors.white10 : const Color(0xFFF1F5F9));

    final borderColor = hasStreak
        ? const Color(0xFFF97316).withValues(alpha: 0.45)
        : (isDark ? Colors.white12 : const Color(0xFFE2E8F0));

    final textPrimary = hasStreak
        ? (isDark ? const Color(0xFFFDBA74) : const Color(0xFFC2410C))
        : (isDark ? GameTheme.darkTextMuted : GameTheme.lightTextMuted);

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
                      color: const Color(0xFFF97316).withValues(alpha: 0.18),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ScaleTransition(
                scale: hasStreak
                    ? _scaleAnim
                    : const AlwaysStoppedAnimation(1.0),
                child: Icon(
                  Icons.local_fire_department_rounded,
                  size: 16,
                  color: flameColor,
                ),
              ),
              const SizedBox(width: 4),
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
                const Icon(
                  Icons.shield_rounded,
                  size: 13,
                  color: GameTheme.primary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// Keep StreakBadge as a compatibility wrapper
class StreakBadge extends StatelessWidget {
  final int streakDays;
  final int shields;

  const StreakBadge({super.key, required this.streakDays, this.shields = 0});

  @override
  Widget build(BuildContext context) {
    return DuoStreakFlameBadge(streakDays: streakDays, shields: shields);
  }
}
