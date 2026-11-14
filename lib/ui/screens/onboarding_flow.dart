import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/game_constants.dart';
import '../../core/theme/game_theme.dart';
import '../../models/habit.dart';
import '../../providers/app_providers.dart';
import '../../services/feedback_service.dart';
import '../widgets/pet_face_avatar.dart';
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

  final Set<String> _selectedHabits = {
    'Hydration',
    'Reading',
    'Movement',
  };

  static const _companionList = [
    _CompanionData(
      species: PetSpecies.redPanda,
      name: 'Red Panda',
      defaultName: 'Luna',
      temperament: 'Warm, patient, and loves mindful morning routines.',
    ),
    _CompanionData(
      species: PetSpecies.snowLeopard,
      name: 'Snow Leopard',
      defaultName: 'Mochi',
      temperament: 'Serene and quiet, thrives during focused study sessions.',
    ),
    _CompanionData(
      species: PetSpecies.phantomCat,
      name: 'Phantom Cat',
      defaultName: 'Sage',
      temperament: 'Curious and spirited, inspires creative daily habits.',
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

  @override
  void initState() {
    super.initState();
    _petNameCtl = TextEditingController(text: 'Luna');
  }

  @override
  void dispose() {
    _petNameCtl.dispose();
    super.dispose();
  }

  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  void _onNext() {
    FeedbackService.lightTap();
    if (_currentStep < 2) {
      setState(() => _currentStep++);
    } else {
      _finishOnboarding();
    }
  }

  void _onBack() {
    if (_currentStep > 0) {
      FeedbackService.lightTap();
      setState(() => _currentStep--);
    }
  }

  void _finishOnboarding() {
    FeedbackService.levelUp();
    final storage = ref.read(storageServiceProvider);

    final petDisplayName = _petNameCtl.text.trim().isNotEmpty
        ? _petNameCtl.text.trim()
        : 'Luna';

    final petNotifier = ref.read(petProvider.notifier);
    petNotifier.setSpecies(_selectedSpecies);
    petNotifier.rename(petDisplayName);
    storage.saveHasSelectedStarterPet(true);

    final allCats = ref.read(categoriesProvider);
    final habitsNotifier = ref.read(habitsProvider.notifier);
    final existing = ref.read(habitsProvider);

    for (final def in _habitDefaults) {
      if (_selectedHabits.contains(def.id) &&
          !existing.any((h) => h.title.toLowerCase() == def.description.toLowerCase())) {
        final category = allCats.firstWhere(
          (c) => c.id == def.category,
          orElse: () => allCats.first,
        );
        habitsNotifier.addHabit(
          title: def.description,
          category: category,
          frequency: HabitFrequency.daily,
          timeOfDay: def.timeOfDayEnum,
          xpReward: GameConstants.xpMedium,
        );
      }
    }

    storage.saveHasSeenTutorial(true);
    storage.saveHasCompletedAuthGate(true);

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (_, animation, _) => FadeTransition(
          opacity: animation,
          child: const MainNavigationScreen(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bg = _isDark ? GameTheme.darkBackground : GameTheme.canvas;
    final textPrimary = _isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary;
    final textSecondary = _isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary;
    final borderSubtle = _isDark ? GameTheme.darkSurfaceBorder : GameTheme.surfaceBorderSubtle;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Bar with optional Back and Step Indicator
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (_currentStep > 0)
                    IconButton(
                      icon: const Icon(Icons.arrow_back_rounded, size: 22),
                      color: textPrimary,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: _onBack,
                    )
                  else
                    const SizedBox(width: 22, height: 22),
                  Text(
                    'Step ${_currentStep + 1} of 3',
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: textSecondary,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AuthPage(isInitialAuth: true),
                        ),
                      );
                    },
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(50, 30),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'Log in',
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Step Content
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: _buildCurrentStep(textPrimary, textSecondary, borderSubtle),
                  ),
                ),
              ),

              // Bottom Continue Button
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _onNext,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: GameTheme.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(GameRadius.pill),
                    ),
                  ),
                  child: Text(
                    _currentStep == 2 ? "Let's Begin" : 'Continue',
                    style: const TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentStep(Color textPrimary, Color textSecondary, Color borderSubtle) {
    switch (_currentStep) {
      case 0:
        return _buildStep1Companion(textPrimary, textSecondary, borderSubtle);
      case 1:
        return _buildStep2Name(textPrimary, textSecondary, borderSubtle);
      case 2:
      default:
        return _buildStep3Habits(textPrimary, textSecondary, borderSubtle);
    }
  }

  // ── Step 1: Companion ────────────────────────────────────────────────
  Widget _buildStep1Companion(Color textPrimary, Color textSecondary, Color borderSubtle) {
    return Column(
      key: const ValueKey('step_1'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Choose your companion',
          style: TextStyle(
            fontFamily: GameTextStyles.displayFamily,
            fontSize: 24,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Your companion grows as you complete your daily habits.',
          style: TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 14,
            color: textSecondary,
          ),
        ),
        const SizedBox(height: 24),
        for (final item in _companionList) ...[
          _buildCompanionItem(item, textPrimary, textSecondary, borderSubtle),
          const SizedBox(height: 12),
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
    return GestureDetector(
      onTap: () {
        FeedbackService.lightTap();
        setState(() {
          _selectedSpecies = comp.species;
          _petNameCtl.text = comp.defaultName;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? (_isDark
                  ? GameTheme.primaryLight.withValues(alpha: 0.14)
                  : GameTheme.primary.withValues(alpha: 0.08))
              : (_isDark ? GameTheme.darkSurfaceCard : Colors.white),
          borderRadius: BorderRadius.circular(GameRadius.xl),
          border: Border.all(
            color: isSelected ? GameTheme.primary : borderSubtle,
            width: isSelected ? 2.0 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: _isDark ? 0.2 : 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            PetFaceAvatar(species: comp.species, size: 52),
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
                          color: textPrimary,
                        ),
                      ),
                      if (isSelected)
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 18,
                          color: GameTheme.primary,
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
                      color: textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Step 2: Name ─────────────────────────────────────────────────────
  Widget _buildStep2Name(Color textPrimary, Color textSecondary, Color borderSubtle) {
    return Column(
      key: const ValueKey('step_2'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Give them a name',
          style: TextStyle(
            fontFamily: GameTextStyles.displayFamily,
            fontSize: 24,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'What would you like to call your companion?',
          style: TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 14,
            color: textSecondary,
          ),
        ),
        const SizedBox(height: 36),
        Center(
          child: PetFaceAvatar(species: _selectedSpecies, size: 84),
        ),
        const SizedBox(height: 32),
        TextField(
          controller: _petNameCtl,
          autofocus: true,
          style: TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 18,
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
            hintText: 'e.g. Luna, Mochi, Sage',
            hintStyle: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              color: textSecondary.withValues(alpha: 0.5),
            ),
            filled: true,
            fillColor: _isDark ? GameTheme.darkSurfaceCard : Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(GameRadius.md),
              borderSide: BorderSide(color: borderSubtle, width: 0.8),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(GameRadius.md),
              borderSide: BorderSide(color: borderSubtle, width: 0.8),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(GameRadius.md),
              borderSide: const BorderSide(color: GameTheme.primary, width: 1.5),
            ),
          ),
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
        Text(
          'Pick your starter habits',
          style: TextStyle(
            fontFamily: GameTextStyles.displayFamily,
            fontSize: 24,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Start with 2 or 3 daily habits. You can add or change them anytime.',
          style: TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 14,
            color: textSecondary,
          ),
        ),
        const SizedBox(height: 24),
        for (final def in _habitDefaults) ...[
          _buildHabitRow(def, textPrimary, textSecondary, borderSubtle),
          const SizedBox(height: 10),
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
    return GestureDetector(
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
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? (_isDark
                  ? GameTheme.primaryLight.withValues(alpha: 0.14)
                  : GameTheme.primary.withValues(alpha: 0.08))
              : (_isDark ? GameTheme.darkSurfaceCard : Colors.white),
          borderRadius: BorderRadius.circular(GameRadius.lg),
          border: Border.all(
            color: isSelected ? GameTheme.primary : borderSubtle,
            width: isSelected ? 1.8 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: _isDark ? 0.2 : 0.03),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? GameTheme.primary : Colors.transparent,
                border: Border.all(
                  color: isSelected ? GameTheme.primary : borderSubtle,
                  width: 2.0,
                ),
              ),
              child: isSelected
                  ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    def.title,
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${def.description} · ${def.timeOfDay}',
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 13,
                      color: textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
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
