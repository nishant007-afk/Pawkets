import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/game_theme.dart';
import 'streak_badge.dart';
import '../../models/habit.dart';
import '../../providers/app_providers.dart';
import '../dialogs/milestone_celebration.dart';

/// Surfaces the quiet consequences of a habit toggle:
/// - the daily-cap notice (so a checked habit never silently grants 0),
/// - an exact undo with a Redo escape (so reversing is always safe),
/// - streak-milestone celebrations at the moment they are earned,
///   deduplicated so the same landmark is never celebrated twice.
///
/// Never called from provider code or on app open - only right after a
/// user-initiated toggle, so the screen is never interrupted on arrival.
class HabitToggleFeedback {
  HabitToggleFeedback._();

  static const _milestones = [7, 30, 100, 365];

  static void afterToggle(
    BuildContext context,
    WidgetRef ref, {
    required String habitId,
    required HabitToggleResult result,
    bool isToday = true,
    bool isOnRoutines = false,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    const bottomMargin = 8.0;

    if (result.capReached) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          _snack('Daily cap reached - habit checked without XP today.', bottomMargin),
        );
    } else if (result.xpAwarded < 0) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: EdgeInsets.fromLTRB(16, 0, 16, bottomMargin),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(GameRadius.sm),
            ),
            content: Text('Undone - ${-result.xpAwarded} XP returned.'),
            duration: const Duration(seconds: 3),
            action: SnackBarAction(
              label: 'REDO',
              textColor: GameTheme.primary,
              onPressed: () {
                if (!context.mounted) return;
                final redo = ref
                    .read(habitsProvider.notifier)
                    .toggleHabit(habitId);
                afterToggle(
                  context,
                  ref,
                  habitId: habitId,
                  result: redo,
                  isToday: isToday,
                  isOnRoutines: isOnRoutines,
                );
              },
            ),
          ),
        );
    } else if (result.xpAwarded > 0) {
      final habit = ref
          .read(habitsProvider)
          .where((h) => h.id == habitId)
          .firstOrNull;
      final streak = habit?.currentStreak ?? 1;
      if (isToday && (streak == 7 || streak == 14 || streak == 30 || streak == 50 || streak == 100 || streak == 365)) {
        final prefs = ref.read(storageServiceProvider).prefs;
        final key = 'hp_celebrated_streak_${streak}_${DateTime.now().toIso8601String().substring(0, 10)}';
        if (!(prefs.getBool(key) ?? false)) {
          prefs.setBool(key, true);
          final petName = ref.read(petProvider).name;
          Future.delayed(const Duration(milliseconds: 450), () {
            if (context.mounted) {
              MilestoneCelebration.show(context, streakDays: streak, petName: petName);
            }
          });
        }
      }
      final pet = ref.read(petProvider);
      final showStreak = streak > 1 && isToday;
      final isDark = Theme.of(context).brightness == Brightness.dark;
      final toastBg = isDark ? GameTheme.darkSurfaceElevated : GameTheme.surface;
      final toastBorder = isDark
          ? GameTheme.darkTextMuted.withValues(alpha: 0.35)
          : GameTheme.surfaceBorder;
      final toastTitleCol = GameTheme.textPrimaryOf(isDark);
      final toastSubCol = GameTheme.textSecondaryOf(isDark);
      final badgeColor = showStreak
          ? const Color(0xFFEA580C)
          : GameTheme.primaryOf(isDark);

      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: EdgeInsets.fromLTRB(16, 0, 16, bottomMargin),
            backgroundColor: toastBg,
            elevation: isDark ? 4 : 3,
            duration: const Duration(milliseconds: 2200),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(GameRadius.lg),
              side: BorderSide(color: toastBorder, width: 1),
            ),
            content: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: showStreak
                      ? BurningFlame(
                          streakDays: streak,
                          size: 18,
                          showOuterGlow: false,
                        )
                      : Icon(
                          Icons.check_rounded,
                          color: badgeColor,
                          size: 18,
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        showStreak
                            ? 'Streak: $streak Days in a row!'
                            : 'Habit Complete!',
                        style: TextStyle(
                          fontFamily: GameTextStyles.bodyFamily,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: toastTitleCol,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '+${result.xpAwarded} food XP added to ${pet.name}\'s bowl',
                        style: TextStyle(
                          fontFamily: GameTextStyles.bodyFamily,
                          fontSize: 12,
                          color: toastSubCol,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
    }

    if (isToday) {
      _maybeCelebrateMilestone(context, ref, habitId);
    }
  }

  static void _maybeCelebrateMilestone(
    BuildContext context,
    WidgetRef ref,
    String habitId,
  ) {
    Habit? habit;
    for (final h in ref.read(habitsProvider)) {
      if (h.id == habitId) {
        habit = h;
        break;
      }
    }
    if (habit == null) return;

    final streak = habit.currentStreak;
    if (!_milestones.contains(streak)) return;

    final storage = ref.read(storageServiceProvider);
    final key = 'hp_milestone_seen_${habit.id}_$streak';
    if (storage.prefs.getBool(key) == true) return;
    storage.prefs.setBool(key, true);

    showMilestoneIfNeeded(
      context: context,
      streakDays: streak,
      petName: ref.read(petProvider).name,
    );
  }

  static SnackBar _snack(String text, [double bottomMargin = 16.0]) {
    return SnackBar(
      behavior: SnackBarBehavior.floating,
      margin: EdgeInsets.fromLTRB(16, 0, 16, bottomMargin),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(GameRadius.sm),
      ),
      content: Text(text),
      duration: const Duration(seconds: 3),
    );
  }
}
