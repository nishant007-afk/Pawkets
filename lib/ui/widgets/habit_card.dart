import 'package:flutter/material.dart';

import '../../models/habit.dart';
import '../../core/theme/game_theme.dart';
import '../../core/constants/game_constants.dart';

String _getDifficultyLabel(int xp) {
  if (xp <= GameConstants.xpEasy) return 'Easy';
  if (xp <= GameConstants.xpMedium) return 'Medium';
  return 'Hard';
}

class HabitCard extends StatefulWidget {
  final Habit habit;
  final VoidCallback onToggle;
  final VoidCallback? onDelete;
  final VoidCallback? onArchive;
  final VoidCallback? onEdit;
  final bool isFadingOut;
  final DateTime? viewDate;
  final bool canToggle;

  const HabitCard({
    super.key,
    required this.habit,
    required this.onToggle,
    this.onDelete,
    this.onArchive,
    this.onEdit,
    this.isFadingOut = false,
    this.viewDate,
    this.canToggle = true,
  });

  @override
  State<HabitCard> createState() => _HabitCardState();
}

class _HabitCardState extends State<HabitCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final habit = widget.habit;
    final viewDate = widget.viewDate ?? DateTime.now();
    final isDone = habit.isCompletedOnDate(viewDate);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isEffectiveDone = isDone || widget.isFadingOut;

    final baseBg = isDark
        ? (isEffectiveDone
              ? GameTheme.darkSurface.withValues(alpha: 0.35)
              : GameTheme.darkSurfaceCard)
        : (isEffectiveDone ? const Color(0xFFF1F5F9) : Colors.white);

    final borderColor = isDark
        ? (isEffectiveDone
              ? Colors.transparent
              : GameTheme.darkSurfaceBorderSubtle)
        : (isEffectiveDone ? Colors.transparent : GameTheme.lightSurfaceBorder);

    final textPrimary = isDark
        ? GameTheme.darkTextPrimary
        : GameTheme.lightTextPrimary;
    final textSecondary = isDark
        ? GameTheme.darkTextSecondary
        : GameTheme.lightTextSecondary;

    return RepaintBoundary(
      child: AnimatedScale(
        scale: _isPressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeInOut,
          opacity: widget.isFadingOut
              ? 0.35
              : (!widget.canToggle
                    ? (isDone ? 0.75 : 0.9)
                    : (isDone ? 0.65 : 1.0)),
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: baseBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor, width: 1.0),
              boxShadow: isDark || isEffectiveDone
                  ? null
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTapDown: widget.canToggle
                    ? (_) => setState(() => _isPressed = true)
                    : null,
                onTapUp: widget.canToggle
                    ? (_) => setState(() => _isPressed = false)
                    : null,
                onTapCancel: widget.canToggle
                    ? () => setState(() => _isPressed = false)
                    : null,
                onTap: widget.canToggle ? widget.onToggle : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      // Tactile 3D Checkbox
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: isEffectiveDone
                              ? GameTheme.accentEmerald
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isEffectiveDone
                                ? GameTheme.accentEmerald
                                : GameTheme.darkSurfaceBorder,
                            width: 1.8,
                          ),
                          boxShadow: isEffectiveDone
                              ? [
                                  BoxShadow(
                                    color: GameTheme.accentEmerald.withValues(
                                      alpha: 0.35,
                                    ),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: Center(
                          child: isEffectiveDone
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 17,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Quest Title & Meta Row
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              habit.title,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                                color: isEffectiveDone
                                    ? GameTheme.textMuted
                                    : textPrimary,
                                decoration: isEffectiveDone
                                    ? TextDecoration.lineThrough
                                    : null,
                                decorationColor: GameTheme.textMuted,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                // Category Tag
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: habit.category.color.withValues(
                                      alpha: 0.14,
                                    ),
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    habit.category.name.toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: habit.category.color,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),

                                // Difficulty Label
                                Text(
                                  _getDifficultyLabel(habit.xpReward),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: textSecondary,
                                  ),
                                ),
                                const SizedBox(width: 6),

                                // Streak Flame
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.local_fire_department_rounded,
                                      size: 13,
                                      color: habit.currentStreak > 0
                                          ? GameTheme.accentRuby
                                          : GameTheme.textMuted,
                                    ),
                                    const SizedBox(width: 2),
                                    Text(
                                      '${habit.currentStreak}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: habit.currentStreak > 0
                                            ? GameTheme.accentRuby
                                            : GameTheme.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // XP Reward Badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isDone
                              ? GameTheme.accentEmerald.withValues(alpha: 0.10)
                              : GameTheme.primary.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isDone
                                ? GameTheme.accentEmerald.withValues(alpha: 0.3)
                                : GameTheme.primary.withValues(alpha: 0.3),
                            width: 1.0,
                          ),
                        ),
                        child: Text(
                          '+${habit.xpReward} XP',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: isDone
                                ? GameTheme.accentEmerald
                                : (isDark
                                      ? GameTheme.primaryLight
                                      : GameTheme.primary),
                          ),
                        ),
                      ),

                      if (widget.onEdit != null) ...[
                        const SizedBox(width: 4),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          tooltip: 'Edit habit',
                          color: GameTheme.textMuted,
                          onPressed: widget.onEdit,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 36,
                            minHeight: 36,
                          ),
                        ),
                      ],

                      if (widget.onArchive != null) ...[
                        const SizedBox(width: 4),
                        IconButton(
                          icon: Icon(
                            habit.isArchived
                                ? Icons.unarchive_outlined
                                : Icons.archive_outlined,
                            size: 16,
                          ),
                          tooltip: habit.isArchived
                              ? 'Unarchive habit'
                              : 'Archive habit',
                          color: GameTheme.textMuted,
                          onPressed: widget.onArchive,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 36,
                            minHeight: 36,
                          ),
                        ),
                      ],

                      if (widget.onDelete != null) ...[
                        const SizedBox(width: 4),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, size: 16),
                          tooltip: 'Delete habit',
                          color: GameTheme.textMuted,
                          onPressed: widget.onDelete,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 36,
                            minHeight: 36,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
