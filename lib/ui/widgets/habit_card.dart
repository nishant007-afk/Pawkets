import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/habit.dart';
import '../../core/theme/game_theme.dart';
import '../../services/feedback_service.dart';
import 'pawkets_icons.dart';
import 'streak_badge.dart';

class HabitCard extends StatefulWidget {
  final Habit habit;
  final VoidCallback onToggle;
  final VoidCallback? onDelete;
  final VoidCallback? onArchive;
  final VoidCallback? onTapDetails;
  final VoidCallback? onLongPress;
  final VoidCallback? onQuickAction;
  final DateTime? targetDate;
  final bool isFadingOut;

  const HabitCard({
    super.key,
    required this.habit,
    required this.onToggle,
    this.onDelete,
    this.onArchive,
    this.onTapDetails,
    this.onLongPress,
    this.onQuickAction,
    this.targetDate,
    this.isFadingOut = false,
  });

  @override
  State<HabitCard> createState() => _HabitCardState();
}

class _HabitCardState extends State<HabitCard>
    with SingleTickerProviderStateMixin {
  bool _isPressed = false;
  late final AnimationController _bounceController;
  late final Animation<double> _scaleAnimation;
  bool _showFloatingXp = false;

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.8,
          end: 1.25,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.25,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.elasticOut)),
        weight: 55,
      ),
    ]).animate(_bounceController);
  }

  @override
  void dispose() {
    _bounceController.dispose();
    super.dispose();
  }

  void _handleToggle() {
    final habit = widget.habit;
    final isDone = widget.targetDate == null
        ? habit.isCompletedToday
        : habit.completedDates.contains(Habit.formatDate(widget.targetDate!));
    if (!isDone) {
      if (!MediaQuery.disableAnimationsOf(context)) {
        _bounceController.forward(from: 0.0);
      }
      setState(() => _showFloatingXp = true);
      Future.delayed(const Duration(milliseconds: 900), () {
        if (mounted) setState(() => _showFloatingXp = false);
      });
    }
    FeedbackService.habitCompleted();
    widget.onToggle();
  }

  @override
  Widget build(BuildContext context) {
    final habit = widget.habit;
    final isDone = widget.targetDate == null
        ? habit.isCompletedToday
        : habit.completedDates.contains(Habit.formatDate(widget.targetDate!));
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isEffectiveDone = isDone || widget.isFadingOut;

    final Color cardBg;
    final Color cardBorder;
    final Color titleColor = GameTheme.textPrimaryOf(isDark);

    if (isEffectiveDone) {
      cardBg = GameTheme.completedRowFill(isDark);
      cardBorder = GameTheme.completedRowBorder(isDark);
    } else {
      cardBg = GameTheme.surfaceElevatedOf(isDark);
      cardBorder = GameTheme.borderOf(isDark);
    }

    final textSecondary = GameTheme.textSecondaryOf(isDark);
    final textMuted = GameTheme.textMutedOf(isDark);
    final checkColor = GameTheme.forestOf(isDark);

    final subtitleText = habit.frequency == HabitFrequency.daily
        ? habit.timeOfDay.label
        : '${habit.frequency.displayName} · ${habit.timeOfDay.label}';

    return Semantics(
      label: 'Habit: ${habit.title}',
      button: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: GestureDetector(
          onTapDown: (_) {
            HapticFeedback.lightImpact();
            setState(() => _isPressed = true);
          },
          onTapUp: (_) => setState(() => _isPressed = false),
          onTapCancel: () => setState(() => _isPressed = false),
          onTap: widget.onTapDetails ?? _handleToggle,
          onLongPress: widget.onLongPress ?? widget.onQuickAction,
          child: AnimatedScale(
            scale: _isPressed ? 0.985 : 1.0,
            duration: const Duration(milliseconds: 80),
            curve: Curves.easeOutCubic,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(GameRadius.lg),
                border: Border.all(color: cardBorder, width: 1.0),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 13,
                  horizontal: 15,
                ),
                child: Row(
                  children: [
                    // Spring scale animated checkbox. The visual circle
                    // stays 28dp, but the hit area is a full 48dp square
                    // centered on it (the gap after it shrinks to keep
                    // the title column from losing width).
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _handleToggle,
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: Center(
                          child: AnimatedBuilder(
                            animation: _bounceController,
                            builder: (context, child) {
                              final scale = _bounceController.isAnimating
                                  ? _scaleAnimation.value
                                  : (isEffectiveDone ? 1.0 : 0.88);
                              return Transform.scale(
                                scale: scale,
                                child: child,
                              );
                            },
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isEffectiveDone
                                    ? checkColor
                                    : Colors.transparent,
                                border: Border.all(
                                  color: isEffectiveDone
                                      ? checkColor
                                      : textMuted.withValues(alpha: 0.55),
                                  width: 2.0,
                                ),
                              ),
                              child: Center(
                                child: isEffectiveDone
                                    ? const Icon(
                                        Icons.check_rounded,
                                        size: 18,
                                        color: Colors.white,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),

                    // Middle: Habit title & metadata subtitle
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            habit.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: GameTextStyles.bodyFamily,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: isEffectiveDone
                                  ? titleColor.withValues(alpha: 0.65)
                                  : titleColor,
                              decoration: isEffectiveDone
                                  ? TextDecoration.lineThrough
                                  : null,
                              decorationColor: titleColor.withValues(
                                alpha: 0.65,
                              ),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  '$subtitleText · ${habit.category.name}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: GameTextStyles.bodyFamily,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    color: textSecondary,
                                  ),
                                ),
                              ),
                              Flexible(
                                child: Text(
                                ' · +${habit.xpReward} XP',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: GameTextStyles.bodyFamily,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: GameTheme.amberText(isDark),
                                ),
                                ),
                              ),
                            ],
                          ),
                          if (!isEffectiveDone && habit.currentStreak >= 2) ...[
                            const SizedBox(height: 3),
                            Text(
                              'Keep your ${habit.currentStreak}-day streak going',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: GameTextStyles.bodyFamily,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: GameTheme.amberText(isDark),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    // Floating XP animation or Streak Badge
                    if (_showFloatingXp)
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0.0, end: 1.0),
                        duration: const Duration(milliseconds: 700),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, child) {
                          return Transform.translate(
                            offset: Offset(0, -18 * value),
                            child: Opacity(
                              opacity: (1.0 - value).clamp(0.0, 1.0),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: GameTheme.amberFill(isDark),
                                  borderRadius: BorderRadius.circular(
                                    GameRadius.pill,
                                  ),
                                  border: Border.all(
                                    color: GameTheme.amberBorder(isDark)
                                        .withValues(alpha: 0.5),
                                    width: 0.8,
                                  ),
                                ),
                                child: Text(
                                  '+${habit.xpReward} XP',
                                  style: TextStyle(
                                    fontFamily: GameTextStyles.monoFamily,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: GameTheme.amberText(isDark),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      )
                    else if (habit.currentStreak > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3.5,
                        ),
                        decoration: BoxDecoration(
                          color: GameTheme.amberFill(isDark),
                          borderRadius: BorderRadius.circular(GameRadius.pill),
                          border: Border.all(
                            color: GameTheme.amberBorder(isDark)
                                .withValues(alpha: 0.45),
                            width: 0.8,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            BurningFlame(
                              streakDays: habit.currentStreak,
                              size: 13.5,
                              showOuterGlow: false,
                              animate: false,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              '${habit.currentStreak}',
                              style: TextStyle(
                                fontFamily: GameTextStyles.monoFamily,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? const Color(0xFFFFB74D)
                                    : const Color(0xFFC2410C),
                              ),
                            ),
                          ],
                        ),
                      ),

                    if (widget.onQuickAction != null) ...[
                      const SizedBox(width: 4),
                      IconButton(
                        icon: PawketsIcon(
                          type: PawketsIconType.edit,
                          size: 18,
                          color: textSecondary.withValues(alpha: 0.65),
                        ),
                        color: textSecondary.withValues(alpha: 0.65),
                        padding: const EdgeInsets.all(10),
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        tooltip: 'Quick adjust',
                        onPressed: () {
                          FeedbackService.lightTap();
                          widget.onQuickAction!();
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
