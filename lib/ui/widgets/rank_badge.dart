import 'package:flutter/material.dart';

import '../../core/constants/game_constants.dart';
import '../../core/theme/game_theme.dart';

class RankBadge extends StatelessWidget {
  final RankTier rank;
  final bool compact;

  const RankBadge({super.key, required this.rank, this.compact = false});

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: rank.accentColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(GameRadius.sm),
        ),
        child: Text(
          rank.displayName.toUpperCase(),
          style: TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            color: rank.accentColor,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? GameTheme.darkSurfaceCard : GameTheme.surface;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(GameRadius.md),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.military_tech_rounded, size: 16, color: rank.accentColor),
          const SizedBox(width: 6),
          Text(
            rank.displayName.toUpperCase(),
            style: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              color: rank.accentColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}
