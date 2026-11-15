import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/game_constants.dart';
import '../../core/theme/game_theme.dart';
import '../../models/habit.dart';
import '../../providers/app_providers.dart';
import '../../services/feedback_service.dart';
import '../widgets/pet_face_avatar.dart';
import '../widgets/duo_progress_bar.dart';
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

    final allCats = ref.read(categoriesProvider);
    final habitsNotifier = ref.read(habitsProvider.notifier);
    final existing = ref.read(habitsProvider);

    for (final def in _habitDefaults) {
      if (_selectedHabits.contains(def.id) &&
          !existing.any((h) =>
              h.title.toLowerCase().trim() == def.description.toLowerCase().trim() ||
              h.title.toLowerCase().replaceAll(' ', '') ==
                  def.description.toLowerCase().replaceAll(' ', ''))) {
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

    storage.saveHasSelectedStarterPet(true);
    storage.saveHasCompletedAuthGate(true);
    storage.saveHasSeenTutorial(true);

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

    final stepProgress = (_currentStep + 1) / 3.0;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Bar: Back button, Duolingo Progress Bar, Skip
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
                  const SizedBox(width: 8),
                  Expanded(
                    child: DuoProgressBar(
                      value: stepProgress,
                      height: 12,
                    ),
                  ),
                  const SizedBox(width: 12),
                  TextButton(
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
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'Log in',
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _isDark ? GameTheme.primaryLight : GameTheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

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

              // Bottom Continue Button (3D tactile button physics)
              const SizedBox(height: 12),
              TactileButton(
                text: _currentStep == 2 ? "LET'S BEGIN" : 'CONTINUE',
                onPressed: _onNext,
                height: 52,
              ),
              const SizedBox(height: 6),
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
                border: Border(
                  top: BorderSide(color: borderSubtle, width: 1.5),
                  left: BorderSide(color: borderSubtle, width: 1.5),
                  right: BorderSide(color: borderSubtle, width: 1.5),
                  bottom: BorderSide(
                    color: _isDark ? GameTheme.darkSurfaceBorderBottom : GameTheme.surfaceBorderBottom,
                    width: 3.0,
                  ),
                ),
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
        SizedBox(height: isKeyboardOpen ? 12 : 24),
        if (!isKeyboardOpen) ...[
          Center(
            child: PetFaceAvatar(species: _selectedSpecies, size: 84),
          ),
          const SizedBox(height: 24),
        ],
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
