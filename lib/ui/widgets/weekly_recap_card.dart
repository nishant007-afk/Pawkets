import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';
import '../../models/habit.dart';
import '../../services/weekly_recap_service.dart';
import 'pawkets_chip.dart';
import 'pawkets_icons.dart';

/// Calm weekly summary for Profile, shown under the weekly chart.
///
/// Hides itself when there is nothing to recap (no completions in the last
/// seven days). Text wraps instead of ellipsizing so it survives 320dp-wide
/// screens and 2x accessibility text.
class WeeklyRecapCard extends StatelessWidget {
  const WeeklyRecapCard({super.key, required this.habits, this.now});

  final List<Habit> habits;

  /// Injectable clock for deterministic tests; defaults to now.
  final DateTime? now;

  String _streakSemantics(WeeklyRecap recap) {
    final delta = recap.streakDelta;
    if (delta > 0) {
      return 'Streak up $delta ${delta == 1 ? 'day' : 'days'} '
          'versus last week';
    }
    if (delta < 0) {
      return 'Streak down ${-delta} ${delta == -1 ? 'day' : 'days'} '
          'versus last week';
    }
    return recap.streak == 0
        ? 'No active streak'
        : 'Streak held at ${recap.streak}';
  }

  @override
  Widget build(BuildContext context) {
    final recap = WeeklyRecapService.compute(habits, now ?? DateTime.now());
    if (recap == null) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final textPrimary = GameTheme.textPrimaryOf(isDark);
    final textSecondary = GameTheme.textSecondaryOf(isDark);
    final textMuted = GameTheme.textMutedOf(isDark);
    final primary = GameTheme.primaryOf(isDark);

    final card = Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: GameTheme.surfaceOf(isDark),
        borderRadius: BorderRadius.circular(GameRadius.lg),
        border: Border.all(color: GameTheme.borderOf(isDark), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: isDark ? 0.18 : 0.10),
                  borderRadius: BorderRadius.circular(GameRadius.sm),
                ),
                child: Center(
                  child: PawketsIcon(
                    type: PawketsIconType.garden,
                    size: 15,
                    color: primary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    'Weekly recap',
                    style: TextStyle(
                      fontFamily: GameTextStyles.displayFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              Text(
                recap.bestDayLabel,
                style: TextStyle(
                  fontFamily: GameTextStyles.displayFamily,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  height: 1.1,
                  letterSpacing: -0.2,
                  color: textPrimary,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  'best\u00A0day',
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 11.5,
                    color: textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '${recap.bestDayCountLabel} completed',
            style: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              fontSize: 12,
              color: textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          Semantics(
            label: _streakSemantics(recap),
            excludeSemantics: true,
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                PawketsChip(
                  label: recap.streakDeltaLabel,
                  // Growth is highlighted; a dip stays quiet and calm.
                  tone: recap.streakDelta > 0
                      ? PawketsChipTone.soft
                      : PawketsChipTone.neutral,
                  fontSize: 11.5,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                ),
                Text(
                  'streak vs last week',
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 11.5,
                    color: textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: primary.withValues(alpha: isDark ? 0.14 : 0.08),
              borderRadius: BorderRadius.circular(GameRadius.md),
            ),
            child: Semantics(
              label: 'Suggestion: ${recap.suggestion}',
              excludeSemantics: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lightbulb_outline_rounded,
                    size: 14,
                    color: primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      recap.suggestion,
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 12,
                        height: 1.5,
                        color: textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    final spaced = Padding(
      padding: const EdgeInsets.only(top: 14),
      child: card,
    );

    // One soft fade + lift on first appearance. Reduced motion gets the
    // final state immediately instead of a shortened animation.
    if (reduceMotion) return spaced;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: GameMotion.deliberate,
      curve: GameMotion.standard,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, (1 - value) * 8),
          child: child,
        ),
      ),
      child: spaced,
    );
  }
}
