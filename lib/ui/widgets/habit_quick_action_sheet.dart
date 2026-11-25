import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/game_constants.dart';
import '../../core/security/security_utils.dart';
import '../../core/theme/game_theme.dart';
import '../../models/habit.dart';
import '../../providers/app_providers.dart';
import '../../services/feedback_service.dart';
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
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.habit.title);
    _notesController = TextEditingController(
      text: widget.habit.description ?? '',
    );
    _timeOfDay = widget.habit.timeOfDay;
    _xpReward = widget.habit.xpReward;
    _titleController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _save() {
    if (_isSaving) return;
    final newTitle = SecurityUtils.sanitizeText(
      _titleController.text,
      maxLength: 80,
    );
    if (newTitle.isEmpty) return;
    _isSaving = true;
    FocusManager.instance.primaryFocus?.unfocus();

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
    if (_isSaving) return;
    _isSaving = true;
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textMuted = GameTheme.textMutedOf(isDark);

    GameTheme.showSmoothDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: GameTheme.surfaceOf(isDark),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(GameRadius.lg),
          ),
          title: const Text('Delete Habit?'),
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
                if (_isSaving) return;
                _isSaving = true;
                final deletedHabit = widget.habit;
                final habits = ref.read(habitsProvider.notifier);
                Navigator.pop(ctx);
                Navigator.pop(context);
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
                foregroundColor: Colors.white,
                elevation: 0,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = GameTheme.surfaceElevatedOf(isDark);
    final border = GameTheme.borderOf(isDark);
    final textSecondary = GameTheme.textSecondaryOf(isDark);
    final primaryCol = GameTheme.primaryOf(isDark);
    final onPrimaryCol = GameTheme.onPrimaryOf(isDark);

    final canSave = _titleController.text.trim().isNotEmpty;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Streak & completions overview pill
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(GameRadius.md),
            border: Border.all(color: border, width: 0.8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.local_fire_department_rounded,
                    size: 16,
                    color: GameTheme.accentAmber,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${widget.habit.currentStreak}d Streak',
                    style: TextStyle(
                      fontFamily: GameTextStyles.monoFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: textSecondary,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.check_circle_outline_rounded,
                    size: 15,
                    color: primaryCol,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${widget.habit.completedDates.length} Done',
                    style: TextStyle(
                      fontFamily: GameTextStyles.monoFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: textSecondary,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.bolt_rounded,
                    size: 16,
                    color: GameTheme.accentGold,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    '+${widget.habit.xpReward} XP',
                    style: TextStyle(
                      fontFamily: GameTextStyles.monoFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Title Input
        PawketsTextField(
          controller: _titleController,
          maxLength: 45,
          labelText: 'Habit Title',
        ),
        const SizedBox(height: 10),

        // Notes / Details Input
        PawketsTextField(
          controller: _notesController,
          maxLength: 100,
          labelText: 'Notes (Optional)',
          hintText: 'e.g. 2 liters daily, 10 pages',
        ),
        const SizedBox(height: 12),

        // Time of Day selector
        Text(
          'TIME OF DAY',
          style: TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
            color: textSecondary,
          ),
        ),
        const SizedBox(height: 6),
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
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected ? primaryCol : surface,
                      borderRadius: BorderRadius.circular(GameRadius.md),
                      border: Border.all(
                        color: isSelected ? primaryCol : border,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          tod.icon,
                          size: 14,
                          color: isSelected ? onPrimaryCol : textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            tod == HabitTimeOfDay.afternoon ? 'Noon' : tod.label,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: GameTextStyles.bodyFamily,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: isSelected ? onPrimaryCol : textSecondary,
                            ),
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
        const SizedBox(height: 16),

        // Action Buttons Row: Save Habit
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: canSave ? _save : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryCol,
              foregroundColor: onPrimaryCol,
              disabledBackgroundColor: GameTheme.disabledFillOf(isDark),
              disabledForegroundColor: GameTheme.textMutedOf(isDark),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(GameRadius.pill),
              ),
            ),
            child: const Text(
              'Save Changes',
              style: TextStyle(
                fontFamily: GameTextStyles.bodyFamily,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),

        const SizedBox(height: 8),

        // Archive / Delete secondary actions
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton.icon(
              onPressed: _toggleArchive,
              icon: Icon(
                widget.habit.isArchived
                    ? Icons.unarchive_outlined
                    : Icons.archive_outlined,
                size: 16,
                color: textSecondary,
              ),
              label: Text(
                widget.habit.isArchived ? 'Restore Habit' : 'Archive',
                style: TextStyle(
                  fontFamily: GameTextStyles.bodyFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 12),
            TextButton.icon(
              onPressed: _confirmDelete,
              icon: const Icon(
                Icons.delete_outline_rounded,
                size: 16,
                color: GameTheme.accentRuby,
              ),
              label: const Text(
                'Delete',
                style: TextStyle(
                  fontFamily: GameTextStyles.bodyFamily,
                  fontSize: 13,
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
}
