import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../data/habit_templates.dart';
import '../../models/habit.dart';
import '../../core/constants/game_constants.dart';
import '../../core/security/security_utils.dart';
import '../../core/theme/game_theme.dart';
import '../../providers/app_providers.dart';
import '../../services/feedback_service.dart';
import '../../services/habit_parser.dart';
import '../../services/notification_service.dart';
import '../widgets/pawkets_button.dart';
import '../widgets/pawkets_sheet.dart';
import '../widgets/pawkets_text_field.dart';

class CreateHabitPage extends ConsumerStatefulWidget {
  final HabitFrequency initialFrequency;

  const CreateHabitPage({
    super.key,
    this.initialFrequency = HabitFrequency.daily,
  });

  @override
  ConsumerState<CreateHabitPage> createState() => _CreateHabitPageState();
}

class _CreateHabitPageState extends ConsumerState<CreateHabitPage> {
  static const List<Map<String, dynamic>> _ritualStarters = [
    {
      'icon': Icons.water_drop_outlined,
      'title': 'Drink 2L Water',
      'categoryId': 'health',
      'xp': GameConstants.xpEasy,
    },
    {
      'icon': Icons.menu_book_rounded,
      'title': 'Read 15 Mins',
      'categoryId': 'focus',
      'xp': GameConstants.xpMedium,
    },
    {
      'icon': Icons.self_improvement_rounded,
      'title': 'Meditate 5 Mins',
      'categoryId': 'mind',
      'xp': GameConstants.xpEasy,
    },
    {
      'icon': Icons.directions_run_rounded,
      'title': 'Morning Stretch',
      'categoryId': 'fitness',
      'xp': GameConstants.xpEasy,
    },
    {
      'icon': Icons.nordic_walking_rounded,
      'title': 'Walk 5,000 Steps',
      'categoryId': 'fitness',
      'xp': GameConstants.xpMedium,
    },
    {
      'icon': Icons.laptop_chromebook_rounded,
      'title': 'Deep Work Session',
      'categoryId': 'discipline',
      'xp': GameConstants.xpHard,
    },
    {
      'icon': Icons.edit_note_rounded,
      'title': 'Daily Reflection',
      'categoryId': 'mind',
      'xp': GameConstants.xpEasy,
    },
  ];

  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  late HabitFrequency _chosenFrequency;
  HabitTimeOfDay _chosenTimeOfDay = HabitTimeOfDay.anytime;
  CategoryItem? _chosenCategory;
  bool _manuallySelectedCategory = false;
  bool _manuallySelectedFrequency = false;
  int _chosenXp = GameConstants.xpMedium;
  List<int> _selectedDays = [1, 2, 3, 4, 5];
  bool _hasReminder = false;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 8, minute: 0);
  String? _titleError;
  HabitParserResult? _detectedParserResult;

  bool get _hasUnsavedInput => _titleController.text.trim().isNotEmpty;

  void _requestExit() {
    if (!_hasUnsavedInput) {
      Navigator.pop(context);
      return;
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? GameTheme.darkSurfaceCard : GameTheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(GameRadius.xl),
        ),
        title: const Text(
          'Discard this habit?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Your progress on this form will be lost.',
          style: TextStyle(
            fontSize: 13.5,
            height: 1.4,
            color: isDark
                ? GameTheme.darkTextSecondary
                : GameTheme.lightTextSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Keep editing'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: Text(
              'Discard',
              style: TextStyle(color: GameTheme.accentRuby),
            ),
          ),
        ],
      ),
    );
  }

  void _onTitleChanged(String val) {
    setState(() {
      if (_titleError != null && val.trim().isNotEmpty) {
        _titleError = null;
      }
    });

    final parsed = HabitParser.parse(val);
    final categories = ref.read(categoriesProvider);

    HabitFrequency? detectedFreq;
    if (parsed.frequency != null) {
      final f = parsed.frequency!.toLowerCase();
      if (f == 'weekly' ||
          f == 'once a week' ||
          f == 'twice a week' ||
          f == 'weekends') {
        detectedFreq = HabitFrequency.weekly;
      } else if (f == 'monthly' || f == 'once a month') {
        detectedFreq = HabitFrequency.monthly;
      } else {
        detectedFreq = HabitFrequency.daily;
      }
    }

    CategoryItem? detectedCat;
    if (parsed.category != null) {
      final catId = parsed.category!.toLowerCase();
      detectedCat = categories
          .where(
            (c) =>
                c.id.toLowerCase() == catId ||
                c.name.toLowerCase().contains(catId),
          )
          .firstOrNull;
    }

    setState(() {
      _detectedParserResult =
          (parsed.time != null ||
              (parsed.frequency != null && parsed.frequency != 'daily') ||
              parsed.category != null)
          ? parsed
          : null;

      if (!_manuallySelectedFrequency && detectedFreq != null) {
        _chosenFrequency = detectedFreq;
      }

      if (!_manuallySelectedCategory && detectedCat != null) {
        _chosenCategory = detectedCat;
      }
    });

    if (!_manuallySelectedCategory && detectedCat == null) {
      _autoDetectCategory(val);
    }
  }

  void _applyRitualStarter(Map<String, dynamic> starter) {
    final title = starter['title'] as String;
    final catId = (starter['categoryId'] as String).toLowerCase();
    final categories = ref.read(categoriesProvider);
    final found = categories
        .where(
          (c) =>
              c.id.toLowerCase() == catId ||
              c.name.toLowerCase() == catId,
        )
        .firstOrNull;

    HabitTimeOfDay routinePlacement = HabitTimeOfDay.anytime;
    final tLower = title.toLowerCase();
    if (tLower.contains('morning') || tLower.contains('water') || tLower.contains('stretch')) {
      routinePlacement = HabitTimeOfDay.morning;
    } else if (tLower.contains('deep work') || tLower.contains('walk')) {
      routinePlacement = HabitTimeOfDay.afternoon;
    } else if (tLower.contains('read') || tLower.contains('reflect') || tLower.contains('meditate')) {
      routinePlacement = HabitTimeOfDay.evening;
    }

    _titleController.value = TextEditingValue(
      text: title,
      selection: TextSelection.collapsed(offset: title.length),
    );

    setState(() {
      if (found != null) {
        _chosenCategory = found;
        _manuallySelectedCategory = true;
      }
      _chosenTimeOfDay = routinePlacement;
      _chosenXp = (starter['xp'] as int?) ?? GameConstants.xpMedium;
      _titleError = null;
    });
    FeedbackService.lightTap();
  }

  void _showCuratedBundlesSheet() {
    FeedbackService.lightTap();
    showPawketsSheet(
      context,
      title: 'Curated Routines & Bundles',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Scientifically designed habit stacks to kickstart your day, deepen focus, or build nighttime calm.',
            style: TextStyle(
              fontSize: 13,
              color: GameTheme.lightTextSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          ...HabitTemplates.templates.map((template) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? GameTheme.darkSurfaceCard : GameTheme.surface,
                borderRadius: BorderRadius.circular(GameRadius.xl),
                border: Border.all(
                  color: isDark
                      ? GameTheme.darkSurfaceBorder
                      : GameTheme.surfaceBorder,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(template.name, style: GameTextStyles.h4),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: GameTheme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(GameRadius.sm),
                        ),
                        child: Text(
                          '${template.habits.length} habits',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: GameTheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    template.description,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? GameTheme.darkTextSecondary
                          : GameTheme.lightTextSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: template.habits.map((h) {
                      return InkWell(
                        borderRadius: BorderRadius.circular(GameRadius.sm),
                        onTap: () {
                          Navigator.pop(context);
                          _applyTemplateItem(h);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? GameTheme.darkSurfaceElevated
                                : GameTheme.surfaceRaised,
                            borderRadius: BorderRadius.circular(GameRadius.sm),
                          ),
                          child: Text(
                            h.title,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  PawketsButton(
                    text: 'Adopt Entire Routine',
                    outlined: true,
                    onTap: () {
                      Navigator.pop(context);
                      _adoptEntireRoutine(template);
                    },
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  void _applyTemplateItem(HabitTemplateItem item) {
    _titleController.text = item.title;
    final categories = ref.read(categoriesProvider);
    final found = categories
        .where(
          (c) =>
              c.id.toLowerCase() == item.category.toLowerCase() ||
              c.name.toLowerCase().contains(item.category.toLowerCase()),
        )
        .firstOrNull;
    setState(() {
      if (found != null) {
        _chosenCategory = found;
        _manuallySelectedCategory = true;
      }
      _chosenXp = item.difficulty <= 1
          ? GameConstants.xpEasy
          : (item.difficulty <= 3
                ? GameConstants.xpMedium
                : GameConstants.xpHard);
      _titleError = null;
    });
    FeedbackService.lightTap();
  }

  void _adoptEntireRoutine(HabitTemplate template) {
    final habitsNotifier = ref.read(habitsProvider.notifier);
    final currentHabits = ref.read(habitsProvider);
    final allCategories = ref.read(categoriesProvider);

    int addedCount = 0;
    for (final item in template.habits) {
      if (currentHabits.where((h) => !h.isArchived).length + addedCount >=
          GameConstants.maxHabits) {
        break;
      }
      final matchedCategory = allCategories.firstWhere(
        (c) =>
            c.id.toLowerCase() == item.category.toLowerCase() ||
            c.name.toLowerCase().contains(item.category.toLowerCase()),
        orElse: () => allCategories.first,
      );

      final xp = item.difficulty <= 1
          ? GameConstants.xpEasy
          : (item.difficulty <= 3
                ? GameConstants.xpMedium
                : GameConstants.xpHard);

      final success = habitsNotifier.addHabit(
        title: item.title,
        category: matchedCategory,
        frequency: HabitFrequency.daily,
        xpReward: xp,
      );
      if (success) addedCount++;
    }

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(GameRadius.sm),
          ),
          content: Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: GameTheme.primary,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Adopted ${template.name} ($addedCount habits added)!',
                ),
              ),
            ],
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _notesController = TextEditingController();
    _chosenFrequency = widget.initialFrequency;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _autoDetectCategory(String title) {
    if (_manuallySelectedCategory) return;
    final lower = title.toLowerCase().trim();
    if (lower.isEmpty) return;

    final categories = ref.read(categoriesProvider);

    // Keywords mapping to available category IDs
    String? matchedId;
    if (lower.contains('run') ||
        lower.contains('walk') ||
        lower.contains('gym') ||
        lower.contains('workout') ||
        lower.contains('cardio') ||
        lower.contains('pushup') ||
        lower.contains('squat') ||
        lower.contains('cycling') ||
        lower.contains('swim') ||
        lower.contains('exercise') ||
        lower.contains('stretch') ||
        lower.contains('yoga')) {
      matchedId = 'fitness';
    } else if (lower.contains('water') ||
        lower.contains('sleep') ||
        lower.contains('vitamin') ||
        lower.contains('fruit') ||
        lower.contains('vegetable') ||
        lower.contains('medicine') ||
        lower.contains('diet') ||
        lower.contains('sugar') ||
        lower.contains('teeth') ||
        lower.contains('brush')) {
      matchedId = 'health';
    } else if (lower.contains('study') ||
        lower.contains('code') ||
        lower.contains('coding') ||
        lower.contains('read') ||
        lower.contains('book') ||
        lower.contains('work') ||
        lower.contains('focus') ||
        lower.contains('write') ||
        lower.contains('deep work') ||
        lower.contains('math') ||
        lower.contains('learn')) {
      matchedId = 'focus';
    } else if (lower.contains('meditat') ||
        lower.contains('breath') ||
        lower.contains('journal') ||
        lower.contains('gratitude') ||
        lower.contains('calm') ||
        lower.contains('peace') ||
        lower.contains('reflect') ||
        lower.contains('mind')) {
      matchedId = 'mind';
    } else if (lower.contains('wake') ||
        lower.contains('bed') ||
        lower.contains('clean') ||
        lower.contains('organize') ||
        lower.contains('screen time') ||
        lower.contains('quit') ||
        lower.contains('no junk') ||
        lower.contains('routine') ||
        lower.contains('discipline')) {
      matchedId = 'discipline';
    }

    if (matchedId != null) {
      final found = categories
          .where((c) => c.id.toLowerCase() == matchedId)
          .firstOrNull;
      if (found != null && found != _chosenCategory) {
        setState(() {
          _chosenCategory = found;
        });
      }
    }
  }

  void _showAddCustomCategoryDialog() {
    final nameController = TextEditingController();
    Color selectedColor = const Color(0xFF06B6D4);
    String? categoryError;
    final availableColors = [
      const Color(0xFF06B6D4), // Cyan
      const Color(0xFFEC4899), // Pink
      const Color(0xFF84CC16), // Lime
      const Color(0xFFF97316), // Orange
      const Color(0xFF14B8A6), // Teal
      const Color(0xFFA855F7), // Purple
      const Color(0xFF3B82F6), // Blue
      const Color(0xFFEAB308), // Yellow
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            final isDark = Theme.of(dialogCtx).brightness == Brightness.dark;
            final surface = isDark
                ? GameTheme.darkSurfaceCard
                : GameTheme.surface;
            final textCol = isDark
                ? GameTheme.darkTextPrimary
                : GameTheme.lightTextPrimary;
            final border = isDark
                ? GameTheme.darkSurfaceBorder
                : GameTheme.surfaceBorder;
            final textMuted = isDark
                ? GameTheme.darkTextMuted
                : GameTheme.lightTextMuted;

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(dialogCtx).viewInsets.bottom,
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(GameRadius.xxl),
                  ),
                  border: Border.all(color: border),
                ),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: textMuted.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'New Custom Category',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        color: textCol,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'CATEGORY NAME',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: isDark
                            ? GameTheme.darkTextSecondary
                            : GameTheme.lightTextSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: nameController,
                      autofocus: true,
                      textInputAction: TextInputAction.done,
                      style: TextStyle(color: textCol),
                      onChanged: (val) {
                        if (categoryError != null && val.trim().isNotEmpty) {
                          setDialogState(() => categoryError = null);
                        }
                      },
                      decoration: InputDecoration(
                        hintText: 'e.g., Coding or Reading',
                        hintStyle: TextStyle(color: textMuted),
                        errorText: categoryError,
                        filled: true,
                        fillColor: isDark
                            ? GameTheme.darkSurface
                            : GameTheme.canvas,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(GameRadius.md),
                          borderSide: BorderSide(color: border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(GameRadius.md),
                          borderSide: BorderSide(
                            color: categoryError != null
                                ? GameTheme.accentRuby
                                : border,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(GameRadius.md),
                          borderSide: BorderSide(
                            color: categoryError != null
                                ? GameTheme.accentRuby
                                : GameTheme.primary,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'COLOR ACCENT',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: isDark
                            ? GameTheme.darkTextSecondary
                            : GameTheme.lightTextSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: availableColors.map((color) {
                        final isCurrent = selectedColor == color;
                        return Semantics(
                          button: true,
                          selected: isCurrent,
                          label: 'Choose category color',
                          child: InkWell(
                            onTap: () {
                              setDialogState(() => selectedColor = color);
                            },
                            customBorder: const CircleBorder(),
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isCurrent
                                      ? Colors.white
                                      : Colors.transparent,
                                  width: 2.5,
                                ),
                              ),
                              child: isCurrent
                                  ? const Icon(
                                      Icons.check_rounded,
                                      size: 16,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              side: BorderSide(color: border),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  GameRadius.lg,
                                ),
                              ),
                            ),
                            onPressed: () => Navigator.pop(ctx),
                            child: Text(
                              'Cancel',
                              style: TextStyle(color: textMuted),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: GameTheme.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  GameRadius.lg,
                                ),
                              ),
                              elevation: 0,
                            ),
                            onPressed: () {
                              final name = nameController.text.trim();
                              if (name.isEmpty) {
                                setDialogState(
                                  () => categoryError =
                                      'Category name is required',
                                );
                                return;
                              }
                              ref
                                  .read(categoriesProvider.notifier)
                                  .addCustomCategory(name, selectedColor);
                              final updatedList = ref.read(categoriesProvider);
                              final created = updatedList.firstWhere(
                                (c) =>
                                    c.name.toLowerCase() == name.toLowerCase(),
                                orElse: () => updatedList.last,
                              );
                              setState(() => _chosenCategory = created);
                              Navigator.pop(ctx);
                              if (mounted) {
                                ScaffoldMessenger.of(context)
                                    .hideCurrentSnackBar();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        GameRadius.sm,
                                      ),
                                    ),
                                    content: Row(
                                      children: [
                                        const Icon(
                                          Icons.check_circle_rounded,
                                          color: GameTheme.primary,
                                          size: 18,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Custom category "$name" created.',
                                          ),
                                        ),
                                      ],
                                    ),
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              }
                            },
                            child: const Text(
                              'Add Category',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _submit() {
    final text = SecurityUtils.sanitizeText(
      _titleController.text,
      maxLength: 80,
    );
    if (text.isEmpty) {
      setState(() {
        _titleError = 'Habit title is required';
      });
      return;
    }

    final currentHabits = ref.read(habitsProvider);
    if (currentHabits.where((h) => !h.isArchived).length >=
        GameConstants.maxHabits) {
      return;
    }

    final allCategories = ref.read(categoriesProvider);
    final categoryToUse = _chosenCategory ?? allCategories.first;
    final habitId = const Uuid().v4();
    final notes = _notesController.text.trim();

    final success = ref
        .read(habitsProvider.notifier)
        .addHabit(
          id: habitId,
          title: text,
          category: categoryToUse,
          frequency: _chosenFrequency,
          timeOfDay: _chosenTimeOfDay,
          xpReward: GameConstants.clampXpReward(_chosenXp),
          description: notes.isNotEmpty ? notes : null,
        );

    if (!success) return;

    // Re-derive the daily digest reminder with the new habit included.
    final storage = ref.read(storageServiceProvider);
    NotificationService.refreshDailyReminder(
      remindersEnabled: storage.loadDailyReminders(),
      reminderTime: storage.loadDailyReminderTime(),
      habits: ref.read(habitsProvider),
    ).catchError((e) => debugPrint('Reminder refresh error: $e'));

    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(GameRadius.sm),
        ),
        content: Row(
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: GameTheme.primary,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text('Habit created! "$text" is ready to track.')),
          ],
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? GameTheme.darkSurfaceCard : GameTheme.surface;
    final borderColor = isDark
        ? GameTheme.darkSurfaceBorder
        : GameTheme.surfaceBorder;
    final textPrimary = isDark
        ? GameTheme.darkTextPrimary
        : GameTheme.lightTextPrimary;
    final textSecondary = isDark
        ? GameTheme.darkTextSecondary
        : GameTheme.lightTextSecondary;

    final categories = ref.watch(categoriesProvider);
    final habits = ref.watch(habitsProvider);
    final activeHabitCount = habits.where((h) => !h.isArchived).length;
    final activeCategory = _chosenCategory ?? categories.first;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _requestExit();
      },
      child: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with Back Button
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_rounded),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      tooltip: 'Back',
                      onPressed: _requestExit,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'New Habit',
                      style: GameTextStyles.h2.copyWith(color: textPrimary),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Floating label input for Habit Name
                TextField(
                  controller: _titleController,
                  autofocus: true,
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: textPrimary,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Habit Name',
                    hintText: 'e.g. Morning meditation, Read 10 pages',
                    hintStyle: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 14,
                      color: textSecondary.withValues(alpha: 0.5),
                    ),
                    errorText: _titleError,
                    filled: true,
                    fillColor: isDark ? GameTheme.darkSurfaceCard : Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(GameRadius.md),
                      borderSide: BorderSide(color: borderColor, width: 1.0),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(GameRadius.md),
                      borderSide: BorderSide(color: borderColor, width: 1.0),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(GameRadius.md),
                      borderSide: const BorderSide(color: GameTheme.primary, width: 1.8),
                    ),
                  ),
                  textInputAction: TextInputAction.next,
                  onChanged: _onTitleChanged,
                ),

                const SizedBox(height: 12),

                // Floating label input for Notes (Optional)
                TextField(
                  controller: _notesController,
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 14,
                    color: textPrimary,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Notes (Optional)',
                    hintText: 'e.g. 20 minutes before breakfast',
                    hintStyle: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 13,
                      color: textSecondary.withValues(alpha: 0.5),
                    ),
                    filled: true,
                    fillColor: isDark ? GameTheme.darkSurfaceCard : Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(GameRadius.md),
                      borderSide: BorderSide(color: borderColor, width: 1.0),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(GameRadius.md),
                      borderSide: BorderSide(color: borderColor, width: 1.0),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(GameRadius.md),
                      borderSide: const BorderSide(color: GameTheme.primary, width: 1.8),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // ── 1-Tap Popular Starters ─────────────────────────────
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: _ritualStarters.map((starter) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(GameRadius.pill),
                          onTap: () => _applyRitualStarter(starter),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                              color: isDark ? GameTheme.darkSurfaceCard : Colors.white,
                              borderRadius: BorderRadius.circular(GameRadius.pill),
                              border: Border.all(
                                color: isDark ? GameTheme.darkSurfaceBorder : GameTheme.surfaceBorder,
                                width: 1.0,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  starter['icon'] as IconData,
                                  size: 15,
                                  color: GameTheme.primary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  starter['title'] as String,
                                  style: TextStyle(
                                    fontFamily: GameTextStyles.bodyFamily,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 22),

                // ── Category & Icon Selector ───────────────────────────
                Text(
                  'CATEGORY',
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.04,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildCategoryChip('health', 'Health', Icons.spa_rounded, categories, isDark),
                    const SizedBox(width: 8),
                    _buildCategoryChip('focus', 'Focus', Icons.menu_book_rounded, categories, isDark),
                    const SizedBox(width: 8),
                    _buildCategoryChip('mind', 'Mind', Icons.self_improvement_rounded, categories, isDark),
                    const SizedBox(width: 8),
                    _buildCategoryChip('fitness', 'Fitness', Icons.directions_run_rounded, categories, isDark),
                  ],
                ),

                const SizedBox(height: 22),

                // ── Frequency Segmented Control ─────────────────────────
                Text(
                  'FREQUENCY',
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.04,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: isDark ? GameTheme.darkSurfaceCard : GameTheme.surfaceRaised,
                    borderRadius: BorderRadius.circular(GameRadius.md),
                  ),
                  padding: const EdgeInsets.all(3),
                  child: Row(
                    children: [
                      _buildFrequencyTab('Daily', HabitFrequency.daily, isDark, textPrimary, textSecondary),
                      _buildFrequencyTab('Specific Days', HabitFrequency.weekly, isDark, textPrimary, textSecondary),
                      _buildFrequencyTab('Monthly', HabitFrequency.monthly, isDark, textPrimary, textSecondary),
                    ],
                  ),
                ),

                // Specific Days Day-Picker Circles (M T W T F S S)
                if (_chosenFrequency == HabitFrequency.weekly) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildDayPickerCircle(1, 'M', isDark),
                      _buildDayPickerCircle(2, 'T', isDark),
                      _buildDayPickerCircle(3, 'W', isDark),
                      _buildDayPickerCircle(4, 'T', isDark),
                      _buildDayPickerCircle(5, 'F', isDark),
                      _buildDayPickerCircle(6, 'S', isDark),
                      _buildDayPickerCircle(7, 'S', isDark),
                    ],
                  ),
                ],

                const SizedBox(height: 22),

                // ── Routine Placement ──────────────────────────────────
                Text(
                  'ROUTINE PLACEMENT',
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.04,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildRoutinePlacementTab('Anytime', HabitTimeOfDay.anytime, isDark, textPrimary, textSecondary),
                    const SizedBox(width: 6),
                    _buildRoutinePlacementTab('Morning', HabitTimeOfDay.morning, isDark, textPrimary, textSecondary),
                    const SizedBox(width: 6),
                    _buildRoutinePlacementTab('Afternoon', HabitTimeOfDay.afternoon, isDark, textPrimary, textSecondary),
                    const SizedBox(width: 6),
                    _buildRoutinePlacementTab('Evening', HabitTimeOfDay.evening, isDark, textPrimary, textSecondary),
                  ],
                ),

                const SizedBox(height: 22),

                // ── Difficulty & XP ────────────────────────────────────
                Text(
                  'DIFFICULTY & XP',
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.04,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildDifficultyTab('Easy +15', GameConstants.xpEasy, isDark, textPrimary, textSecondary),
                    const SizedBox(width: 8),
                    _buildDifficultyTab('Medium +30', GameConstants.xpMedium, isDark, textPrimary, textSecondary),
                    const SizedBox(width: 8),
                    _buildDifficultyTab('Hard +50', GameConstants.xpHard, isDark, textPrimary, textSecondary),
                  ],
                ),

                const SizedBox(height: 22),

                // ── Reminder Toggle + Time Selector ────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'DAILY REMINDER',
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.04,
                        color: textSecondary,
                      ),
                    ),
                    Switch.adaptive(
                      value: _hasReminder,
                      activeColor: GameTheme.primary,
                      onChanged: (val) {
                        FeedbackService.lightTap();
                        setState(() => _hasReminder = val);
                      },
                    ),
                  ],
                ),
                if (_hasReminder) ...[
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: _reminderTime,
                      );
                      if (picked != null) {
                        FeedbackService.lightTap();
                        setState(() => _reminderTime = picked);
                      }
                    },
                    borderRadius: BorderRadius.circular(GameRadius.md),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: isDark ? GameTheme.darkSurfaceCard : Colors.white,
                        borderRadius: BorderRadius.circular(GameRadius.md),
                        border: Border.all(color: borderColor, width: 1.0),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _reminderTime.format(context),
                            style: TextStyle(
                              fontFamily: GameTextStyles.bodyFamily,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: textPrimary,
                            ),
                          ),
                          Icon(
                            Icons.access_time_rounded,
                            size: 18,
                            color: textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 32),

                // Submit Button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: (_titleController.text.trim().isNotEmpty && activeHabitCount < GameConstants.maxHabits)
                        ? _submit
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: GameTheme.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                      disabledForegroundColor: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(GameRadius.pill),
                      ),
                    ),
                    child: const Text(
                      'Create Habit',
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFrequencyTab(
    String label,
    HabitFrequency freq,
    bool isDark,
    Color textPrimary,
    Color textSecondary,
  ) {
    final isSelected = _chosenFrequency == freq;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          FeedbackService.lightTap();
          setState(() {
            _chosenFrequency = freq;
            _manuallySelectedFrequency = true;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? (isDark ? GameTheme.primaryLight : GameTheme.primary)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(GameRadius.md - 2),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              color: isSelected ? Colors.white : textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoutinePlacementTab(
    String label,
    HabitTimeOfDay tod,
    bool isDark,
    Color textPrimary,
    Color textSecondary,
  ) {
    final isSelected = _chosenTimeOfDay == tod;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          FeedbackService.lightTap();
          setState(() => _chosenTimeOfDay = tod);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? (isDark ? GameTheme.primaryLight : GameTheme.primary)
                : (isDark ? GameTheme.darkSurfaceCard : Colors.white),
            borderRadius: BorderRadius.circular(GameRadius.md),
            border: Border.all(
              color: isSelected
                  ? Colors.transparent
                  : (isDark ? GameTheme.darkSurfaceBorder : GameTheme.surfaceBorder),
              width: 0.8,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              color: isSelected ? Colors.white : textPrimary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryChip(
    String id,
    String name,
    IconData icon,
    List<CategoryItem> categories,
    bool isDark,
  ) {
    final matched = categories.firstWhere(
      (c) => c.id.toLowerCase() == id.toLowerCase(),
      orElse: () => categories.first,
    );
    final isSelected = _chosenCategory?.id.toLowerCase() == id.toLowerCase() ||
        (_chosenCategory == null && id == 'health');

    return Expanded(
      child: GestureDetector(
        onTap: () {
          FeedbackService.lightTap();
          setState(() {
            _chosenCategory = matched;
            _manuallySelectedCategory = true;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? (isDark ? GameTheme.primaryLight : GameTheme.primary)
                : (isDark ? GameTheme.darkSurfaceCard : Colors.white),
            borderRadius: BorderRadius.circular(GameRadius.md),
            border: Border.all(
              color: isSelected
                  ? Colors.transparent
                  : (isDark ? GameTheme.darkSurfaceBorder : GameTheme.surfaceBorder),
              width: 1.0,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected ? Colors.white : GameTheme.primary,
              ),
              const SizedBox(height: 3),
              Text(
                name,
                style: TextStyle(
                  fontFamily: GameTextStyles.bodyFamily,
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? Colors.white
                      : (isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDayPickerCircle(int dayIndex, String label, bool isDark) {
    final isSelected = _selectedDays.contains(dayIndex);
    return GestureDetector(
      onTap: () {
        FeedbackService.lightTap();
        setState(() {
          if (isSelected) {
            if (_selectedDays.length > 1) _selectedDays.remove(dayIndex);
          } else {
            _selectedDays.add(dayIndex);
          }
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isSelected
              ? (isDark ? GameTheme.primaryLight : GameTheme.primary)
              : (isDark ? GameTheme.darkSurfaceCard : Colors.white),
          border: Border.all(
            color: isSelected
                ? Colors.transparent
                : (isDark ? GameTheme.darkSurfaceBorder : GameTheme.surfaceBorder),
            width: 1.0,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
            color: isSelected
                ? Colors.white
                : (isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary),
          ),
        ),
      ),
    );
  }

  Widget _buildDifficultyTab(
    String label,
    int xp,
    bool isDark,
    Color textPrimary,
    Color textSecondary,
  ) {
    final isSelected = _chosenXp == xp;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          FeedbackService.lightTap();
          setState(() => _chosenXp = xp);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? (isDark ? GameTheme.primaryLight : GameTheme.primary)
                : (isDark ? GameTheme.darkSurfaceCard : Colors.white),
            borderRadius: BorderRadius.circular(GameRadius.md),
            border: Border.all(
              color: isSelected
                  ? Colors.transparent
                  : (isDark ? GameTheme.darkSurfaceBorder : GameTheme.surfaceBorder),
              width: 1.0,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              fontSize: 12.5,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? Colors.white : textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
