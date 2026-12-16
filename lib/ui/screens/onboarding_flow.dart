import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/game_constants.dart';
import '../../core/theme/game_theme.dart';
import '../../models/habit.dart';
import '../../models/pet.dart';
import '../../providers/app_providers.dart';
import '../../services/cloud_messaging_service.dart';
import '../../services/feedback_service.dart';
import '../widgets/pawkets_mascot.dart';
import '../widgets/pet_canvas.dart'; // also exports PetFaceAvatar
import '../widgets/tactile_widgets.dart';
import '../widgets/typewriter_text.dart';
import 'auth_page.dart';
import 'main_navigation_screen.dart';

class OnboardingFlow extends ConsumerStatefulWidget {
  const OnboardingFlow({super.key});

  @override
  ConsumerState<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends ConsumerState<OnboardingFlow> {
  int _currentStep = 0;
  int _swipeDirection = 1;
  int _pipTapCount = 0;
  PetSpecies _selectedSpecies = PetSpecies.redPanda;
  late final TextEditingController _petNameCtl;

  // Style choices made on the naming step. Null accessory = none worn;
  // null accent = the accessory's natural color.
  String? _selectedAccessoryId;
  int? _selectedAccentValue;

  static const List<(String?, String)> _accessoryOptions = [
    (null, 'None'),
    ('moss_hat', 'Moss Hat'),
    ('starry_scarf', 'Starry Scarf'),
    ('flower_crown', 'Flower Crown'),
  ];

  static const List<(String, int?)> _accentOptions = [
    ('Natural', null),
    ('Sage', 0xFF5D926C),
    ('Berry', 0xFFC95B8F),
    ('Amber', 0xFFD97706),
    ('Sky', 0xFF3B8EA5),
    ('Terracotta', 0xFFC45D3E),
  ];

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
      traitBadge: 'Calm & Cozy',
      temperament: 'Warm, patient, and brings comfort to quiet mornings.',
    ),
    _CompanionData(
      species: PetSpecies.forestFox,
      name: 'Forest Fox',
      defaultName: 'Koda',
      traitBadge: 'Agile & Curious',
      temperament: 'Curious, quick-witted, and thrives with energetic goals.',
    ),
    _CompanionData(
      species: PetSpecies.snowLeopard,
      name: 'Snow Leopard',
      defaultName: 'Mochi',
      traitBadge: 'Deep Focus',
      temperament: 'Serene and quiet, thrives during focused study sessions.',
    ),
    _CompanionData(
      species: PetSpecies.ironBear,
      name: 'Iron Bear',
      defaultName: 'Bruno',
      traitBadge: 'Steady Strength',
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
      timeLabel: 'Noon',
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
    FocusScope.of(context).unfocus();
    FeedbackService.lightTap();
    if (_currentStep < 3) {
      setState(() {
        _swipeDirection = 1;
        _currentStep++;
      });
    } else {
      _finishOnboarding();
    }
  }

  void _onBack() {
    if (_currentStep > 0) {
      FocusScope.of(context).unfocus();
      FeedbackService.lightTap();
      setState(() {
        _swipeDirection = -1;
        _currentStep--;
      });
    }
  }

  /// Hatchling-stage preview so the style choices are visible during
  /// setup (the real companion starts as a level-1 egg).
  Pet _previewPet() {
    final companion = _companionList.firstWhere(
      (c) => c.species == _selectedSpecies,
    );
    final displayName = _petNameCtl.text.trim().isNotEmpty
        ? _petNameCtl.text.trim()
        : companion.defaultName;
    return Pet(
      id: 'onboarding_preview',
      name: displayName,
      species: _selectedSpecies,
      level: 2,
      stage: 2,
      equippedAccessoryId: _selectedAccessoryId,
      accentColorValue: _selectedAccentValue,
    );
  }

  void _finishOnboarding() {
    FeedbackService.levelUp();
    final storage = ref.read(storageServiceProvider);

    final petDisplayName = _petNameCtl.text.trim().isNotEmpty
        ? _petNameCtl.text.trim()
        : 'Luna';

    // 1. Initialize newly created companion at Level 1 (Egg stage, 0 XP),
    // wearing the style choices made during setup.
    final freshPet = Pet(
      id: 'pet_user',
      name: petDisplayName,
      species: _selectedSpecies,
      level: 1,
      currentXp: 0,
      availableFoodXp: 0,
      happiness: 1.0,
      stage: 1,
      equippedAccessoryId: _selectedAccessoryId,
      // A tint chosen without an accessory would be invisible and could
      // not be cleared later, so never persist an orphan accent.
      accentColorValue: _selectedAccessoryId == null
          ? null
          : _selectedAccentValue,
      ownedCosmetics: _selectedAccessoryId == null
          ? const []
          : [_selectedAccessoryId!],
    );
    storage.savePet(freshPet);
    ref.read(petProvider.notifier).reload(freshPet);

    // Contextual permission moment: the user just set up habits and a
    // companion, so reminders now have an obvious purpose. Fire-and-forget
    // so the celebration/navigation is not blocked on the OS dialog.
    unawaited(CloudMessagingService.requestNotificationPermission());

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
    storage.saveHasSeenTutorial(false);
    ref.read(tutorialTriggerProvider.notifier).state = true;

    // Peaceful fade landing on Home Sanctuary (avoids SlideTransition offset during spotlight measurement)
    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, _, _) => const MainNavigationScreen(initialIndex: 0),
        transitionsBuilder: (_, anim, _, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bg = GameTheme.canvasOf(_isDark);
    final textPrimary = GameTheme.textPrimaryOf(_isDark);
    final textSecondary = GameTheme.textSecondaryOf(_isDark);
    final borderSubtle = GameTheme.borderOf(_isDark);
    final primaryCol = GameTheme.primaryOf(_isDark);

    return PopScope(
      canPop: _currentStep == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentStep > 0) {
          _onBack();
        }
      },
      child: Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Bar: Back button, step pill counter, and animated progress dots
              Row(
                children: [
                  AnimatedOpacity(
                    opacity: _currentStep > 0 ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 180),
                    child: IgnorePointer(
                      ignoring: _currentStep == 0,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: GameTheme.surfaceElevatedOf(_isDark),
                          shape: BoxShape.circle,
                          border: Border.all(color: borderSubtle, width: 0.8),
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                          color: textPrimary,
                          padding: EdgeInsets.zero,
                          onPressed: _onBack,
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Flexible(
                    flex: 2,
                    child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Step ${_currentStep + 1} of 4',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: GameTextStyles.bodyFamily,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: textSecondary,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      // Segmented wizard progress: equal segments that
                      // fill as steps complete (per DailyFlutterUI flow).
                      Row(
                        children: List.generate(4, (i) {
                          final isActive = i == _currentStep;
                          final isPast = i < _currentStep;
                          return Expanded(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 240),
                              curve: Curves.easeOutCubic,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              height: 4.5,
                              decoration: BoxDecoration(
                                color: (isActive || isPast)
                                    ? primaryCol
                                    : (_isDark
                                        ? Colors.white24
                                        : const Color(0xFFE2DDD5)),
                                borderRadius:
                                    BorderRadius.circular(GameRadius.pill),
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(width: 38),
                ],
              ),

              const SizedBox(height: 12),

              // Step Content (Horizontal swipe + button navigation, only active step shown)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragEnd: (details) {
                    final v = details.primaryVelocity ?? 0;
                    if (v < -300 && _currentStep < 3) {
                      _onNext();
                    } else if (v > 300 && _currentStep > 0) {
                      _onBack();
                    }
                  },
                  child: ClipRect(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      layoutBuilder: (currentChild, previousChildren) => Stack(
                        alignment: Alignment.topCenter,
                        children: [
                          ...previousChildren,
                          ?currentChild,
                        ],
                      ),
                      transitionBuilder: (child, anim) {
                        final isIncoming =
                            child.key == ValueKey(_currentStep);
                        final beginOffset = isIncoming
                            ? Offset(0.14 * _swipeDirection, 0)
                            : Offset(-0.14 * _swipeDirection, 0);
                        return FadeTransition(
                          opacity: anim,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: beginOffset,
                              end: Offset.zero,
                            ).animate(anim),
                            child: child,
                          ),
                        );
                      },
                      child: KeyedSubtree(
                      key: ValueKey(_currentStep),
                      child: switch (_currentStep) {
                        0 => Center(child: _buildStep0PipIntro(textPrimary, textSecondary)),
                        1 => _buildStep3Habits(textPrimary, textSecondary, borderSubtle),
                        2 => _buildStep1Companion(textPrimary, textSecondary, borderSubtle),
                        _ => _buildStep2Name(textPrimary, textSecondary, borderSubtle),
                      },
                    ),
                    ),
                  ),
                ),
              ),

              // Bottom Actions
              const SizedBox(height: 10),
              TactileButton(
                text: _currentStep == 0
                    ? 'Get Started'
                    : (_currentStep == 3 ? 'Enter Sanctuary' : 'Continue'),
                icon: Icon(
                  _currentStep == 3
                      ? Icons.spa_rounded
                      : Icons.arrow_forward_rounded,
                  size: 18,
                  color: GameTheme.onPrimaryOf(_isDark),
                ),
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
                        GameTheme.smoothRoute(
                          const AuthPage(isInitialAuth: true),
                        ),
                      );
                    },
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                    ),
                    child: Text(
                      'I already have an account',
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: primaryCol,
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
    ),
    );
  }

  // ── Step 0: Meet Pip Intro ─────────────────────────────────────────────
  Widget _buildStep0PipIntro(Color textPrimary, Color textSecondary) {
    const quips = [
      "Hey, I'm Pip!",
      "Tap me again, I don't bite.",
      "Alright, ready when you are!",
    ];
    final heading = quips[_pipTapCount % quips.length];
    final mood = _pipTapCount % 2 == 0 ? MascotMood.waving : MascotMood.cheering;

    // Scrollable at large accessibility text scales (the intro column
    // is taller than the screen there), centered when it fits.
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Column(
      key: const ValueKey('step_0_intro'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: () {
            FeedbackService.petTapped();
            setState(() => _pipTapCount++);
          },
          child: AnimatedScale(
            scale: _pipTapCount % 2 == 1 ? 1.06 : 1.0,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutBack,
            child: PawketsMascot(size: 136, mood: mood),
          ),
        ),
        const SizedBox(height: 22),
        TypewriterText(
          heading,
          key: ValueKey(heading),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: GameTextStyles.displayFamily,
            fontSize: 28,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Text(
            "I'm your sanctuary guide. Let's set up a few daily habits and pick a companion to grow with you.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              fontSize: 15,
              height: 1.45,
              color: textSecondary,
            ),
          ),
        ),
      ],
          ),
        ),
      ),
    );
  }

  // ── Step 1: Companion Selection ────────────────────────────────────────

  Widget _buildStep1Companion(
    Color textPrimary,
    Color textSecondary,
    Color borderSubtle,
  ) {
    final primaryCol = GameTheme.primaryOf(_isDark);

    return Column(
      key: const ValueKey('step_1'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 4),
        MascotGuideBanner(
          mascotSize: 56,
          mood: MascotMood.curious,
          message: _selectedSpecies == PetSpecies.redPanda
              ? 'Select a pet of your choice! Red Pandas love cozy mornings.'
              : _selectedSpecies == PetSpecies.forestFox
                  ? 'Select a pet of your choice! Forest Foxes are curious and quick.'
                  : _selectedSpecies == PetSpecies.snowLeopard
                      ? 'Select a pet of your choice! Snow Leopards are calm and focused.'
                      : 'Select a pet of your choice! Iron Bears are steady and loyal.',
        ),
        const SizedBox(height: 14),
        Text(
          'Choose your companion',
          style: TextStyle(
            fontFamily: GameTextStyles.displayFamily,
            fontSize: 21,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 12),

        Expanded(
          child: ListView.separated(
            physics: const ClampingScrollPhysics(),
            itemCount: _companionList.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final comp = _companionList[i];
              final isSelected = _selectedSpecies == comp.species;

              final cardBg = isSelected
                  ? GameTheme.selectedCardFill(_isDark)
                  : GameTheme.surfaceOf(_isDark);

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
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(GameRadius.xl),
                    border: Border.all(
                      color: isSelected ? primaryCol : borderSubtle,
                      width: isSelected ? 1.5 : 0.9,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: primaryCol.withValues(alpha: _isDark ? 0.16 : 0.08),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          color: GameTheme.surfaceElevatedOf(_isDark),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected
                                ? primaryCol.withValues(alpha: 0.45)
                                : borderSubtle,
                            width: 1.0,
                          ),
                        ),
                        child: Center(
                          child: PetFaceAvatar(
                            species: comp.species,
                            size: 44,
                            accessoryId: _selectedAccessoryId,
                            accentColorValue: _selectedAccentValue,
                          ),
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Text(
                          comp.name,
                          style: TextStyle(
                            fontFamily: GameTextStyles.displayFamily,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      AnimatedScale(
                        scale: isSelected ? 1.08 : 1.0,
                        duration: const Duration(milliseconds: 180),
                        child: Icon(
                          isSelected
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          size: 22,
                          color: isSelected ? primaryCol : borderSubtle,
                        ),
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

  Widget _buildStep2Name(
    Color textPrimary,
    Color textSecondary,
    Color borderSubtle,
  ) {
    final primaryCol = GameTheme.primaryOf(_isDark);

    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      child: Column(
        key: const ValueKey('step_2'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          MascotGuideBanner(
            mascotSize: 56,
            mood: _petNameCtl.text.trim().isEmpty
                ? MascotMood.curious
                : MascotMood.happy,
            message: _petNameCtl.text.trim().isEmpty
                ? 'Give your ${_companionList.firstWhere((c) => c.species == _selectedSpecies).name} a name of your choice!'
                : 'Give your companion a name of your choice. ${_petNameCtl.text.trim()} fits really well!',
          ),
          const SizedBox(height: 14),
          Text(
            'Name Your Companion',
            style: TextStyle(
              fontFamily: GameTextStyles.displayFamily,
              fontSize: 21,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Column(
              children: [
                // Live hatchling preview: every choice below updates this
                // pet immediately, and PetCanvas is tappable, so saying
                // hello is the first bit of care they receive.
                PetCanvas(
                  pet: _previewPet(),
                  size: 168,
                  showAmbientGlow: false,
                    ),
                const SizedBox(height: 4),
                Text(
                  'Starts as a Level 1 Egg · Tap to say hello',
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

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
            onChanged: (_) => setState(() {}),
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
                color: GameTheme.textMutedOf(_isDark),
              ),
              filled: true,
              fillColor: GameTheme.surfaceElevatedOf(_isDark),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(GameRadius.lgSmall),
                borderSide: BorderSide(color: borderSubtle, width: 1.0),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(GameRadius.lgSmall),
                borderSide: BorderSide(color: borderSubtle, width: 1.0),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(GameRadius.lgSmall),
                borderSide: BorderSide(
                  color: primaryCol,
                  width: 1.6,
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
              final isChosen = _petNameCtl.text.trim() == name;
              return GestureDetector(
                onTap: () {
                  FeedbackService.lightTap();
                  setState(() => _petNameCtl.text = name);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7.5,
                  ),
                  decoration: BoxDecoration(
                    color: isChosen
                        ? primaryCol
                        : GameTheme.surfaceElevatedOf(_isDark),
                    borderRadius: BorderRadius.circular(GameRadius.pill),
                    border: Border.all(
                      color: isChosen ? primaryCol : borderSubtle,
                      width: 1.0,
                    ),
                  ),
                  child: Text(
                    name,
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 12.5,
                      fontWeight: isChosen ? FontWeight.w700 : FontWeight.w600,
                      color: isChosen
                          ? GameTheme.onPrimaryOf(_isDark)
                          : textPrimary,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 22),

          // Accessory: the free starter style piece (the rest of the
          // cosmetic catalog stays adventure loot, as before).
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Accessory',
              style: TextStyle(
                fontFamily: GameTextStyles.bodyFamily,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (accessoryId, label) in _accessoryOptions)
                GestureDetector(
                  onTap: () {
                    FeedbackService.lightTap();
                    setState(() => _selectedAccessoryId = accessoryId);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    constraints: const BoxConstraints(minHeight: 48),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: _selectedAccessoryId == accessoryId
                          ? primaryCol
                          : GameTheme.surfaceElevatedOf(_isDark),
                      borderRadius: BorderRadius.circular(GameRadius.pill),
                      border: Border.all(
                        color: _selectedAccessoryId == accessoryId
                            ? primaryCol
                            : borderSubtle,
                        width: 1.0,
                      ),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 12.5,
                        fontWeight: _selectedAccessoryId == accessoryId
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: _selectedAccessoryId == accessoryId
                            ? GameTheme.onPrimaryOf(_isDark)
                            : textPrimary,
                      ),
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 18),

          // Accessory accent color. "Natural" keeps the piece's own
          // color; anything else tints it (stored only if chosen).
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Accessory Color',
              style: TextStyle(
                fontFamily: GameTextStyles.bodyFamily,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final (label, value) in _accentOptions)
                GestureDetector(
                  onTap: () {
                    FeedbackService.lightTap();
                    setState(() => _selectedAccentValue = value);
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedScale(
                        scale: _selectedAccentValue == value ? 1.08 : 1.0,
                        duration: const Duration(milliseconds: 180),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: value != null
                                ? Color(value)
                                : GameTheme.surfaceElevatedOf(_isDark),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _selectedAccentValue == value
                                  ? primaryCol
                                  : borderSubtle,
                              width: _selectedAccentValue == value ? 2.5 : 1.0,
                            ),
                          ),
                          child: _selectedAccentValue == value
                              ? Icon(
                                  Icons.check_rounded,
                                  size: 19,
                                  color: value == null
                                      ? primaryCol
                                      : Colors.white,
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        label,
                        style: TextStyle(
                          fontFamily: GameTextStyles.bodyFamily,
                          fontSize: 10.5,
                          fontWeight: _selectedAccentValue == value
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: _selectedAccentValue == value
                              ? textPrimary
                              : textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Step 3: Starter Rituals ────────────────────────────────────────────

  Widget _buildStep3Habits(
    Color textPrimary,
    Color textSecondary,
    Color borderSubtle,
  ) {
    final primaryCol = GameTheme.primaryOf(_isDark);

    return Column(
      key: const ValueKey('step_3'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 4),
        MascotGuideBanner(
          mascotSize: 56,
          mood: _selectedHabits.isNotEmpty
              ? MascotMood.happy
              : MascotMood.calm,
          message: _selectedHabits.isEmpty
              ? 'Pick any starting habit below. You can always change these later.'
              : _selectedHabits.length == 1
                  ? 'Starting with 1 habit keeps things simple and easy to stick with.'
                  : _selectedHabits.length == 3
                      ? "Let's select some starting habits to build your daily rhythm!"
                      : _selectedHabits.length == 4
                          ? 'All 4 starting habits picked! Take them one step at a time.'
                          : '2 starting habits picked. Nice and steady!',
        ),
        const SizedBox(height: 14),
        Text(
          'Starter Habits',
          style: TextStyle(
            fontFamily: GameTextStyles.displayFamily,
            fontSize: 21,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 10),

        Expanded(
          child: ListView.separated(
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
            itemCount: _starterHabitList.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final habit = _starterHabitList[i];
              final isChecked = _selectedHabits.contains(habit.id);

              final cardBg = isChecked
                  ? GameTheme.selectedCardFill(_isDark)
                  : GameTheme.surfaceOf(_isDark);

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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(GameRadius.xl),
                    border: Border.all(
                      color: isChecked ? primaryCol : borderSubtle,
                      width: isChecked ? 1.5 : 0.9,
                    ),
                    boxShadow: isChecked
                        ? [
                            BoxShadow(
                              color: primaryCol.withValues(alpha: _isDark ? 0.16 : 0.08),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: isChecked
                              ? primaryCol.withValues(alpha: 0.16)
                              : GameTheme.surfaceElevatedOf(_isDark),
                          borderRadius: BorderRadius.circular(GameRadius.md),
                        ),
                        child: Icon(
                          habit.icon,
                          size: 21,
                          color: isChecked ? primaryCol : textSecondary,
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
                                fontWeight: FontWeight.w700,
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
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: GameTheme.surfaceElevatedOf(_isDark),
                              borderRadius:
                                  BorderRadius.circular(GameRadius.pill),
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
                          const SizedBox(height: 4),
                          Text(
                            '+${GameConstants.xpMedium} XP',
                            style: TextStyle(
                              fontFamily: GameTextStyles.monoFamily,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: GameTheme.amberText(_isDark),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        isChecked
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: 21,
                        color: isChecked ? primaryCol : borderSubtle,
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
  final String traitBadge;
  final String temperament;

  const _CompanionData({
    required this.species,
    required this.name,
    required this.defaultName,
    required this.traitBadge,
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
