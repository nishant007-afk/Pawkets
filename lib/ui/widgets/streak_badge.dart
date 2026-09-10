import 'package:flutter/material.dart';
import '../../core/theme/game_theme.dart';

class StreakBadge extends StatelessWidget {
  final int streakDays;
  final int shields;

  const StreakBadge({
    super.key,
    required this.streakDays,
    this.shields = 0,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard;
    final borderColor = isDark ? GameTheme.darkSurfaceBorder : GameTheme.lightSurfaceBorder;
    final textPrimary = isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary;
    final textSecondary = isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: streakDays > 0 ? GameTheme.accentRuby : borderColor,
          width: 1.0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.local_fire_department_rounded,
            size: 18,
            color: streakDays > 0 ? GameTheme.accentRuby : GameTheme.textMuted,
          ),
          const SizedBox(width: 5),
          Text(
            '$streakDays d',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: streakDays > 0 ? textPrimary : textSecondary,
            ),
          ),
          if (shields > 0) ...[
            const SizedBox(width: 8),
            Container(
              width: 1,
              height: 12,
              color: borderColor,
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.shield_rounded,
              size: 14,
              color: GameTheme.primary,
            ),
            const SizedBox(width: 3),
            Text(
              '$shields',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: GameTheme.primary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
