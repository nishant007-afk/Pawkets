import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/habit.dart';
import '../../core/theme/game_theme.dart';
import '../../services/feedback_service.dart';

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
        tween: Tween<double>(begin: 0.8, end: 1.25)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.25, end: 1.0)
            .chain(CurveTween(curve: Curves.elasticOut)),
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
      _bounceController.forward(from: 0.0);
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
    final Color bottomLip;
    final Color titleColor;

    if (isEffectiveDone) {
      cardBg = isDark ? GameTheme.selectedFillDark : GameTheme.selectedFillLight;
      cardBorder = isDark ? GameTheme.selectedBorderDark : GameTheme.selectedBorderLight;
      bottomLip = isDark ? const Color(0xFF3B7A56) : const Color(0xFF1B4332);
      titleColor = isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary;
    } else {
      cardBg = isDark ? GameTheme.darkSurfaceCard : Colors.white;
      cardBorder = isDark ? GameTheme.darkSurfaceBorder : GameTheme.surfaceBorder;
      bottomLip = isDark ? GameTheme.darkSurfaceBorderBottom : GameTheme.surfaceBorderBottom;
      titleColor = isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary;
    }

    final textSecondary = isDark
        ? GameTheme.darkTextSecondary
        : GameTheme.lightTextSecondary;
    final textMuted = isDark
        ? GameTheme.darkTextMuted
        : GameTheme.lightTextMuted;

    // Subtitle indicates frequency or time note
    final subtitleText = habit.frequency == HabitFrequency.daily
        ? habit.timeOfDay.label
        : '${habit.frequency.displayName} · ${habit.timeOfDay.label}';

    final double translateY = _isPressed ? 2.5 : 0.0;
    final double currentBottomBorder = _isPressed ? 1.0 : (isEffectiveDone ? 3.0 : 3.5);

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
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 60),
            curve: Curves.easeOut,
            transform: Matrix4.translationValues(0.0, translateY, 0.0),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(GameRadius.lg),
              border: Border(
                top: BorderSide(color: cardBorder, width: isEffectiveDone ? 2.0 : 1.5),
                left: BorderSide(color: cardBorder, width: isEffectiveDone ? 2.0 : 1.5),
                right: BorderSide(color: cardBorder, width: isEffectiveDone ? 2.0 : 1.5),
                bottom: BorderSide(color: bottomLip, width: currentBottomBorder),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              child: Row(
                children: [
                  // Spring scale animated checkbox
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _handleToggle,
                    child: AnimatedBuilder(
                      animation: _bounceController,
                      builder: (context, child) {
                        final scale = _bounceController.isAnimating
                            ? _scaleAnimation.value
                            : (isEffectiveDone ? 1.0 : 0.85);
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
                              ? GameTheme.primary
                              : Colors.transparent,
                          border: Border.all(
                            color: isEffectiveDone
                                ? GameTheme.primary
                                : (isDark
                                    ? GameTheme.darkTextMuted.withValues(alpha: 0.5)
                                    : const Color(0xFFCBD5E1)),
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
                  const SizedBox(width: 14),

                  // Middle: Habit title & subtle subtitle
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
                            decorationColor: titleColor.withValues(alpha: 0.65),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Text(
                              subtitleText,
                              style: TextStyle(
                                fontFamily: GameTextStyles.bodyFamily,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: textSecondary,
                              ),
                            ),
                            if (habit.category != null) ...[
                              Text(
                                ' · ',
                                style: TextStyle(color: textMuted, fontSize: 12),
                              ),
                              Text(
                                habit.category!.name,
                                style: TextStyle(
                                  fontFamily: GameTextStyles.bodyFamily,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: textMuted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Floating XP animation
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
                                color: GameTheme.amberFill(widget.isDark),
                                borderRadius:
                                    BorderRadius.circular(GameRadius.pill),
                              ),
                              child: Text(
                                '+${habit.xpReward} XP',
                                style: const TextStyle(
                                  fontFamily: GameTextStyles.monoFamily,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF16241C),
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
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: GameTheme.accent
                            .withValues(alpha: isDark ? 0.2 : 0.12),
                        borderRadius: BorderRadius.circular(GameRadius.pill),
                        border: Border.all(
                          color: GameTheme.accent.withValues(alpha: 0.3),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.local_fire_department_rounded,
                            size: 14,
                            color: GameTheme.accent,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '${habit.currentStreak}',
                            style: const TextStyle(
                              fontFamily: GameTextStyles.monoFamily,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: GameTheme.accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (widget.onQuickAction != null) ...[
                    const SizedBox(width: 4),
                    IconButton(
                      icon: const Icon(Icons.more_vert_rounded, size: 18),
                      color: textMuted,
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 28, minHeight: 28),
                      tooltip: 'Quick adjust',
                      onPressed: widget.onQuickAction,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
