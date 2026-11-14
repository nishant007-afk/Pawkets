import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/game_constants.dart';
import '../../core/security/security_utils.dart';
import '../../core/theme/game_theme.dart';
import '../../models/habit.dart';
import '../../providers/app_providers.dart';
import '../../services/feedback_service.dart';
import 'pawkets_button.dart';
import 'pawkets_sheet.dart';
import 'pawkets_text_field.dart';

class HabitQuickActionSheet extends ConsumerStatefulWidget {
  final Habit habit;

  const HabitQuickActionSheet({super.key, required this.habit});

  static Future<void> show(BuildContext context, Habit habit) {
    FeedbackService.lightTap();
    return showPawketsSheet(
      context,
      title: 'Quick Adjust Habit',
      child: HabitQuickActionSheet(habit: habit),
    );
  }

  @override
  ConsumerState<HabitQuickActionSheet> createState() =>
      _HabitQuickActionSheetState();
}

class _HabitQuickActionSheetState extends ConsumerState<HabitQuickActionSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  late HabitTimeOfDay _timeOfDay;
  late int _xpReward;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.habit.title);
    _notesController = TextEditingController(
      text: widget.habit.description ?? '',
    );
    _timeOfDay = widget.habit.timeOfDay;
    _xpReward = widget.habit.xpReward;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _save() {
    final newTitle = SecurityUtils.sanitizeText(
      _titleController.text,
      maxLength: 80,
    );
    if (newTitle.isEmpty) return;

    final sanitizedNotes = SecurityUtils.sanitizeText(
      _notesController.text,
      maxLength: 300,
    );

    FeedbackService.lightTap();
    ref
        .read(habitsProvider.notifier)
        .updateHabit(
          id: widget.habit.id,
          title: newTitle,
          timeOfDay: _timeOfDay,
          xpReward: GameConstants.clampXpReward(_xpReward),
          description: sanitizedNotes,
          clearDescription: sanitizedNotes.isEmpty,
        );
    Navigator.pop(context);
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(GameRadius.sm),
        ),
        content: const Row(
          children: [
            Icon(
              Icons.check_circle_rounded,
              color: GameTheme.primary,
              size: 18,
            ),
            SizedBox(width: 8),
            Expanded(child: Text('Habit updated successfully!')),
          ],
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _toggleArchive() {
    FeedbackService.lightTap();
    final wasArchived = widget.habit.isArchived;
    final habitId = widget.habit.id;
    final habits = ref.read(habitsProvider.notifier);
    habits.toggleArchiveHabit(habitId);
    Navigator.pop(context);
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(GameRadius.sm),
        ),
        content: Text(wasArchived ? 'Habit restored!' : 'Habit archived!'),
        action: SnackBarAction(
          label: 'UNDO',
          textColor: GameTheme.primary,
          onPressed: () => habits.toggleArchiveHabit(habitId),
        ),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _confirmDelete() {
    FeedbackService.lightTap();
    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final textMuted = isDark
            ? GameTheme.darkTextMuted
            : GameTheme.lightTextMuted;
        return AlertDialog(
          backgroundColor: isDark
              ? GameTheme.darkSurfaceCard
              : GameTheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(GameRadius.xl),
          ),
          title: const Text(
            'Delete Habit?',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
          ),
          content: Text(
            'Are you sure you want to delete "${widget.habit.title}"? This cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancel', style: TextStyle(color: textMuted)),
            ),
            ElevatedButton(
              onPressed: () {
                final deletedHabit = widget.habit;
                final habits = ref.read(habitsProvider.notifier);
                Navigator.pop(ctx); // Close dialog
                Navigator.pop(context); // Close sheet
                habits.deleteHabit(deletedHabit.id);
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(GameRadius.sm),
                    ),
                    content: Text('Habit "${deletedHabit.title}" deleted.'),
                    action: SnackBarAction(
                      label: 'UNDO',
                      textColor: GameTheme.primary,
                      onPressed: () => habits.restoreHabit(deletedHabit),
                    ),
                    duration: const Duration(seconds: 4),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: GameTheme.accentRuby,
              ),
              child: const Text(
                'Delete',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? GameTheme.darkSurfaceCard : GameTheme.surface;
    final border = isDark
        ? GameTheme.darkSurfaceBorder
        : GameTheme.surfaceBorder;
    final textSecondary = isDark
        ? GameTheme.darkTextSecondary
        : GameTheme.lightTextSecondary;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Close action (title is rendered by the sheet helper)
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            IconButton(
              icon: const Icon(Icons.close_rounded, size: 20),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              tooltip: 'Close',
              color: textSecondary,
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),

        // Title Input
        PawketsTextField(
          controller: _titleController,
          maxLength: 45,
          labelText: 'Habit Title',
        ),
        const SizedBox(height: 12),

        // Notes / Details Input
        PawketsTextField(
          controller: _notesController,
          maxLength: 100,
          labelText: 'Notes (Optional)',
          hintText: 'e.g. 2 liters daily, chapter 1-3',
        ),
        const SizedBox(height: 14),

        // Time of Day selector
        Text(
          'TIME OF DAY',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
            color: textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: HabitTimeOfDay.values.map((tod) {
            final isSelected = _timeOfDay == tod;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 6),
                child: InkWell(
                  borderRadius: BorderRadius.circular(GameRadius.md),
                  onTap: () {
                    FeedbackService.lightTap();
                    setState(() => _timeOfDay = tod);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected ? GameTheme.primary : surface,
                      borderRadius: BorderRadius.circular(GameRadius.md),
                      border: Border.all(
                        color: isSelected ? GameTheme.primary : border,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          tod.icon,
                          size: 15,
                          color: isSelected ? Colors.white : textSecondary,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tod.label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: isSelected ? Colors.white : textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 18),

        // Action Buttons Row
        Row(
          children: [
            Expanded(
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: GameTheme.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Save Habit',
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            TextButton(
              onPressed: _confirmDelete,
              child: const Text(
                'Delete Habit',
                style: TextStyle(
                  fontFamily: GameTextStyles.bodyFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: GameTheme.accentRuby,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDifficultyOption({
    required String label,
    required int xp,
    required Color border,
    required bool isDark,
    required Color textSecondary,
  }) {
    final isSelected = _xpReward == xp;
    final textMuted = isDark
        ? GameTheme.darkTextMuted
        : GameTheme.lightTextMuted;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(GameRadius.md),
        onTap: () {
          FeedbackService.lightTap();
          setState(() => _xpReward = xp);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected
                ? GameTheme.primary
                : (isDark ? GameTheme.darkSurfaceCard : GameTheme.surface),
            borderRadius: BorderRadius.circular(GameRadius.md),
            border: Border.all(color: isSelected ? GameTheme.primary : border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: isSelected ? Colors.white : textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '+$xp XP',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
