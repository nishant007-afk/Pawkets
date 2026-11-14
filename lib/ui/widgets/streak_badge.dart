import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';

class StreakBadge extends StatelessWidget {
  final int streakDays;
  final int shields;

  const StreakBadge({super.key, required this.streakDays, this.shields = 0});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? GameTheme.darkSurfaceCard : GameTheme.surface;
    final textPrimary = isDark
        ? GameTheme.darkTextPrimary
        : GameTheme.lightTextPrimary;
    final textMuted = isDark
        ? GameTheme.darkTextMuted
        : GameTheme.lightTextMuted;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(GameRadius.md),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.local_fire_department_rounded,
            size: 16,
            color: streakDays > 0 ? GameTheme.accentGold : textMuted,
          ),
          const SizedBox(width: 4),
          Text(
            '$streakDays',
            style: TextStyle(
              fontFamily: GameTextStyles.monoFamily,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: streakDays > 0 ? textPrimary : textMuted,
            ),
          ),
          if (shields > 0) ...[
            const SizedBox(width: 8),
            Container(
              width: 1,
              height: 12,
              color: textMuted.withValues(alpha: 0.3),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.shield_rounded,
              size: 13,
              color: GameTheme.primary,
            ),
            const SizedBox(width: 3),
            Text(
              '$shields',
              style: const TextStyle(
                fontFamily: GameTextStyles.monoFamily,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: GameTheme.primary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
