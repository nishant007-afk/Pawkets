import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/app_providers.dart';
import '../../models/habit.dart';
import '../../core/constants/game_constants.dart';
import '../../core/theme/game_theme.dart';
import '../widgets/habit_card.dart';
import '../widgets/pet_evolution_dialog.dart';
import 'create_habit_page.dart';
import '../../services/feedback_service.dart';

class HabitsScreen extends ConsumerStatefulWidget {
  final VoidCallback onNavigateToPro;

  const HabitsScreen({
    super.key,
    required this.onNavigateToPro,
  });

  @override
  ConsumerState<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends ConsumerState<HabitsScreen> {
  HabitFrequency _selectedFrequency = HabitFrequency.daily;
  CategoryItem? _selectedCategory;

  void _navigateToCreateHabit() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CreateHabitPage(initialFrequency: _selectedFrequency),
      ),
    );
  }

  void _handleHabitToggle(Habit habit) async {
    final wasCompleted = habit.isCompletedToday;
    if (!wasCompleted) {
      FeedbackService.questComplete();
    } else {
      FeedbackService.lightTap();
    }
    final levelUpEvent = ref.read(habitsProvider.notifier).toggleHabit(
          habit.id,
          commitLevelUpImmediately: false,
        );

    if (!wasCompleted && mounted) {
      final petName = ref.read(petProvider).name;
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
                child: Text('Quest completed! +${habit.xpReward} XP added to $petName.'),
              ),
            ],
          ),
          duration: const Duration(seconds: 2),
        ),
      );

      if (levelUpEvent != null && mounted) {
        FeedbackService.levelUp();
        await PetEvolutionDialog.show(
          context,
          pet: levelUpEvent.resultingPet,
          event: levelUpEvent,
        );
        if (mounted) {
          ref.read(petProvider.notifier).commitPendingPet(levelUpEvent.resultingPet);
        }
      }
    }
  }

  void _handleHabitDelete(Habit habit) {
    ref.read(habitsProvider.notifier).deleteHabit(habit.id);
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        content: Text('Quest "${habit.title}" deleted.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final habits = ref.watch(habitsProvider);
    final profile = ref.watch(profileProvider);
    final allCategories = ref.watch(categoriesProvider);

    final frequencyHabits = habits.where((h) => h.frequency == _selectedFrequency).toList();

    final filtered = _selectedCategory == null
        ? frequencyHabits
        : frequencyHabits.where((h) => h.category.id == _selectedCategory!.id).toList();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary;
    final textSecondary = isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary;
    final surfaceColor = isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard;
    final containerBg = isDark ? GameTheme.darkSurface : GameTheme.lightSurface;
    final borderColor = isDark ? GameTheme.darkSurfaceBorder : GameTheme.lightSurfaceBorder;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // In-Page Large Title Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Quests',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.6,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        profile.isPro
                            ? 'Pro Active : Unlimited Quests & Custom Categories'
                            : '${habits.length} / ${GameConstants.maxFreeHabits} Habits Used',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: profile.isPro
                              ? (isDark ? GameTheme.accentGold : const Color(0xFFB45309))
                              : textSecondary,
                        ),
                      ),
                    ],
                  ),
                  if (profile.isPro)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: GameTheme.accentGold.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: isDark ? GameTheme.accentGold : const Color(0xFFD97706),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.workspace_premium_rounded, size: 14, color: GameTheme.accentGold),
                          const SizedBox(width: 3),
                          Text(
                            'PRO',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w900,
                              color: isDark ? GameTheme.accentGold : const Color(0xFFD97706),
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: widget.onNavigateToPro,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: GameTheme.accentGold.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: isDark ? GameTheme.accentGold : const Color(0xFFD97706),
                          ),
                        ),
                        child: Text(
                          'PRO',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: isDark ? GameTheme.accentGold : const Color(0xFFD97706),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),

              // Frequency Segmented Control (Today | Weekly | Monthly)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: containerBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  children: HabitFrequency.values.map((freq) {
                    final isSelected = _selectedFrequency == freq;
                    return Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(6),
                        onTap: () => setState(() => _selectedFrequency = freq),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSelected ? surfaceColor : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                            boxShadow: isSelected && !isDark
                                ? [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.04),
                                      blurRadius: 4,
                                      offset: const Offset(0, 1),
                                    ),
                                  ]
                                : null,
                            border: isSelected ? Border.all(color: borderColor) : null,
                          ),
                          child: Text(
                            freq.displayName,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                              color: isSelected ? textPrimary : GameTheme.textMuted,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 14),

              // Category Filter Pills
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const ClampingScrollPhysics(),
                child: Row(
                  children: [
                    FilterChip(
                      label: const Text('All'),
                      selected: _selectedCategory == null,
                      selectedColor: GameTheme.primary,
                      labelStyle: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: _selectedCategory == null ? Colors.white : textSecondary,
                      ),
                      backgroundColor: surfaceColor,
                      side: BorderSide(
                        color: _selectedCategory == null ? GameTheme.primary : borderColor,
                      ),
                      onSelected: (_) => setState(() => _selectedCategory = null),
                    ),
                    const SizedBox(width: 8),
                    ...allCategories.map((cat) {
                      final isSelected = _selectedCategory?.id == cat.id;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(cat.name),
                          selected: isSelected,
                          selectedColor: cat.color,
                          labelStyle: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: isSelected ? Colors.white : textSecondary,
                          ),
                          backgroundColor: surfaceColor,
                          side: BorderSide(
                            color: isSelected ? cat.color : borderColor,
                          ),
                          onSelected: (_) => setState(() {
                            _selectedCategory = isSelected ? null : cat;
                          }),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Subtitle for active frequency section + Add Quest button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _selectedFrequency.subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: GameTheme.textMuted,
                    ),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: _navigateToCreateHabit,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                      child: Row(
                        children: [
                          Icon(Icons.add_rounded, size: 16, color: GameTheme.primary),
                          SizedBox(width: 4),
                          Text(
                            'Add Quest',
                            style: TextStyle(
                              fontSize: 12,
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
              const SizedBox(height: 10),

              // Habits List: Smooth, lazy rendering with ListView.builder
              if (filtered.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.checklist_rounded, size: 36, color: GameTheme.textMuted),
                      const SizedBox(height: 8),
                      Text(
                        'No ${_selectedFrequency.displayName.toLowerCase()} quests found.',
                        style: TextStyle(
                          color: textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Tap Add Quest or the + button below to create one.',
                        style: TextStyle(color: GameTheme.textMuted, fontSize: 12),
                      ),
                    ],
                  ),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final habit = filtered[index];
                    return HabitCard(
                      habit: habit,
                      onToggle: () => _handleHabitToggle(habit),
                      onDelete: () => _handleHabitDelete(habit),
                    );
                  },
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
