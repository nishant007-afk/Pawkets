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
    'Reading',
    'Movement',
  };

  // Restore all 4 woodland companions (Zero Phantom Cat!)
  static const _companionList = [
    _CompanionData(
      species: PetSpecies.redPanda,
      name: 'Red Panda',
      defaultName: 'Luna',
      temperament: 'Warm, patient, and loves mindful morning routines.',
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
      temperament: 'Protective, grounded, and builds solid unbreakable habits.',
    ),
  ];

  static const _habitDefaults = [
    _HabitDefault(
      id: 'Hydration',
      title: 'Hydration',
      description: 'Drink 500ml water',
      timeOfDay: 'Morning',
      category: 'health',
      timeOfDayEnum: HabitTimeOfDay.morning,
    ),
    _HabitDefault(
      id: 'Reading',
      title: 'Reading',
      description: 'Read 10 pages of a book',
      timeOfDay: 'Evening',
      category: 'focus',
      timeOfDayEnum: HabitTimeOfDay.evening,
    ),
    _HabitDefault(
      id: 'Movement',
      title: 'Movement',
      description: '10-minute morning walk',
      timeOfDay: 'Morning',
      category: 'fitness',
      timeOfDayEnum: HabitTimeOfDay.morning,
    ),
  ];

  static const List<String> _nameSuggestions = [
    'Mochi',
    'Koda',
    'Luna',
    'Nori',
    'Oso',
    'Bruno',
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
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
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
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _finishOnboarding() {
    FeedbackService.levelUp();
    final storage = ref.read(storageServiceProvider);

    final petDisplayName = _petNameCtl.text.trim().isNotEmpty
        ? _petNameCtl.text.trim()
        : 'Luna';

    // 1. Initialize newly created companion at Level 1 (Egg, 0 / 100 XP, 0 treats)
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

    // 2. Create ONLY the starter habits the user checked on Step 3 (0 completed today)
    final allCats = ref.read(categoriesProvider);
    final freshHabits = <Habit>[];
    for (final def in _habitDefaults) {
      if (_selectedHabits.contains(def.id)) {
        final category = allCats.firstWhere(
          (c) => c.id == def.category,
          orElse: () => allCats.first,
        );
        freshHabits.add(
          Habit(
            id: 'starter_${def.id}',
            title: def.description,
            category: category,
            frequency: HabitFrequency.daily,
            timeOfDay: def.timeOfDayEnum,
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

    // 3. Clear pre-populated Level 4 demo profile state
    final profile = ref.read(profileProvider);
    final freshProfile = profile.copyWith(
      username: 'Pathfinder',
      totalLifetimeXp: 0,
      weekXp: 0,
      streakShields: 1,
    );
    storage.saveProfile(freshProfile);
    ref.read(profileProvider.notifier).reload(freshProfile);

    storage.saveHasSelectedStarterPet(true);
    storage.saveHasCompletedAuthGate(true);
    storage.saveHasSeenTutorial(false);
    ref.read(tutorialTriggerProvider.notifier).state = true;

    // Direct navigation to Today screen (index 0) - No infinite login loop!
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
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Bar: Back button, dynamic step counter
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
                          fontWeight: FontWeight.w700,
                          color: textSecondary,
                          letterSpacing: 0.3,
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
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: isActive ? 24 : 8,
                            height: 4.5,
                            decoration: BoxDecoration(
                              color: (isActive || isPast)
                                  ? (_isDark ? GameTheme.primaryLight : GameTheme.primary)
                                  : (_isDark ? Colors.white24 : const Color(0xFFE2E8F0)),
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
              const SizedBox(height: 14),

              // Step Content PageView (Clamping physics, zero excessive scroll into empty whitespace)
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      child: _buildStep1Companion(textPrimary, textSecondary, borderSubtle),
                    ),
                    SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      child: _buildStep2Name(textPrimary, textSecondary, borderSubtle),
                    ),
                    SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      child: _buildStep3Habits(textPrimary, textSecondary, borderSubtle),
                    ),
                  ],
                ),
              ),

              // Bottom Action Buttons
              const SizedBox(height: 12),
              TactileButton(
                text: _currentStep == 2 ? "LET'S BEGIN" : 'CONTINUE',
                onPressed: _onNext,
                height: 54,
              ),
              if (_currentStep == 0) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () {
                      FeedbackService.lightTap();
                      Navigator.push(
                        context,
                        PageRouteBuilder(
                          opaque: true,
                          pageBuilder: (_, __, ___) => const AuthPage(isInitialAuth: true),
                          transitionsBuilder: (context, animation, secondaryAnimation, child) {
                            return SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(1, 0),
                                end: Offset.zero,
                              ).animate(CurvedAnimation(
                                parent: animation,
                                curve: Curves.easeOutCubic,
                              )),
                              child: child,
                            );
                          },
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _isDark ? GameTheme.primaryLight : GameTheme.primary,
                      side: BorderSide(
                        color: _isDark ? GameTheme.darkSurfaceBorder : GameTheme.surfaceBorder,
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(GameRadius.lg),
                      ),
                    ),
                    child: Text(
                      'I already have an account',
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 6),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMascotSpeechBubble({
    required String speech,
    required PetSpecies species,
    required Color textPrimary,
    required Color textSecondary,
    required Color borderSubtle,
    bool compact = false,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: compact ? 12 : 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          PetFaceAvatar(species: species, size: compact ? 42 : 52),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: _isDark ? GameTheme.darkSurfaceCard : Colors.white,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(GameRadius.xs),
                  topRight: Radius.circular(GameRadius.lg),
                  bottomLeft: Radius.circular(GameRadius.lg),
                  bottomRight: Radius.circular(GameRadius.lg),
                ),
                border: Border.all(color: borderSubtle, width: 1.5),
              ),
              child: Text(
                speech,
                style: TextStyle(
                  fontFamily: GameTextStyles.bodyFamily,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                  color: textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Step 1: Companion ────────────────────────────────────────────────
  Widget _buildStep1Companion(Color textPrimary, Color textSecondary, Color borderSubtle) {
    return Column(
      key: const ValueKey('step_1'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildMascotSpeechBubble(
          speech: "Hi there! I'm your woodland companion. Pick who you'd like to join your daily rituals!",
          species: _selectedSpecies,
          textPrimary: textPrimary,
          textSecondary: textSecondary,
          borderSubtle: borderSubtle,
        ),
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
        const SizedBox(height: 4),
        Text(
          'Your companion grows and evolves as you finish daily rituals.',
          style: TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 13.5,
            color: textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        for (final item in _companionList) ...[
          _buildCompanionItem(item, textPrimary, textSecondary, borderSubtle),
          const SizedBox(height: 4),
        ],
      ],
    );
  }

  Widget _buildCompanionItem(
    _CompanionData comp,
    Color textPrimary,
    Color textSecondary,
    Color borderSubtle,
  ) {
    final isSelected = _selectedSpecies == comp.species;
    final titleColor = isSelected
        ? GameTheme.selectedCardTitle(_isDark)
        : textPrimary;
    final subtitleColor = isSelected
        ? GameTheme.selectedCardSubtitle(_isDark)
        : textSecondary;

    return TactileCard(
      isSelected: isSelected,
      onTap: () {
        FeedbackService.lightTap();
        setState(() {
          _selectedSpecies = comp.species;
          _petNameCtl.text = comp.defaultName;
        });
      },
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      margin: const EdgeInsets.symmetric(vertical: 4),
      borderRadius: GameRadius.lg,
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: _isDark ? const Color(0xFF222C26) : const Color(0xFFF0F5F2),
              borderRadius: BorderRadius.circular(GameRadius.md),
              border: Border.all(
                color: isSelected
                    ? (_isDark ? GameTheme.primaryLight : GameTheme.primary)
                    : borderSubtle,
                width: 1.0,
              ),
            ),
            alignment: Alignment.center,
            child: PetFaceAvatar(species: comp.species, size: 52),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      comp.name,
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: titleColor,
                      ),
                    ),
                    if (isSelected)
                      Icon(
                        Icons.check_circle_rounded,
                        size: 20,
                        color: _isDark ? GameTheme.selectedBorderDark : GameTheme.selectedBorderLight,
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  comp.temperament,
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 13,
                    height: 1.35,
                    color: subtitleColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Step 2: Name ─────────────────────────────────────────────────────
  Widget _buildStep2Name(Color textPrimary, Color textSecondary, Color borderSubtle) {
    final isKeyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;

    return Column(
      key: const ValueKey('step_2'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildMascotSpeechBubble(
          speech: "Great choice! What should we call your companion? Pick a name that inspires you!",
          species: _selectedSpecies,
          textPrimary: textPrimary,
          textSecondary: textSecondary,
          borderSubtle: borderSubtle,
          compact: isKeyboardOpen,
        ),
        Text(
          'Give them a name',
          style: TextStyle(
            fontFamily: GameTextStyles.displayFamily,
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Your companion will celebrate your habits by this name.',
          style: TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 13.5,
            color: textSecondary,
          ),
        ),
        SizedBox(height: isKeyboardOpen ? 12 : 20),
        Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            width: isKeyboardOpen ? 64 : 96,
            height: isKeyboardOpen ? 64 : 96,
            child: PetFaceAvatar(
              species: _selectedSpecies,
              size: isKeyboardOpen ? 64 : 96,
            ),
          ),
        ),
        SizedBox(height: isKeyboardOpen ? 12 : 24),
        TextField(
          controller: _petNameCtl,
          autofocus: false,
          style: TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
          decoration: InputDecoration(
            labelText: 'Companion Name',
            labelStyle: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              fontSize: 14,
              color: textSecondary,
            ),
            hintText: 'e.g. Luna, Mochi, Koda',
            hintStyle: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              color: textSecondary.withValues(alpha: 0.5),
            ),
            filled: true,
            fillColor: _isDark ? GameTheme.darkSurfaceCard : Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            suffixIcon: _petNameCtl.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    color: textSecondary,
                    onPressed: () {
                      _petNameCtl.clear();
                      setState(() {});
                    },
                  )
                : null,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(GameRadius.md),
              borderSide: BorderSide(color: borderSubtle, width: 1.5),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(GameRadius.md),
              borderSide: BorderSide(color: borderSubtle, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(GameRadius.md),
              borderSide: BorderSide(
                color: _isDark ? GameTheme.primaryLight : GameTheme.primary,
                width: 2.0,
              ),
            ),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 16),

        // Quick-Select Name Suggestion Chips
        Text(
          'SUGGESTIONS',
          style: TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
            color: textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _nameSuggestions.map((name) {
            final isChosen = _petNameCtl.text.trim().toLowerCase() == name.toLowerCase();
            return ActionChip(
              label: Text(name),
              labelStyle: TextStyle(
                fontFamily: GameTextStyles.bodyFamily,
                fontSize: 13,
                fontWeight: isChosen ? FontWeight.w700 : FontWeight.w600,
                color: isChosen
                    ? (_isDark ? const Color(0xFF0E1712) : Colors.white)
                    : textPrimary,
              ),
              backgroundColor: isChosen
                  ? (_isDark ? GameTheme.primaryLight : GameTheme.primary)
                  : (_isDark ? GameTheme.darkSurfaceElevated : GameTheme.surfaceRaised),
              side: BorderSide(
                color: isChosen
                    ? (_isDark ? GameTheme.primaryLight : GameTheme.primary)
                    : borderSubtle,
                width: 1.0,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(GameRadius.pill),
              ),
              onPressed: () {
                FeedbackService.lightTap();
                setState(() => _petNameCtl.text = name);
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  // ── Step 3: Habits ───────────────────────────────────────────────────
  Widget _buildStep3Habits(Color textPrimary, Color textSecondary, Color borderSubtle) {
    return Column(
      key: const ValueKey('step_3'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildMascotSpeechBubble(
          speech: "Almost ready! Pick 2 or 3 starter rituals. Small daily habits create steady growth!",
          species: _selectedSpecies,
          textPrimary: textPrimary,
          textSecondary: textSecondary,
          borderSubtle: borderSubtle,
        ),
        Text(
          'Pick your starter habits',
          style: TextStyle(
            fontFamily: GameTextStyles.displayFamily,
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Start with 2 or 3 daily habits. You can add or adjust them anytime.',
          style: TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 13.5,
            color: textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        for (final def in _habitDefaults) ...[
          _buildHabitRow(def, textPrimary, textSecondary, borderSubtle),
          const SizedBox(height: 4),
        ],
      ],
    );
  }

  Widget _buildHabitRow(
    _HabitDefault def,
    Color textPrimary,
    Color textSecondary,
    Color borderSubtle,
  ) {
    final isSelected = _selectedHabits.contains(def.id);
    final titleColor = isSelected
        ? GameTheme.selectedCardTitle(_isDark)
        : textPrimary;
    final subtitleColor = isSelected
        ? GameTheme.selectedCardSubtitle(_isDark)
        : textSecondary;

    return TactileCard(
      isSelected: isSelected,
      onTap: () {
        FeedbackService.lightTap();
        setState(() {
          if (isSelected) {
            _selectedHabits.remove(def.id);
          } else {
            _selectedHabits.add(def.id);
          }
        });
      },
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      margin: const EdgeInsets.symmetric(vertical: 4),
      borderRadius: GameRadius.lg,
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSelected
                  ? (_isDark ? GameTheme.primaryLight : GameTheme.primary)
                  : Colors.transparent,
              border: Border.all(
                color: isSelected
                    ? (_isDark ? GameTheme.primaryLight : GameTheme.primary)
                    : (_isDark ? GameTheme.darkTextMuted.withValues(alpha: 0.5) : const Color(0xFFCBD5E1)),
                width: 2.0,
              ),
            ),
            child: isSelected
                ? Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: _isDark ? const Color(0xFF0E1712) : Colors.white,
                  )
                : null,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  def.description,
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: titleColor,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${def.timeOfDay} · ${def.category[0].toUpperCase()}${def.category.substring(1)}',
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: subtitleColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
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

class _HabitDefault {
  final String id;
  final String title;
  final String description;
  final String timeOfDay;
  final String category;
  final HabitTimeOfDay timeOfDayEnum;

  const _HabitDefault({
    required this.id,
    required this.title,
    required this.description,
    required this.timeOfDay,
    required this.category,
    required this.timeOfDayEnum,
  });
}
