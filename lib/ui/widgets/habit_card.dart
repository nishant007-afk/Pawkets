import 'package:flutter/material.dart';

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

class _HabitCardState extends State<HabitCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final habit = widget.habit;
    final isDone = widget.targetDate == null
        ? habit.isCompletedToday
        : habit.completedDates.contains(Habit.formatDate(widget.targetDate!));
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isEffectiveDone = isDone || widget.isFadingOut;

    final cardBg = isDark ? GameTheme.darkSurfaceCard : GameTheme.surface;
    final cardBorder = isDark
        ? (isEffectiveDone
            ? GameTheme.primaryLight.withValues(alpha: 0.25)
            : GameTheme.darkSurfaceBorder)
        : (isEffectiveDone
            ? GameTheme.primary.withValues(alpha: 0.35)
            : GameTheme.surfaceBorder);

    final textPrimary = isDark
        ? GameTheme.darkTextPrimary
        : GameTheme.lightTextPrimary;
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

    return Semantics(
      label: 'Habit: ${habit.title}',
      button: true,
      child: AnimatedScale(
        scale: _isPressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOutCubic,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(GameRadius.lg),
            border: Border.all(color: cardBorder, width: 1.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(GameRadius.lg),
            child: InkWell(
              borderRadius: BorderRadius.circular(GameRadius.lg),
              onTapDown: (_) => setState(() => _isPressed = true),
              onTapUp: (_) => setState(() => _isPressed = false),
              onTapCancel: () => setState(() => _isPressed = false),
              onTap: widget.onTapDetails ?? widget.onToggle,
              onLongPress: widget.onLongPress ?? widget.onQuickAction,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                child: Row(
                  children: [
                    // Left: 26x26 circular completion check
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        FeedbackService.habitCompleted();
                        widget.onToggle();
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutBack,
                        width: 26,
                        height: 26,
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
                          child: AnimatedScale(
                            scale: isEffectiveDone ? 1.0 : 0.0,
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOutBack,
                            child: const Icon(
                              Icons.check_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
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
                                  ? textMuted.withValues(alpha: 0.7)
                                  : textPrimary,
                              decoration: isEffectiveDone
                                  ? TextDecoration.lineThrough
                                  : null,
                              decorationColor: textMuted.withValues(alpha: 0.7),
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

                    // Right: Streak badge pill or XP
                    if (habit.currentStreak > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: GameTheme.accent.withValues(alpha: isDark ? 0.2 : 0.12),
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
                        constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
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
      ),
    );
  }
}
