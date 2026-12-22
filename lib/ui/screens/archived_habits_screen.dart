import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/game_theme.dart';
import '../../models/habit.dart';
import '../../providers/app_providers.dart';
import '../../services/feedback_service.dart';
import '../widgets/pawkets_mascot.dart';

class ArchivedHabitsScreen extends ConsumerWidget {
  const ArchivedHabitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habits = ref
        .watch(habitsProvider)
        .where((h) => h.isArchived)
        .toList();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = GameTheme.textPrimaryOf(isDark);
    final textSecondary = GameTheme.textSecondaryOf(isDark);
    final surface = GameTheme.surfaceOf(isDark);
    final border = GameTheme.borderOf(isDark);
    final primaryCol = GameTheme.primaryOf(isDark);

    return Scaffold(
      backgroundColor: GameTheme.canvasOf(isDark),
      appBar: AppBar(
        backgroundColor: GameTheme.canvasOf(isDark),
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: textPrimary),
          tooltip: 'Back',
          onPressed: () {
            FeedbackService.lightTap();
            Navigator.pop(context);
          },
        ),
        title: Text(
          'Archived Habits',
          style: TextStyle(
            fontFamily: GameTextStyles.displayFamily,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
        centerTitle: false,
        actions: [
          if (habits.isNotEmpty)
            TextButton.icon(
              onPressed: () {
                FeedbackService.lightTap();
                final habitList = List<Habit>.from(habits);
                for (final h in habitList) {
                  ref.read(habitsProvider.notifier).toggleArchiveHabit(h.id);
                }
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    behavior: SnackBarBehavior.floating,
                    content: Text(
                      'Restored ${habitList.length} habit${habitList.length > 1 ? "s" : ""}!',
                    ),
                    action: SnackBarAction(
                      label: 'UNDO',
                      textColor: primaryCol,
                      onPressed: () {
                        for (final h in habitList) {
                          ref
                              .read(habitsProvider.notifier)
                              .toggleArchiveHabit(h.id);
                        }
                      },
                    ),
                  ),
                );
              },
              icon: Icon(Icons.unarchive_outlined, size: 16, color: primaryCol),
              label: Text(
                'Restore All',
                style: TextStyle(
                  fontFamily: GameTextStyles.bodyFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: primaryCol,
                ),
              ),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: habits.isEmpty
          ? Center(
              // Scrollable so the empty-state card still fits at large
              // accessibility text scales.
              child: SingleChildScrollView(
                child: Container(
                margin: const EdgeInsets.all(24),
                padding: const EdgeInsets.all(26),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(GameRadius.xl),
                  border: Border.all(color: border),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const PawketsMascot(size: 68, mood: MascotMood.sleepy),
                    const SizedBox(height: 14),
                    Text(
                      'The Slumber Vault',
                      style: TextStyle(
                        fontFamily: GameTextStyles.displayFamily,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'No habits are resting here right now. Paused rituals will hibernate safely in this grove until you\'re ready to revive them.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 13,
                        color: textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 18),
                    OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: primaryCol,
                        side: BorderSide(color: primaryCol, width: 1.4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(GameRadius.pill),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                      ),
                      child: const Text(
                        'Back to Active Habits',
                        style: TextStyle(
                          fontFamily: GameTextStyles.bodyFamily,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: habits.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final h = habits[i];
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(GameRadius.lg),
                    border: Border.all(color: border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              h.title,
                              style: TextStyle(
                                fontFamily: GameTextStyles.bodyFamily,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${h.category.name} · ${h.frequency.displayName}',
                              style: TextStyle(
                                fontFamily: GameTextStyles.bodyFamily,
                                fontSize: 12,
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          FeedbackService.lightTap();
                          ref
                              .read(habitsProvider.notifier)
                              .toggleArchiveHabit(h.id);
                          ScaffoldMessenger.of(context).hideCurrentSnackBar();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              behavior: SnackBarBehavior.floating,
                              content: Text('Restored "${h.title}"'),
                              action: SnackBarAction(
                                label: 'UNDO',
                                textColor: primaryCol,
                                onPressed: () {
                                  ref
                                      .read(habitsProvider.notifier)
                                      .toggleArchiveHabit(h.id);
                                },
                              ),
                            ),
                          );
                        },
                        icon: Icon(
                          Icons.unarchive_outlined,
                          size: 16,
                          color: primaryCol,
                        ),
                        label: Text(
                          'Restore',
                          style: TextStyle(
                            fontFamily: GameTextStyles.bodyFamily,
                            fontWeight: FontWeight.w700,
                            color: primaryCol,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
