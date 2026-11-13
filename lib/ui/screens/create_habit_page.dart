import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/habit.dart';
import '../../core/constants/game_constants.dart';
import '../../core/theme/game_theme.dart';
import '../../providers/app_providers.dart';
import 'premium_screen.dart';
import '../widgets/app_page_route.dart';

class CreateHabitPage extends ConsumerStatefulWidget {
  final HabitFrequency initialFrequency;
  final Habit? habitToEdit;

  const CreateHabitPage({
    super.key,
    this.initialFrequency = HabitFrequency.daily,
    this.habitToEdit,
  });

  @override
  ConsumerState<CreateHabitPage> createState() => _CreateHabitPageState();
}

class _CreateHabitPageState extends ConsumerState<CreateHabitPage> {
  late final TextEditingController _titleController;
  late HabitFrequency _chosenFrequency;
  CategoryItem? _chosenCategory;
  bool _manuallySelectedCategory = false;
  int _chosenXp = GameConstants.xpMedium;
  String? _titleError;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.habitToEdit?.title ?? '');
    _chosenFrequency = widget.habitToEdit?.frequency ?? widget.initialFrequency;
    _chosenCategory = widget.habitToEdit?.category;
    _chosenXp = widget.habitToEdit?.xpReward ?? GameConstants.xpMedium;
    _manuallySelectedCategory = widget.habitToEdit != null;
  }

  @override
  void dispose() {
    _titleController.dispose();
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
      final found = categories.where((c) => c.id.toLowerCase() == matchedId).firstOrNull;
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

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            final isDark = Theme.of(dialogCtx).brightness == Brightness.dark;
            final surface = isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard;
            final textCol = isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary;
            final border = isDark ? GameTheme.darkSurfaceBorder : GameTheme.lightSurfaceBorder;

            return AlertDialog(
              backgroundColor: surface,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Text(
                'New Custom Category',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: textCol,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CATEGORY NAME',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary,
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
                      hintStyle: const TextStyle(color: GameTheme.textMuted),
                      errorText: categoryError,
                      filled: true,
                      fillColor: isDark ? GameTheme.darkSurface : GameTheme.lightBackground,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: categoryError != null ? GameTheme.accentRuby : border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: categoryError != null ? GameTheme.accentRuby : GameTheme.primary, width: 1.5),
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
                      color: isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: availableColors.map((color) {
                      final isCurrent = selectedColor == color;
                      return GestureDetector(
                        onTap: () {
                          setDialogState(() => selectedColor = color);
                        },
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isCurrent ? Colors.white : Colors.transparent,
                              width: 2.5,
                            ),
                          ),
                          child: isCurrent
                              ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel', style: TextStyle(color: GameTheme.textMuted)),
                ),
                ElevatedButton(
                  onPressed: () {
                    final name = nameController.text.trim();
                    if (name.isEmpty) {
                      setDialogState(() => categoryError = 'Category name is required');
                      return;
                    }
                    ref.read(categoriesProvider.notifier).addCustomCategory(name, selectedColor);
                    final updatedList = ref.read(categoriesProvider);
                    final created = updatedList.firstWhere(
                      (c) => c.name.toLowerCase() == name.toLowerCase(),
                      orElse: () => updatedList.last,
                    );
                    setState(() => _chosenCategory = created);
                    Navigator.pop(ctx);
                    if (mounted) {
                      ScaffoldMessenger.of(context).hideCurrentSnackBar();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          content: Row(
                            children: [
                              const Icon(Icons.check_circle_rounded, color: GameTheme.accentEmerald, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text('Custom category "$name" created.'),
                              ),
                            ],
                          ),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    }
                  },
                  child: const Text('Add Category'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _submit() {
    final textValue = _titleController.text.trim();
    if (textValue.isEmpty) {
      setState(() {
        _titleError = 'Quest title is required';
      });
      return;
    }

    final allCategories = ref.read(categoriesProvider);
    final categoryToUse = _chosenCategory ?? allCategories.first;

    final editing = widget.habitToEdit;
    if (editing != null) {
      ref.read(habitsProvider.notifier).updateHabit(
            id: editing.id,
            title: textValue,
            category: categoryToUse,
            frequency: _chosenFrequency,
            xpReward: _chosenXp,
          );
    } else {
      final success = ref.read(habitsProvider.notifier).addHabit(
            title: textValue,
            category: categoryToUse,
            frequency: _chosenFrequency,
            xpReward: _chosenXp,
          );

      if (!success) {
        _showProLimitDialog();
        return;
      }
    }

    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: GameTheme.accentEmerald, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(editing != null
                  ? 'Habit updated successfully.'
                  : 'Quest created! "$textValue" is ready to track.'),
            ),
          ],
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showProLimitDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            'Free Limit Reached',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 18,
              color: GameTheme.accentGold,
            ),
          ),
          content: Text(
            'Free accounts can track up to ${GameConstants.maxFreeHabits} active habits. Upgrade to Pro for unlimited habits, exclusive pet species, and streak shields.',
            style: TextStyle(
              color: isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary,
              fontSize: 13,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Later', style: TextStyle(color: GameTheme.textMuted)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  AppPageRoute(page: const PremiumScreen()),
                );
              },
              child: const Text('View Pro'),
            ),
          ],
        );
      },
    );
  }

  void _showCustomCategoryProDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            'Pro Feature',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 18,
              color: GameTheme.accentGold,
            ),
          ),
          content: Text(
            'Custom categories with personalized colors are exclusive to Pawkets Pro members. Upgrade to organize unlimited habit quests your own way.',
            style: TextStyle(
              color: isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary,
              fontSize: 13,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: GameTheme.textMuted)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  AppPageRoute(page: const PremiumScreen()),
                );
              },
              child: const Text('Unlock Pro'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard;
    final borderColor = isDark ? GameTheme.darkSurfaceBorder : GameTheme.lightSurfaceBorder;
    final textPrimary = isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary;
    final textSecondary = isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary;

    final categories = ref.watch(categoriesProvider);
    final activeCategory = _chosenCategory ?? categories.first;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + MediaQuery.of(context).viewInsets.bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with Back Button
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    widget.habitToEdit != null ? 'Edit Habit' : 'New Habit Quest',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                      color: textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Habit Title Input
              Text(
                'Habit Title',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _titleController,
                autofocus: true,
                maxLength: 45,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                onChanged: (val) {
                  setState(() {
                    if (_titleError != null && val.trim().isNotEmpty) {
                      _titleError = null;
                    }
                  });
                  _autoDetectCategory(val);
                },
                style: TextStyle(color: textPrimary),
                decoration: InputDecoration(
                  hintText: 'e.g., Read 20 pages',
                  hintStyle: const TextStyle(color: GameTheme.textMuted),
                  errorText: _titleError,
                  counterText: '',
                  filled: true,
                  fillColor: surfaceColor,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: _titleError != null ? GameTheme.accentRuby : borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: _titleError != null ? GameTheme.accentRuby : GameTheme.primary, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Frequency Section (Today, Weekly, Monthly)
              Text(
                'Frequency',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: HabitFrequency.values.map((freq) {
                  final isSelected = _chosenFrequency == freq;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => setState(() => _chosenFrequency = freq),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSelected ? GameTheme.primary : surfaceColor,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isSelected ? GameTheme.primary : borderColor,
                            ),
                          ),
                          child: Text(
                            freq.displayName,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: isSelected ? Colors.white : textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // Category Selector with Custom Category Button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'CATEGORY',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: textSecondary,
                    ),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () {
                      final profile = ref.read(profileProvider);
                      if (!profile.isPro) {
                        _showCustomCategoryProDialog();
                      } else {
                        _showAddCustomCategoryDialog();
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      child: Row(
                        children: const [
                          Icon(Icons.add_rounded, size: 16, color: GameTheme.primary),
                          SizedBox(width: 4),
                          Text(
                            'Add Custom',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: GameTheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ...categories.map((cat) {
                    final isSelected = activeCategory.id == cat.id;
                    return ChoiceChip(
                      label: Text(
                        cat.name.toUpperCase(),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isSelected ? Colors.white : textPrimary,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: cat.color,
                      backgroundColor: surfaceColor,
                      side: BorderSide(
                        color: isSelected ? cat.color : borderColor,
                      ),
                      onSelected: (val) {
                        if (val) {
                          setState(() {
                            _chosenCategory = cat;
                            _manuallySelectedCategory = true;
                          });
                        }
                      },
                    );
                  }),
                ],
              ),
              const SizedBox(height: 20),

              // Difficulty & XP Reward
              Text(
                'DIFFICULTY & XP REWARD',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _buildXpOption(
                    label: 'Easy',
                    xp: GameConstants.xpEasy,
                    isSelected: _chosenXp == GameConstants.xpEasy,
                    surfaceColor: surfaceColor,
                    borderColor: borderColor,
                    textSecondary: textSecondary,
                    onTap: () => setState(() => _chosenXp = GameConstants.xpEasy),
                  ),
                  const SizedBox(width: 8),
                  _buildXpOption(
                    label: 'Medium',
                    xp: GameConstants.xpMedium,
                    isSelected: _chosenXp == GameConstants.xpMedium,
                    surfaceColor: surfaceColor,
                    borderColor: borderColor,
                    textSecondary: textSecondary,
                    onTap: () => setState(() => _chosenXp = GameConstants.xpMedium),
                  ),
                  const SizedBox(width: 8),
                  _buildXpOption(
                    label: 'Hard',
                    xp: GameConstants.xpHard,
                    isSelected: _chosenXp == GameConstants.xpHard,
                    surfaceColor: surfaceColor,
                    borderColor: borderColor,
                    textSecondary: textSecondary,
                    onTap: () => setState(() => _chosenXp = GameConstants.xpHard),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // Submit Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _titleController.text.trim().isEmpty ? null : _submit,
                  child: Text(widget.habitToEdit != null ? 'Save Changes' : 'Save Habit'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildXpOption({
    required String label,
    required int xp,
    required bool isSelected,
    required Color surfaceColor,
    required Color borderColor,
    required Color textSecondary,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? GameTheme.accentGold.withValues(alpha: 0.12) : surfaceColor,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? GameTheme.accentGold : borderColor,
              width: 1.2,
            ),
          ),
          child: Column(
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? GameTheme.accentGold : textSecondary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '+$xp XP',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: isSelected ? GameTheme.accentGold : GameTheme.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
