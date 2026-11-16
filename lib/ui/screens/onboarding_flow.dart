import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/game_constants.dart';
import '../../core/theme/game_theme.dart';
import '../../models/habit.dart';
import '../../models/pet.dart';
import '../../providers/app_providers.dart';
import '../../services/feedback_service.dart';
import '../widgets/pet_face_avatar.dart';
import '../widgets/tactile_widgets.dart';
import 'auth_page.dart';
import 'main_navigation_screen.dart';

class OnboardingFlow extends ConsumerStatefulWidget {
  const OnboardingFlow({super.key});

  @override
  ConsumerState<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends ConsumerState<OnboardingFlow> {
  int _currentStep = 0; // 0: Companion, 1: Name, 2: Habits
  PetSpecies _selectedSpecies = PetSpecies.redPanda;
  late final TextEditingController _petNameCtl;
  late final PageController _pageController;

  final Set<String> _selectedHabits = {
    'Hydration',
    'Mindful Pause',
    'Movement',
  };

  static const _companionList = [
    _CompanionData(
      species: PetSpecies.redPanda,
      name: 'Red Panda',
      defaultName: 'Luna',
      temperament: 'Warm, patient, and brings comfort to quiet mornings.',
    ),
    _CompanionData(
      species: PetSpecies.forestFox,
      name: 'Forest Fox',
      defaultName: 'Koda',
      temperament: 'Curious, quick-witted, and thrives with energetic goals.',
    ),
    _CompanionData(
      species: PetSpecies.snowLeopard,
      name: 'Snow Leopard',
      defaultName: 'Mochi',
      temperament: 'Serene and quiet, thrives during focused study sessions.',
    ),
    _CompanionData(
      species: PetSpecies.ironBear,
      name: 'Iron Bear',
      defaultName: 'Bruno',
      temperament: 'Grounded, protective, and builds steady, lasting habits.',
    ),
  ];

  static const _starterHabitList = [
    _StarterHabitData(
      id: 'Hydration',
      title: 'Mindful Hydration',
      description: 'Drink 500ml of fresh water',
      category: 'health',
      timeOfDay: HabitTimeOfDay.morning,
      timeLabel: 'Morning',
      icon: Icons.water_drop_outlined,
    ),
    _StarterHabitData(
      id: 'Mindful Pause',
      title: 'Mindful Pause',
      description: '5 minutes of quiet reflection',
      category: 'mindfulness',
      timeOfDay: HabitTimeOfDay.afternoon,
      timeLabel: 'Afternoon',
      icon: Icons.self_improvement_rounded,
    ),
    _StarterHabitData(
      id: 'Movement',
      title: 'Gentle Walk',
      description: '10-minute fresh air walk',
      category: 'fitness',
      timeOfDay: HabitTimeOfDay.morning,
      timeLabel: 'Morning',
      icon: Icons.directions_walk_rounded,
    ),
    _StarterHabitData(
      id: 'Reading',
      title: 'Evening Reading',
      description: 'Read 10 pages of a book',
      category: 'focus',
      timeOfDay: HabitTimeOfDay.evening,
      timeLabel: 'Evening',
      icon: Icons.menu_book_rounded,
    ),
  ];

  static const List<String> _nameSuggestions = [
    'Luna',
    'Mochi',
    'Koda',
    'Nori',
    'Bruno',
    'Oso',
  ];

  @override
  void initState() {
    super.initState();
    _petNameCtl = TextEditingController(text: 'Luna');
    _pageController = PageController();
  }

  @override
  void dispose() {
    _petNameCtl.dispose();
    _pageController.dispose();
    super.dispose();
  }

  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  void _onNext() {
    FeedbackService.lightTap();
    if (_currentStep < 2) {
      setState(() => _currentStep++);
      _pageController.animateToPage(
        _currentStep,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOutCubic,
      );
    } else {
      _finishOnboarding();
    }
  }

  void _onBack() {
    if (_currentStep > 0) {
      FeedbackService.lightTap();
      setState(() => _currentStep--);
      _pageController.animateToPage(
        _currentStep,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  void _finishOnboarding() {
    FeedbackService.levelUp();
    final storage = ref.read(storageServiceProvider);

    final petDisplayName = _petNameCtl.text.trim().isNotEmpty
        ? _petNameCtl.text.trim()
        : 'Luna';

    // 1. Initialize newly created companion at Level 1 (Egg stage, 0 XP)
    final freshPet = Pet(
      id: 'pet_user',
      name: petDisplayName,
      species: _selectedSpecies,
      level: 1,
      currentXp: 0,
      availableFoodXp: 0,
      happiness: 1.0,
      stage: 1,
    );
    storage.savePet(freshPet);
    ref.read(petProvider.notifier).reload(freshPet);

    // 2. Create the selected starter habits
    final allCats = ref.read(categoriesProvider);
    final freshHabits = <Habit>[];
    for (final def in _starterHabitList) {
      if (_selectedHabits.contains(def.id)) {
        final category = allCats.firstWhere(
          (c) => c.id == def.category,
          orElse: () => allCats.first,
        );
        freshHabits.add(
          Habit(
            id: 'starter_${def.id}',
            title: def.title,
            category: category,
            frequency: HabitFrequency.daily,
            timeOfDay: def.timeOfDay,
            xpReward: GameConstants.xpMedium,
            currentStreak: 0,
            bestStreak: 0,
            completedDates: const [],
            createdAt: DateTime.now(),
          ),
        );
      }
    }
    storage.saveHabits(freshHabits);
    ref.read(habitsProvider.notifier).reload(freshHabits);

    // 3. Initialize fresh user profile
    final profile = ref.read(profileProvider);
    final freshProfile = profile.copyWith(
      username: 'Pathfinder',
      totalLifetimeXp: 0,
      weekXp: 0,
      streakShields: 1,
    );
    storage.saveProfile(freshProfile);
    ref.read(profileProvider.notifier).reload(freshProfile);

    // 4. Mark onboarding complete & disable tutorial overlay
    storage.saveHasSelectedStarterPet(true);
    storage.saveHasCompletedAuthGate(true);
    storage.saveHasSeenTutorial(true); // Tutorial skipped per user request
    ref.read(tutorialTriggerProvider.notifier).state = false;

    // Peaceful direct landing on Home Sanctuary
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const MainNavigationScreen(initialIndex: 0),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bg = _isDark ? GameTheme.darkBackground : GameTheme.canvas;
    final textPrimary = _isDark
        ? GameTheme.darkTextPrimary
        : GameTheme.lightTextPrimary;
    final textSecondary = _isDark
        ? GameTheme.darkTextSecondary
        : GameTheme.lightTextSecondary;
    final borderSubtle = _isDark
        ? GameTheme.darkSurfaceBorder
        : GameTheme.surfaceBorder;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Bar: Back button, step pill counter
              Row(
                children: [
                  if (_currentStep > 0)
                    IconButton(
                      icon: const Icon(Icons.arrow_back_rounded),
                      color: textPrimary,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                      onPressed: _onBack,
                    )
                  else
                    const SizedBox(width: 40),
                  const Spacer(),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Step ${_currentStep + 1} of 3',
                        style: TextStyle(
                          fontFamily: GameTextStyles.bodyFamily,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: textSecondary,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(3, (i) {
                          final isActive = i == _currentStep;
                          final isPast = i < _currentStep;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeInOut,
                            margin: const EdgeInsets.symmetric(horizontal: 2.5),
                            width: isActive ? 22 : 7,
                            height: 4,
                            decoration: BoxDecoration(
                              color: (isActive || isPast)
                                  ? (_isDark ? GameTheme.primaryLight : GameTheme.primary)
                                  : (_isDark ? Colors.white24 : const Color(0xFFE2DDD5)),
                              borderRadius: BorderRadius.circular(GameRadius.pill),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                  const Spacer(),
                  const SizedBox(width: 40),
                ],
              ),

              const SizedBox(height: 12),

              // Step Content PageView
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _buildStep1Companion(textPrimary, textSecondary, borderSubtle),
                    _buildStep2Name(textPrimary, textSecondary, borderSubtle),
                    _buildStep3Habits(textPrimary, textSecondary, borderSubtle),
                  ],
                ),
              ),

              // Bottom Actions
              const SizedBox(height: 10),
              TactileButton(
                text: _currentStep == 2 ? 'Enter Sanctuary' : 'Continue',
                onPressed: _onNext,
                height: 50,
              ),

              if (_currentStep == 0) ...[
                const SizedBox(height: 6),
                Center(
                  child: TextButton(
                    onPressed: () {
                      FeedbackService.lightTap();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AuthPage(isInitialAuth: true),
                        ),
                      );
                    },
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      minimumSize: Size.zero,
                    ),
                    child: Text(
                      'I already have an account',
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _isDark ? GameTheme.primaryLight : GameTheme.primary,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }

  // ── Step 1: Companion Selection ────────────────────────────────────────

  Widget _buildStep1Companion(Color textPrimary, Color textSecondary, Color borderSubtle) {
    return Column(
      key: const ValueKey('step_1'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 4),
        Text(
          'Choose your companion',
          style: TextStyle(
            fontFamily: GameTextStyles.displayFamily,
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'A calm partner to walk with you through daily rituals.',
          style: TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 13,
            color: textSecondary,
          ),
        ),
        const SizedBox(height: 14),

        Expanded(
          child: ListView.separated(
            physics: const BouncingScrollPhysics(),
            itemCount: _companionList.length,
            separatorBuilder: (_, __) => const SizedBox(height: 9),
            itemBuilder: (context, i) {
              final comp = _companionList[i];
              final isSelected = _selectedSpecies == comp.species;

              final cardBg = isSelected
                  ? (_isDark ? const Color(0xFF2D1E19) : const Color(0xFFFBECE6))
                  : (_isDark ? const Color(0xFF1D1816) : Colors.white);

              final cardBorder = isSelected
                  ? (_isDark ? GameTheme.primaryLight : GameTheme.primary)
                  : borderSubtle;

              return GestureDetector(
                onTap: () {
                  FeedbackService.lightTap();
                  setState(() {
                    _selectedSpecies = comp.species;
                    _petNameCtl.text = comp.defaultName;
                  });
                },
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: cardBorder,
                      width: isSelected ? 1.5 : 0.8,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: (_isDark ? const Color(0xFF241E1C) : const Color(0xFFF3ECE3)),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: PetFaceAvatar(species: comp.species, size: 44),
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              comp.name,
                              style: TextStyle(
                                fontFamily: GameTextStyles.displayFamily,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              comp.temperament,
                              style: TextStyle(
                                fontFamily: GameTextStyles.bodyFamily,
                                fontSize: 11.5,
                                height: 1.3,
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        isSelected
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: 20,
                        color: isSelected
                            ? (_isDark ? GameTheme.primaryLight : GameTheme.primary)
                            : borderSubtle,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ── Step 2: Name Your Companion ────────────────────────────────────────

  Widget _buildStep2Name(Color textPrimary, Color textSecondary, Color borderSubtle) {
    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      child: Column(
        key: const ValueKey('step_2'),
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 8),
          Center(
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: _isDark ? const Color(0xFF241E1C) : const Color(0xFFF3ECE3),
                shape: BoxShape.circle,
                border: Border.all(color: borderSubtle, width: 1.0),
              ),
              child: Center(
                child: PetFaceAvatar(species: _selectedSpecies, size: 84),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Name Your Companion',
            style: TextStyle(
              fontFamily: GameTextStyles.displayFamily,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Give your partner a personal name you love.',
            style: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              fontSize: 13,
              color: textSecondary,
            ),
          ),
          const SizedBox(height: 20),

          // Name Text Field
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Companion Name',
              style: TextStyle(
                fontFamily: GameTextStyles.bodyFamily,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _petNameCtl,
            textCapitalization: TextCapitalization.words,
            style: TextStyle(
              fontFamily: GameTextStyles.displayFamily,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: textPrimary,
            ),
            decoration: InputDecoration(
              hintText: 'e.g. Luna',
              hintStyle: TextStyle(
                fontFamily: GameTextStyles.bodyFamily,
                fontSize: 14,
                color: _isDark ? GameTheme.darkTextMuted : GameTheme.lightTextMuted,
              ),
              filled: true,
              fillColor: _isDark ? const Color(0xFF241E1C) : const Color(0xFFF3ECE3),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: borderSubtle, width: 0.8),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: borderSubtle, width: 0.8),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: _isDark ? GameTheme.primaryLight : GameTheme.primary,
                  width: 1.5,
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Suggestions
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Suggestions',
              style: TextStyle(
                fontFamily: GameTextStyles.bodyFamily,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _nameSuggestions.map((name) {
              final isChosen = _petNameCtl.text == name;
              return GestureDetector(
                onTap: () {
                  FeedbackService.lightTap();
                  setState(() => _petNameCtl.text = name);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: isChosen
                        ? (_isDark ? GameTheme.primaryLight : GameTheme.primary)
                        : (_isDark ? const Color(0xFF241E1C) : const Color(0xFFF3ECE3)),
                    borderRadius: BorderRadius.circular(GameRadius.pill),
                    border: Border.all(
                      color: isChosen
                          ? (_isDark ? GameTheme.primaryLight : GameTheme.primary)
                          : borderSubtle,
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    name,
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 12.5,
                      fontWeight: isChosen ? FontWeight.w700 : FontWeight.w500,
                      color: isChosen ? Colors.white : textPrimary,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ── Step 3: Starter Rituals ────────────────────────────────────────────

  Widget _buildStep3Habits(Color textPrimary, Color textSecondary, Color borderSubtle) {
    return Column(
      key: const ValueKey('step_3'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 4),
        Text(
          'Starter Rituals',
          style: TextStyle(
            fontFamily: GameTextStyles.displayFamily,
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Choose small intentions to begin. You can change them anytime.',
          style: TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 13,
            color: textSecondary,
          ),
        ),
        const SizedBox(height: 14),

        Expanded(
          child: ListView.separated(
            physics: const BouncingScrollPhysics(),
            itemCount: _starterHabitList.length,
            separatorBuilder: (_, __) => const SizedBox(height: 9),
            itemBuilder: (context, i) {
              final habit = _starterHabitList[i];
              final isChecked = _selectedHabits.contains(habit.id);

              final cardBg = isChecked
                  ? (_isDark ? const Color(0xFF2D1E19) : const Color(0xFFFBECE6))
                  : (_isDark ? const Color(0xFF1D1816) : Colors.white);

              final cardBorder = isChecked
                  ? (_isDark ? GameTheme.primaryLight : GameTheme.primary)
                  : borderSubtle;

              return GestureDetector(
                onTap: () {
                  FeedbackService.lightTap();
                  setState(() {
                    if (isChecked) {
                      _selectedHabits.remove(habit.id);
                    } else {
                      _selectedHabits.add(habit.id);
                    }
                  });
                },
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: cardBorder,
                      width: isChecked ? 1.5 : 0.8,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: isChecked
                              ? (_isDark
                                  ? GameTheme.primaryLight.withValues(alpha: 0.20)
                                  : GameTheme.primary.withValues(alpha: 0.12))
                              : (_isDark ? const Color(0xFF241E1C) : const Color(0xFFF3ECE3)),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          habit.icon,
                          size: 21,
                          color: isChecked
                              ? (_isDark ? GameTheme.primaryLight : GameTheme.primary)
                              : textSecondary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              habit.title,
                              style: TextStyle(
                                fontFamily: GameTextStyles.bodyFamily,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              habit.description,
                              style: TextStyle(
                                fontFamily: GameTextStyles.bodyFamily,
                                fontSize: 12,
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: _isDark ? const Color(0xFF241E1C) : const Color(0xFFF3ECE3),
                          borderRadius: BorderRadius.circular(GameRadius.pill),
                        ),
                        child: Text(
                          habit.timeLabel,
                          style: TextStyle(
                            fontFamily: GameTextStyles.bodyFamily,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        isChecked
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: 20,
                        color: isChecked
                            ? (_isDark ? GameTheme.primaryLight : GameTheme.primary)
                            : borderSubtle,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CompanionData {
  final PetSpecies species;
  final String name;
  final String defaultName;
  final String temperament;

  const _CompanionData({
    required this.species,
    required this.name,
    required this.defaultName,
    required this.temperament,
  });
}

class _StarterHabitData {
  final String id;
  final String title;
  final String description;
  final String category;
  final HabitTimeOfDay timeOfDay;
  final String timeLabel;
  final IconData icon;

  const _StarterHabitData({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.timeOfDay,
    required this.timeLabel,
    required this.icon,
  });
}
