import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/game_theme.dart';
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
  }) {
    final messenger = ScaffoldMessenger.of(context);

    if (result.capReached) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          _snack('Daily cap reached - habit checked without XP today.'),
        );
    } else if (result.xpAwarded < 0) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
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
                afterToggle(context, ref, habitId: habitId, result: redo);
              },
            ),
          ),
        );
    }

    _maybeCelebrateMilestone(context, ref, habitId);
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

  static SnackBar _snack(String text) {
    return SnackBar(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(GameRadius.sm),
      ),
      content: Text(text),
      duration: const Duration(seconds: 3),
    );
  }
}
