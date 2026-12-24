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
import '../../services/cloud_messaging_service.dart';
import '../../services/notification_service.dart';
import '../widgets/pawkets_button.dart';
import '../widgets/pawkets_sheet.dart';

class CreateHabitPage extends ConsumerStatefulWidget {
  final HabitFrequency initialFrequency;
  final String? initialTitle;
  final String? initialCategoryId;
  final int? initialXpReward;

  const CreateHabitPage({
    super.key,
    this.initialFrequency = HabitFrequency.daily,
    this.initialTitle,
    this.initialCategoryId,
    this.initialXpReward,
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
  final FocusNode _titleFocusNode = FocusNode();
  late final TextEditingController _notesController;
  late HabitFrequency _chosenFrequency;
  HabitTimeOfDay _chosenTimeOfDay = HabitTimeOfDay.anytime;
  CategoryItem? _chosenCategory;
  bool _manuallySelectedCategory = false;
  bool _manuallySelectedFrequency = false;
  bool _manuallySelectedDifficulty = false;
  int _chosenXp = GameConstants.xpMedium;
  final List<int> _selectedDays = [1, 2, 3, 4, 5];
  bool _hasReminder = false;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 8, minute: 0);
  int _suggestionsPage = 0;
  String? _titleError;
  bool _showAdvanced = false;
  bool _isSubmitting = false;

  bool get _hasUnsavedInput => _titleController.text.trim().isNotEmpty;

  void _requestExit() {
    if (!_hasUnsavedInput) {
      Navigator.pop(context);
      return;
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    GameTheme.showSmoothDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: GameTheme.surfaceOf(isDark),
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
            color: GameTheme.textSecondaryOf(isDark),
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
            child: const Text(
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
      if (!_manuallySelectedFrequency && detectedFreq != null) {
        _chosenFrequency = detectedFreq;
      }

      if (!_manuallySelectedCategory && detectedCat != null) {
        _chosenCategory = detectedCat;
      }
    });

    if (!_manuallySelectedCategory && detectedCat == null) {
      _autoDetectCategoryAndDifficulty(val);
    } else if (!_manuallySelectedDifficulty) {
      _autoDetectCategoryAndDifficulty(val);
    }
  }

  void _applyRitualStarter(Map<String, dynamic> starter) {
    final title = starter['title'] as String;
    final catId = (starter['categoryId'] as String).toLowerCase();
    final categories = ref.read(categoriesProvider);
    final found = categories
        .where(
          (c) =>
              c.id.toLowerCase() == catId || c.name.toLowerCase() == catId,
        )
        .firstOrNull;

    HabitTimeOfDay routinePlacement = HabitTimeOfDay.anytime;
    final tLower = title.toLowerCase();
    if (tLower.contains('morning') ||
        tLower.contains('water') ||
        tLower.contains('stretch')) {
      routinePlacement = HabitTimeOfDay.morning;
    } else if (tLower.contains('deep work') || tLower.contains('walk')) {
      routinePlacement = HabitTimeOfDay.afternoon;
    } else if (tLower.contains('read') ||
        tLower.contains('reflect') ||
        tLower.contains('meditate')) {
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
      title: 'Habit Templates',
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
          const SizedBox(height: 20),
          ...HabitTemplates.templates.map((template) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final primaryCol = GameTheme.primaryOf(isDark);
            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: GameTheme.surfaceOf(isDark),
                borderRadius: BorderRadius.circular(GameRadius.xl),
                border: Border.all(
                  color: GameTheme.borderOf(isDark),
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
                          color: primaryCol.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(GameRadius.sm),
                        ),
                        child: Text(
                          '${template.habits.length} habits',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: primaryCol,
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
                      color: GameTheme.textSecondaryOf(isDark),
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
                            color: GameTheme.surfaceElevatedOf(isDark),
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
    _titleController = TextEditingController(text: widget.initialTitle);
    _notesController = TextEditingController();
    _chosenFrequency = widget.initialFrequency;
    // A non-default seed (e.g. Monthly from the Habits tab) counts as a
    // deliberate choice: the title parser must not override it.
    _manuallySelectedFrequency =
        widget.initialFrequency != HabitFrequency.daily;
    if (widget.initialXpReward != null) {
      _chosenXp = widget.initialXpReward!;
      _manuallySelectedDifficulty = true;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _titleFocusNode.requestFocus();
      if (widget.initialCategoryId != null) {
        final categories = ref.read(categoriesProvider);
        final found = categories
            .where(
              (c) =>
                  c.id.toLowerCase() == widget.initialCategoryId!.toLowerCase(),
            )
            .firstOrNull;
        if (found != null) {
          setState(() {
            _chosenCategory = found;
            _manuallySelectedCategory = true;
          });
        }
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _titleFocusNode.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _autoDetectCategoryAndDifficulty(String title) {
    final lower = title.toLowerCase().trim();
    if (lower.isEmpty) return;

    final categories = ref.read(categoriesProvider);

    // 1. Category Detection
    if (!_manuallySelectedCategory) {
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
          lower.contains('yoga') ||
          lower.contains('plank') ||
          lower.contains('lift') ||
          lower.contains('weights') ||
          lower.contains('train') ||
          lower.contains('steps')) {
        matchedId = 'fitness';
      } else if (lower.contains('water') ||
          lower.contains('drink') ||
          lower.contains('hydrate') ||
          lower.contains('sleep') ||
          lower.contains('vitamin') ||
          lower.contains('fruit') ||
          lower.contains('vegetable') ||
          lower.contains('veggie') ||
          lower.contains('medicine') ||
          lower.contains('diet') ||
          lower.contains('sugar') ||
          lower.contains('teeth') ||
          lower.contains('floss') ||
          lower.contains('brush') ||
          lower.contains('sun') ||
          lower.contains('skin') ||
          lower.contains('meal') ||
          lower.contains('healthy')) {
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
          lower.contains('learn') ||
          lower.contains('course') ||
          lower.contains('lesson') ||
          lower.contains('assignment') ||
          lower.contains('homework') ||
          lower.contains('flashcard') ||
          lower.contains('language')) {
        matchedId = 'focus';
      } else if (lower.contains('meditat') ||
          lower.contains('breath') ||
          lower.contains('journal') ||
          lower.contains('gratitude') ||
          lower.contains('calm') ||
          lower.contains('peace') ||
          lower.contains('reflect') ||
          lower.contains('mind') ||
          lower.contains('pray') ||
          lower.contains('unwind') ||
          lower.contains('relax')) {
        matchedId = 'mind';
      } else if (lower.contains('wake') ||
          lower.contains('bed') ||
          lower.contains('clean') ||
          lower.contains('tidy') ||
          lower.contains('organize') ||
          lower.contains('screen time') ||
          lower.contains('quit') ||
          lower.contains('no junk') ||
          lower.contains('routine') ||
          lower.contains('discipline') ||
          lower.contains('cold shower') ||
          lower.contains('save') ||
          lower.contains('budget') ||
          lower.contains('chore')) {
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

    // 2. Difficulty Auto-Detection
    if (!_manuallySelectedDifficulty) {
      int? matchedXp;

      // Hard indicators (+50 XP):
      if (lower.contains('marathon') ||
          lower.contains('10km') ||
          lower.contains('10 km') ||
          lower.contains('15km') ||
          lower.contains('20km') ||
          lower.contains('half marathon') ||
          lower.contains('100 pushup') ||
          lower.contains('50 pushup') ||
          lower.contains('cold shower') ||
          lower.contains('2 hour') ||
          lower.contains('3 hour') ||
          lower.contains('4 hour') ||
          lower.contains('2h') ||
          lower.contains('3h') ||
          lower.contains('4h') ||
          lower.contains('90 min') ||
          lower.contains('120 min') ||
          lower.contains('heavy lift') ||
          lower.contains('no sugar') ||
          lower.contains('fasting') ||
          lower.contains('fast 16') ||
          lower.contains('fast 24') ||
          lower.contains('quit smoking') ||
          lower.contains('hard') ||
          lower.contains('intense')) {
        matchedXp = GameConstants.xpHard;
      }
      // Easy indicators (+15 XP):
      else if (lower.contains('water') ||
          lower.contains('glass') ||
          lower.contains('hydrate') ||
          lower.contains('vitamin') ||
          lower.contains('pill') ||
          lower.contains('teeth') ||
          lower.contains('brush') ||
          lower.contains('floss') ||
          lower.contains('make bed') ||
          lower.contains('stretch') ||
          lower.contains('breathe') ||
          lower.contains('1 min') ||
          lower.contains('2 min') ||
          lower.contains('5 min') ||
          lower.contains('5 pages') ||
          lower.contains('10 pages') ||
          lower.contains('1 page') ||
          lower.contains('quick') ||
          lower.contains('easy') ||
          lower.contains('smile') ||
          lower.contains('sunlight') ||
          lower.contains('weigh')) {
        matchedXp = GameConstants.xpEasy;
      }
      // Medium indicators (+30 XP): standard default or moderate habits
      else if (lower.contains('gym') ||
          lower.contains('workout') ||
          lower.contains('run') ||
          lower.contains('jog') ||
          lower.contains('walk') ||
          lower.contains('yoga') ||
          lower.contains('read') ||
          lower.contains('study') ||
          lower.contains('journal') ||
          lower.contains('meditat') ||
          lower.contains('code') ||
          lower.contains('write') ||
          lower.contains('20 min') ||
          lower.contains('30 min') ||
          lower.contains('45 min') ||
          lower.contains('medium')) {
        matchedXp = GameConstants.xpMedium;
      }

      if (matchedXp != null && matchedXp != _chosenXp) {
        setState(() {
          _chosenXp = matchedXp!;
        });
      }
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    _isSubmitting = true;
    final text = SecurityUtils.sanitizeText(
      _titleController.text,
      maxLength: 80,
    );
    if (text.isEmpty) {
      _isSubmitting = false;
      setState(() {
        _titleError = 'Habit title is required';
      });
      return;
    }

    final currentHabits = ref.read(habitsProvider);
    if (currentHabits.where((h) => !h.isArchived).length >=
        GameConstants.maxHabits) {
      _isSubmitting = false;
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

    if (!success) {
      _isSubmitting = false;
      return;
    }

    final storage = ref.read(storageServiceProvider);
    // Captured before the awaits below - the page can be closed while the
    // notification permission dialog is open.
    final messenger = ScaffoldMessenger.of(context);
    if (_hasReminder) {
      final timeStr =
          '${_reminderTime.hour.toString().padLeft(2, '0')}:${_reminderTime.minute.toString().padLeft(2, '0')}';
      await storage.saveDailyReminders(true);
      await storage.saveDailyReminderTime(timeStr);
      await NotificationService.requestPermission();
      await CloudMessagingService.requestNotificationPermission();
    }

    NotificationService.refreshDailyReminder(
      remindersEnabled: storage.loadDailyReminders(),
      reminderTime: storage.loadDailyReminderTime(),
      habits: ref.read(habitsProvider),
    ).catchError((e) => debugPrint('Reminder refresh error: $e'));

    if (!mounted) return;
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
    final borderColor = GameTheme.borderOf(isDark);
    final textPrimary = GameTheme.textPrimaryOf(isDark);
    final textSecondary = GameTheme.textSecondaryOf(isDark);
    final primaryCol = GameTheme.primaryOf(isDark);
    final onPrimaryCol = GameTheme.onPrimaryOf(isDark);

    final categories = ref.watch(categoriesProvider);
    final habits = ref.watch(habitsProvider);
    final activeHabitCount = habits.where((h) => !h.isArchived).length;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _requestExit();
      },
      child: Scaffold(
        backgroundColor: GameTheme.canvasOf(isDark),
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          backgroundColor: GameTheme.canvasOf(isDark),
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 20,
              color: textPrimary,
            ),
            tooltip: 'Back',
            onPressed: () {
              FeedbackService.lightTap();
              _requestExit();
            },
          ),
          title: Text(
            'New Habit',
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
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton.icon(
                onPressed: _showCuratedBundlesSheet,
                icon: Icon(
                  Icons.dashboard_customize_outlined,
                  size: 16,
                  color: primaryCol,
                ),
                label: Text(
                  'Templates',
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: primaryCol,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              28 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Habit Name Input
                TextField(
                  controller: _titleController,
                  focusNode: _titleFocusNode,
                  scrollPadding: const EdgeInsets.only(bottom: 160),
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
                    fillColor: GameTheme.surfaceOf(isDark),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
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
                      borderSide: BorderSide(color: primaryCol, width: 1.8),
                    ),
                  ),
                  textInputAction: TextInputAction.next,
                  onChanged: _onTitleChanged,
                ),

                const SizedBox(height: 12),

                // Notes Input
                TextField(
                  controller: _notesController,
                  scrollPadding: const EdgeInsets.only(bottom: 160),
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
                    fillColor: GameTheme.surfaceOf(isDark),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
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
                      borderSide: BorderSide(color: primaryCol, width: 1.8),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // ── Paginated Suggestions with Heading ─────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                      'SUGGESTIONS',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: textSecondary,
                      ),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: _suggestionsPage > 0
                              ? () => setState(() => _suggestionsPage--)
                              : null,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.chevron_left_rounded,
                              size: 18,
                              color: _suggestionsPage > 0
                                  ? textPrimary
                                  : textSecondary.withValues(alpha: 0.35),
                            ),
                          ),
                        ),
                        Text(
                          '${_suggestionsPage + 1}/${(_ritualStarters.length / 3).ceil()}',
                          style: GameTextStyles.monoNumber(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: textSecondary,
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: (_suggestionsPage + 1) * 3 < _ritualStarters.length
                              ? () => setState(() => _suggestionsPage++)
                              : null,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: (_suggestionsPage + 1) * 3 < _ritualStarters.length
                                  ? textPrimary
                                  : textSecondary.withValues(alpha: 0.35),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Wrap(
                    key: ValueKey(_suggestionsPage),
                    spacing: 8,
                    runSpacing: 8,
                    children: _ritualStarters
                        .skip(_suggestionsPage * 3)
                        .take(3)
                        .map((starter) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(GameRadius.pill),
                          onTap: () => _applyRitualStarter(starter),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: GameTheme.surfaceOf(isDark),
                              borderRadius:
                                  BorderRadius.circular(GameRadius.pill),
                              border: Border.all(
                                color: borderColor,
                                width: 1.0,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  starter['icon'] as IconData,
                                  size: 15,
                                  color: primaryCol,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                  starter['title'] as String,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: GameTextStyles.bodyFamily,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: textPrimary,
                                  ),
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

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: GameTheme.surfaceOf(isDark),
                    borderRadius: BorderRadius.circular(GameRadius.lg),
                    border: Border.all(color: borderColor, width: 0.8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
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
                    _buildCategoryChip(
                      'health',
                      'Health',
                      Icons.spa_rounded,
                      categories,
                      isDark,
                    ),
                    const SizedBox(width: 8),
                    _buildCategoryChip(
                      'focus',
                      'Focus',
                      Icons.menu_book_rounded,
                      categories,
                      isDark,
                    ),
                    const SizedBox(width: 8),
                    _buildCategoryChip(
                      'mind',
                      'Mind',
                      Icons.self_improvement_rounded,
                      categories,
                      isDark,
                    ),
                    const SizedBox(width: 8),
                    _buildCategoryChip(
                      'fitness',
                      'Fitness',
                      Icons.directions_run_rounded,
                      categories,
                      isDark,
                    ),
                  ],
                ),

                const SizedBox(height: 16),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    FeedbackService.lightTap();
                    setState(() => _showAdvanced = !_showAdvanced);
                  },
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'More options',
                          style: TextStyle(
                            fontFamily: GameTextStyles.bodyFamily,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: GameTheme.primaryOf(isDark),
                          ),
                        ),
                      ),
                      Flexible(
                        child: Text(
                          '${_chosenTimeOfDay.label} ? +$_chosenXp XP',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: GameTextStyles.bodyFamily,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: textSecondary,
                          ),
                        ),
                      ),
                      AnimatedRotation(
                        turns: _showAdvanced ? 0.5 : 0.0,
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOutCubic,
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 20,
                          color: textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_showAdvanced) ...[
                const SizedBox(height: 18),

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
                  height: 44,
                  decoration: BoxDecoration(
                    color: GameTheme.surfaceElevatedOf(isDark),
                    borderRadius: BorderRadius.circular(GameRadius.lg),
                    border: Border.all(color: borderColor, width: 0.8),
                  ),
                  padding: const EdgeInsets.all(4),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final pillWidth = constraints.maxWidth / 3;
                      final selectedIndex = _chosenFrequency.index;
                      final primaryCol = GameTheme.primaryOf(isDark);
                      final onPrimaryCol = GameTheme.onPrimaryOf(isDark);

                      return Stack(
                        children: [
                          AnimatedPositioned(
                            duration: const Duration(milliseconds: 240),
                            curve: Curves.easeOutCubic,
                            left: selectedIndex * pillWidth,
                            top: 0,
                            width: pillWidth,
                            height: 36,
                            child: Container(
                              decoration: BoxDecoration(
                                color: primaryCol,
                                borderRadius:
                                    BorderRadius.circular(GameRadius.md),
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              for (final entry in const [
                                (HabitFrequency.daily, 'Daily'),
                                (HabitFrequency.weekly, 'Specific Days'),
                                (HabitFrequency.monthly, 'Monthly'),
                              ])
                                Expanded(
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () {
                                      FeedbackService.lightTap();
                                      setState(() {
                                        _chosenFrequency = entry.$1;
                                        _manuallySelectedFrequency = true;
                                      });
                                    },
                                    child: Container(
                                      height: 36,
                                      alignment: Alignment.center,
                                      child: AnimatedDefaultTextStyle(
                                        duration:
                                            const Duration(milliseconds: 180),
                                        style: TextStyle(
                                          fontFamily: GameTextStyles.bodyFamily,
                                          fontSize: 12.5,
                                          fontWeight: _chosenFrequency == entry.$1
                                              ? FontWeight.w700
                                              : FontWeight.w600,
                                          color: _chosenFrequency == entry.$1
                                              ? onPrimaryCol
                                              : textSecondary,
                                        ),
                                        child: Text(entry.$2),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),

                // Specific Days Day-Picker Circles (M T W T F S S)
                // Expanded cells (not 7 fixed 38dp circles in a
                // spaceBetween Row, which overflowed at 320dp): each
                // circle sizes to its cell, capped at 48dp on wide screens.
                if (_chosenFrequency == HabitFrequency.weekly) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      for (var day = 1; day <= 7; day++)
                        Expanded(
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                maxWidth: 48,
                                maxHeight: 48,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                ),
                                child: _buildDayPickerCircle(
                                  day,
                                  const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][day - 1],
                                  isDark,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],

                const SizedBox(height: 18),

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
                    _buildRoutinePlacementTab(
                      'Anytime',
                      HabitTimeOfDay.anytime,
                      isDark,
                      textPrimary,
                      textSecondary,
                    ),
                    const SizedBox(width: 6),
                    _buildRoutinePlacementTab(
                      'Morning',
                      HabitTimeOfDay.morning,
                      isDark,
                      textPrimary,
                      textSecondary,
                    ),
                    const SizedBox(width: 6),
                    _buildRoutinePlacementTab(
                      'Noon',
                      HabitTimeOfDay.afternoon,
                      isDark,
                      textPrimary,
                      textSecondary,
                    ),
                    const SizedBox(width: 6),
                    _buildRoutinePlacementTab(
                      'Evening',
                      HabitTimeOfDay.evening,
                      isDark,
                      textPrimary,
                      textSecondary,
                    ),
                  ],
                ),

                const SizedBox(height: 18),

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
                    _buildDifficultyTab(
                      'Easy',
                      '+ 15 XP',
                      GameConstants.xpEasy,
                      isDark,
                      textPrimary,
                      textSecondary,
                    ),
                    const SizedBox(width: 8),
                    _buildDifficultyTab(
                      'Medium',
                      '+ 30 XP',
                      GameConstants.xpMedium,
                      isDark,
                      textPrimary,
                      textSecondary,
                    ),
                    const SizedBox(width: 8),
                    _buildDifficultyTab(
                      'Hard',
                      '+ 50 XP',
                      GameConstants.xpHard,
                      isDark,
                      textPrimary,
                      textSecondary,
                    ),
                  ],
                ),
                ],

                const SizedBox(height: 18),

                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ── Reminder Toggle + Time Selector ────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                      'DAILY REMINDER',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.04,
                        color: textSecondary,
                      ),
                      ),
                    ),
                    Switch.adaptive(
                      value: _hasReminder,
                      activeThumbColor: primaryCol,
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: GameTheme.surfaceOf(isDark),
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

                // Submit Button (Warm Terracotta & Oat Tokens)
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: (_titleController.text.trim().isNotEmpty &&
                            activeHabitCount < GameConstants.maxHabits)
                        ? _submit
                        : null,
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
                const SizedBox(height: 28),
              ],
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
    final primaryCol = GameTheme.primaryOf(isDark);
    final onPrimaryCol = GameTheme.onPrimaryOf(isDark);

    return Expanded(
      child: GestureDetector(
        onTap: () {
          FeedbackService.lightTap();
          setState(() => _chosenTimeOfDay = tod);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? primaryCol : GameTheme.surfaceOf(isDark),
            borderRadius: BorderRadius.circular(GameRadius.md),
            border: Border.all(
              color:
                  isSelected ? Colors.transparent : GameTheme.borderOf(isDark),
              width: 0.8,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? onPrimaryCol : textPrimary,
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
    final primaryCol = GameTheme.primaryOf(isDark);
    final onPrimaryCol = GameTheme.onPrimaryOf(isDark);

    return Expanded(
      child: GestureDetector(
        onTap: () {
          FeedbackService.lightTap();
          setState(() {
            _chosenCategory = matched;
            _manuallySelectedCategory = true;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? primaryCol : GameTheme.surfaceOf(isDark),
            borderRadius: BorderRadius.circular(GameRadius.md),
            border: Border.all(
              color:
                  isSelected ? Colors.transparent : GameTheme.borderOf(isDark),
              width: 1.0,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected ? onPrimaryCol : primaryCol,
              ),
              const SizedBox(height: 3),
              Text(
                name,
                style: TextStyle(
                  fontFamily: GameTextStyles.bodyFamily,
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? onPrimaryCol
                      : GameTheme.textPrimaryOf(isDark),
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
    final primaryCol = GameTheme.primaryOf(isDark);
    final onPrimaryCol = GameTheme.onPrimaryOf(isDark);

    return AspectRatio(
      aspectRatio: 1,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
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
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isSelected ? primaryCol : GameTheme.surfaceOf(isDark),
          border: Border.all(
            color: isSelected ? Colors.transparent : GameTheme.borderOf(isDark),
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
            color: isSelected ? onPrimaryCol : GameTheme.textPrimaryOf(isDark),
          ),
        ),
        ),
      ),
    );
  }

  Widget _buildDifficultyTab(
    String title,
    String subtitle,
    int xp,
    bool isDark,
    Color textPrimary,
    Color textSecondary,
  ) {
    final isSelected = _chosenXp == xp;

    Color bg;
    Color border;
    Color fg;

    if (isSelected) {
      if (xp == GameConstants.xpEasy) {
        // Easy: Light Green
        bg = isDark ? const Color(0xFF1B3828) : const Color(0xFFE8F5E9);
        border = isDark ? const Color(0xFF2E7D32) : const Color(0xFF81C784);
        fg = isDark ? const Color(0xFF86EFAC) : const Color(0xFF1B5E20);
      } else if (xp == GameConstants.xpMedium) {
        // Medium: Light Yellow
        bg = isDark ? const Color(0xFF382E14) : const Color(0xFFFEF9C3);
        border = isDark ? const Color(0xFFCA8A04) : const Color(0xFFFACC15);
        fg = isDark ? const Color(0xFFFDE047) : const Color(0xFF854D0E);
      } else {
        // Hard: Light Red
        bg = isDark ? const Color(0xFF381A1A) : const Color(0xFFFEE2E2);
        border = isDark ? const Color(0xFFDC2626) : const Color(0xFFF87171);
        fg = isDark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B);
      }
    } else {
      bg = GameTheme.surfaceOf(isDark);
      border = GameTheme.borderOf(isDark);
      fg = textSecondary;
    }

    return Expanded(
      child: GestureDetector(
        onTap: () {
          FeedbackService.lightTap();
          setState(() {
            _chosenXp = xp;
            _manuallySelectedDifficulty = true;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(GameRadius.md),
            border: Border.all(
              color: border,
              width: isSelected ? 1.4 : 1.0,
            ),
          ),
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontFamily: GameTextStyles.bodyFamily,
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: fg,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontFamily: GameTextStyles.monoFamily,
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: fg.withValues(alpha: isSelected ? 0.92 : 0.75),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
