import 'package:flutter/material.dart';
import '../../core/constants/game_constants.dart';
import '../../core/theme/game_theme.dart';

class RankBadge extends StatelessWidget {
  final RankTier rank;
  final bool compact;

  const RankBadge({
    super.key,
    required this.rank,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
        decoration: BoxDecoration(
          color: rank.accentColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: rank.accentColor, width: 1),
        ),
        child: Text(
          rank.displayName.toUpperCase(),
          style: TextStyle(
            color: rank.accentColor,
            fontSize: 11.5,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.6,
          ),
        ),
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: rank.accentColor, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.military_tech_rounded,
            size: 16,
            color: rank.accentColor,
          ),
          const SizedBox(width: 5),
          Text(
            rank.displayName.toUpperCase(),
            style: TextStyle(
              color: rank.accentColor,
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}
