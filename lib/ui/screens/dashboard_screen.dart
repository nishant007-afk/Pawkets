import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/habit.dart';
import '../../models/pet.dart';
import '../../models/user_profile.dart';
import '../../providers/app_providers.dart';
import '../../core/theme/game_theme.dart';
import '../widgets/pet_canvas.dart';
import '../widgets/streak_badge.dart';
import '../widgets/duo_progress_bar.dart';
import '../widgets/rank_badge.dart';
import '../widgets/rewarded_ad_dialog.dart';
import '../widgets/pet_evolution_dialog.dart';
import '../widgets/shimmer_skeleton.dart';
import '../widgets/habit_toggle_toast.dart';
import '../widgets/habit_quick_action_sheet.dart';
import '../widgets/spotlight_tutorial_overlay.dart';
import '../widgets/tactile_widgets.dart';
import '../dialogs/adventure_discovery_dialog.dart';
import '../../services/adventure_service.dart';
import 'pet_garden_screen.dart';
import '../../services/feedback_service.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  final VoidCallback onNavigateToHabits;

  const DashboardScreen({super.key, required this.onNavigateToHabits});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen>
    with TickerProviderStateMixin {
  bool _isLoading = false;
  bool _isFeeding = false;
  int _lastFedAmount = 0;
  bool _isCompletedExpanded = true;
  bool _showTutorial = false;
  final GlobalKey _petKey = GlobalKey();
  final GlobalKey _habitKey = GlobalKey();
  final GlobalKey _feedKey = GlobalKey();
  final ScrollController _scrollController = ScrollController();
  HabitTimeOfDay? _timeFilter;
  late final AnimationController _feedAnimCtl;
  late final Animation<double> _jumpAnim;

  @override
  void initState() {
    super.initState();
    _feedAnimCtl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _jumpAnim = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: -16.0)
            .chain(CurveTween(curve: Curves.easeOutQuad)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: -16.0, end: 0.0)
            .chain(CurveTween(curve: Curves.bounceOut)),
        weight: 60,
      ),
    ]).animate(_feedAnimCtl);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(habitsProvider.notifier).recheckRollover();
      _checkStarterPet();
      _initRecoveryBanner();
      final storage = ref.read(storageServiceProvider);
      if (!storage.loadHasSeenTutorial()) {
        setState(() => _showTutorial = true);
      }
      setState(() => _isLoading = false);
    });
  }

  @override
  void dispose() {
    _feedAnimCtl.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _checkStarterPet() {
    final storage = ref.read(storageServiceProvider);
    if (!storage.loadHasSelectedStarterPet() && !storage.loadHasSeenTutorial()) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const PetGardenScreen(isStarterSelection: true),
        ),
      );
    }
  }

  // ── Inline recovery messaging (replaces the blocking make-up dialog) ────
  //
  // Runs once per day after the rollover has already spent any available
  // shield. Two calm cases, rendered as a dismissible banner instead of a
  // modal: yesterday was shielded (positive), or the streak broke (gentle).

  String? _recoveryMessage;
  String? _recoveryHabitId;
  bool _recoveryCanShield = false;

  void _initRecoveryBanner() {
    final storage = ref.read(storageServiceProvider);
    final now = DateTime.now();
    final todayKey = Habit.formatDate(now);
    final yesterdayKey = Habit.formatDate(
      now.subtract(const Duration(days: 1)),
    );
    final dayBeforeKey = Habit.formatDate(
      now.subtract(const Duration(days: 2)),
    );
    final markerKey = 'hp_streak_recovery_shown_$todayKey';
    if (storage.prefs.getBool(markerKey) == true) return;

    final dailyHabits = ref
        .read(habitsProvider)
        .where((h) => !h.isArchived && h.frequency == HabitFrequency.daily);

    // A shield already absorbed the miss - say so, once, quietly.
    for (final h in dailyHabits) {
      if (h.shieldedDates.contains(yesterdayKey)) {
        storage.prefs.setBool(markerKey, true);
        if (mounted) {
          setState(() {
            _recoveryHabitId = h.id;
            _recoveryCanShield = false;
            _recoveryMessage = 'A shield kept ${h.title}\'s streak going.';
          });
        }
        return;
      }
    }

    // The streak broke. Offer a manual shield only if one is available.
    for (final h in dailyHabits) {
      if (h.currentStreak == 0 &&
          h.completedDates.contains(dayBeforeKey) &&
          !h.completedDates.contains(yesterdayKey) &&
          !h.completedDates.contains(todayKey)) {
        storage.prefs.setBool(markerKey, true);
        final shields = ref.read(profileProvider).streakShields;
        if (mounted) {
          setState(() {
            _recoveryHabitId = h.id;
            _recoveryCanShield = shields > 0;
            _recoveryMessage = shields > 0
                ? 'Yesterday slipped. A shield can bring ${h.title}\'s streak back.'
                : 'Yesterday slipped. ${h.title} starts fresh today - no pressure.';
          });
        }
        return;
      }
    }
  }

  void _useShieldFromBanner() {
    final habitId = _recoveryHabitId;
    if (habitId == null) return;
    final shields = ref.read(profileProvider).streakShields;
    if (shields <= 0) return;

    final yesterdayKey = Habit.formatDate(
      DateTime.now().subtract(const Duration(days: 1)),
    );
    final applied = ref
        .read(habitsProvider.notifier)
        .useShieldOn(habitId, yesterdayKey);
    if (applied) {
      ref.read(profileProvider.notifier).useStreakShield();
      FeedbackService.lightTap();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('Shield used. The streak is back on track.'),
            duration: Duration(seconds: 3),
          ),
        );
    }
    setState(() {
      _recoveryMessage = null;
      _recoveryHabitId = null;
      _recoveryCanShield = false;
    });
  }

  void _dismissRecoveryBanner() {
    FeedbackService.lightTap();
    setState(() {
      _recoveryMessage = null;
      _recoveryHabitId = null;
      _recoveryCanShield = false;
    });
  }

  Widget _buildRecoveryBanner({
    required Color textPrimary,
    required Color textSecondary,
    required Color surfaceRaised,
    required Color borderSubtle,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
      decoration: BoxDecoration(
        color: surfaceRaised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderSubtle),
      ),
      child: Row(
        children: [
          Icon(Icons.shield_outlined, size: 18, color: textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _recoveryMessage ?? '',
              style: TextStyle(
                fontFamily: GameTextStyles.bodyFamily,
                fontSize: 13,
                height: 1.4,
                color: textPrimary,
              ),
            ),
          ),
          if (_recoveryCanShield)
            TextButton(
              onPressed: _useShieldFromBanner,
              child: const Text(
                'Use shield',
                style: TextStyle(
                  fontFamily: GameTextStyles.bodyFamily,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: GameTheme.primary,
                ),
              ),
            ),
          IconButton(
            onPressed: _dismissRecoveryBanner,
            icon: Icon(Icons.close_rounded, size: 16, color: textSecondary),
            tooltip: 'Dismiss',
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          ),
        ],
      ),
    );
  }

  void _feedPet(int amount) async {
    final pet = ref.read(petProvider);
    if (pet.availableFoodXp <= 0) {
      return;
    }

    final actualAmount =
        amount > pet.availableFoodXp ? pet.availableFoodXp : amount;
    FeedbackService.habitCompleted();
    setState(() {
      _lastFedAmount = actualAmount;
      _isFeeding = true;
    });
    _feedAnimCtl.forward(from: 0.0);
    Future.delayed(const Duration(milliseconds: 650), () {
      if (mounted) setState(() => _isFeeding = false);
    });

    final levelUpEvent = ref.read(petProvider.notifier).feedPet(amount);

    if (levelUpEvent != null && mounted) {
      FeedbackService.levelUp();
      await PetEvolutionDialog.show(
        context,
        pet: levelUpEvent.resultingPet,
        event: levelUpEvent,
      );
      if (mounted) {
        ref
            .read(petProvider.notifier)
            .commitPendingPet(levelUpEvent.resultingPet);
      }
    }
  }

  String _getPetSpeech(Pet pet, int completedToday, int totalToday) {
    if (totalToday > 0 && completedToday == totalToday) {
      return "All done for today! We're unstoppable today.";
    }
    if (pet.availableFoodXp >= 30) {
      return "I smell points in storage! Offer them to help me grow.";
    }
    if (completedToday > 0) {
      return "Nice work. One good choice makes the next one easier.";
    }
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 8) {
      return "Good morning! Ready to start the day?";
    } else if (hour >= 8 && hour < 12) {
      return "Morning! Let's build something great today.";
    } else if (hour >= 12 && hour < 17) {
      return "A small step now keeps today moving.";
    } else if (hour >= 17 && hour < 21) {
      return "Evening reflection. How did today go?";
    } else {
      return "Winding down. Rest well tonight.";
    }
  }

  @override
  Widget build(BuildContext context) {
    final pet = ref.watch(petProvider);
    final profile = ref.watch(profileProvider);
    final allHabits = ref.watch(habitsProvider);
    final activeHabits = allHabits
        .where((h) => !h.isArchived && h.frequency == HabitFrequency.daily)
        .toList();

    final completedCount = activeHabits.where((h) => h.isCompletedToday).length;
    final totalCount = activeHabits.length;
    final filteredHabits = activeHabits.where((h) {
      if (_timeFilter == null) return true;
      return h.timeOfDay == _timeFilter ||
          h.timeOfDay == HabitTimeOfDay.anytime;
    }).toList();
    final pendingHabits = filteredHabits
        .where((h) => !h.isCompletedToday)
        .toList();
    final completedHabits = filteredHabits
        .where((h) => h.isCompletedToday)
        .toList();

    final todayFormatted = DateFormat('EEEE, MMM d').format(DateTime.now());
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final textPrimary = isDark
        ? GameTheme.darkTextPrimary
        : GameTheme.lightTextPrimary;
    final textSecondary = isDark
        ? GameTheme.darkTextSecondary
        : GameTheme.lightTextSecondary;
    final textMuted = isDark
        ? GameTheme.darkTextMuted
        : GameTheme.lightTextMuted;
    final surfaceRaised = isDark
        ? GameTheme.darkSurfaceElevated
        : GameTheme.surfaceRaised;
    final borderSubtle = isDark
        ? GameTheme.darkSurfaceBorder
        : GameTheme.surfaceBorderSubtle;

    final maxStreak = allHabits.fold<int>(
      0,
      (prev, h) => h.currentStreak > prev ? h.currentStreak : prev,
    );

    final shouldTriggerTutorial = ref.watch(tutorialTriggerProvider);
    if (shouldTriggerTutorial && !_showTutorial) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref.read(tutorialTriggerProvider.notifier).state = false;
          setState(() => _showTutorial = true);
        }
      });
    }

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF13221B) : const Color(0xFFE6F0EA),
      body: Stack(
        children: [
          AnimatedSwitcher(
            duration: GameMotion.slow,
            child: _isLoading
                ? const DashboardSkeleton(key: ValueKey('dashboard-skeleton'))
                : CustomScrollView(
                    key: const ValueKey('dashboard-content'),
                    controller: _scrollController,
                    physics: const ClampingScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: _buildWoodlandStageHeader(
                          context: context,
                          pet: pet,
                          profile: profile,
                          maxStreak: maxStreak,
                          completedCount: completedCount,
                          totalCount: totalCount,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                          textMuted: textMuted,
                          isDark: isDark,
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: _buildOverlappingHabitsSheet(
                          context: context,
                          pendingHabits: pendingHabits,
                          completedHabits: completedHabits,
                          completedCount: completedCount,
                          totalCount: totalCount,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                          textMuted: textMuted,
                          surfaceRaised: surfaceRaised,
                          borderSubtle: borderSubtle,
                          isDark: isDark,
                          pet: pet,
                        ),
                      ),
                    ],
                  ),
          ),
          if (_showTutorial)
            SpotlightTutorialOverlay(
              petKey: _petKey,
              habitKey: _habitKey,
              feedKey: _feedKey,
              onDismiss: () {
                setState(() => _showTutorial = false);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildWoodlandStageHeader({
    required BuildContext context,
    required Pet pet,
    required UserProfile profile,
    required int maxStreak,
    required int completedCount,
    required int totalCount,
    required Color textPrimary,
    required Color textSecondary,
    required Color textMuted,
    required bool isDark,
  }) {
    return Container(
      key: _petKey,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? const [Color(0xFF13221B), Color(0xFF1B3328)]
              : const [Color(0xFFE6F0EA), Color(0xFFCFE3D6)],
        ),
      ),
      child: Stack(
        children: [
          // Background Woodland Illustration Layers
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _feedAnimCtl,
              builder: (context, _) => CustomPaint(
                painter: _WoodlandStagePainter(
                  isDark: isDark,
                  animValue: _feedAnimCtl.value,
                ),
              ),
            ),
          ),

          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
              child: Column(
                children: [
                  // Top Bar: Greeting & Streak / Shield Pills
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Good day, ${profile.displayName.isNotEmpty ? profile.displayName : profile.username}!',
                            style: TextStyle(
                              fontFamily: GameTextStyles.displayFamily,
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            DateFormat('EEEE, MMM d').format(DateTime.now()),
                            style: TextStyle(
                              fontFamily: GameTextStyles.bodyFamily,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                      DuoStreakFlameBadge(
                        streakDays: maxStreak > 0 ? maxStreak : 1,
                        shields: profile.streakShields,
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Floating Habitat Pill & Sanctuary Pill
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: (isDark ? Colors.black38 : Colors.white60),
                          borderRadius: BorderRadius.circular(GameRadius.pill),
                          border: Border.all(
                            color: isDark ? Colors.white12 : Colors.white70,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.park_rounded,
                              size: 14,
                              color: isDark ? const Color(0xFF68B684) : const Color(0xFF2D6A4F),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Sunlit Meadow',
                              style: TextStyle(
                                fontFamily: GameTextStyles.bodyFamily,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          FeedbackService.lightTap();
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const PetGardenScreen(isStarterSelection: false),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: (isDark ? const Color(0xFF2D6A4F).withValues(alpha: 0.35) : Colors.white70),
                            borderRadius: BorderRadius.circular(GameRadius.pill),
                            border: Border.all(
                              color: isDark ? const Color(0xFF52B788).withValues(alpha: 0.4) : const Color(0xFF2D6A4F).withValues(alpha: 0.2),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Sanctuary →',
                                style: TextStyle(
                                  fontFamily: GameTextStyles.bodyFamily,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: isDark ? const Color(0xFF68B684) : const Color(0xFF2D6A4F),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Center Stage: Circular XP Halo & Companion
                  SizedBox(
                    width: 210,
                    height: 210,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Circular XP Progress Halo
                        CustomPaint(
                          size: const Size(210, 210),
                          painter: _XpHaloPainter(
                            progress: pet.progressToNextLevel,
                            isDark: isDark,
                          ),
                        ),

                        // Companion with Happy Jump Animation
                        AnimatedBuilder(
                          animation: _jumpAnim,
                          builder: (context, child) => Transform.translate(
                            offset: Offset(0, _jumpAnim.value),
                            child: PetCanvas(
                              pet: pet,
                              size: 190,
                              isFeeding: _isFeeding,
                              dailyCompletionRate: totalCount > 0
                                  ? completedCount / totalCount
                                  : 1.0,
                            ),
                          ),
                        ),

                        // Floating +XP Pill during feeding
                        if (_feedAnimCtl.isAnimating)
                          AnimatedBuilder(
                            animation: _feedAnimCtl,
                            builder: (context, child) {
                              final progress = _feedAnimCtl.value;
                              final opacity = (1.0 - (progress * 1.5)).clamp(0.0, 1.0);
                              final floatY = -30.0 - (progress * 40.0);
                              return Transform.translate(
                                offset: Offset(0, floatY),
                                child: Opacity(
                                  opacity: opacity,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF59E0B),
                                      borderRadius: BorderRadius.circular(GameRadius.pill),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Colors.black26,
                                          blurRadius: 8,
                                          offset: Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      '+${_lastFedAmount > 0 ? _lastFedAmount : (pet.availableFoodXp > 0 ? pet.availableFoodXp : 30)} XP',
                                      style: const TextStyle(
                                        fontFamily: GameTextStyles.monoFamily,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Companion Name & Level Pill
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        pet.name,
                        style: TextStyle(
                          fontFamily: GameTextStyles.displayFamily,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: (isDark ? const Color(0xFF68B684) : const Color(0xFF2D6A4F)).withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(GameRadius.pill),
                        ),
                        child: Text(
                          'Lv. ${pet.level}',
                          style: TextStyle(
                            fontFamily: GameTextStyles.monoFamily,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: isDark ? const Color(0xFF68B684) : const Color(0xFF2D6A4F),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 6),

                  // Pet Speech Bubble
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: (isDark ? Colors.black38 : Colors.white70),
                      borderRadius: BorderRadius.circular(GameRadius.md),
                      border: Border.all(
                        color: isDark ? Colors.white10 : Colors.white60,
                      ),
                    ),
                    child: Text(
                      '"${_getPetSpeech(pet, completedCount, totalCount)}"',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 12.5,
                        fontStyle: FontStyle.italic,
                        color: textSecondary,
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Full-Width Smooth XP Progress Bar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${pet.petStage.title} · Stage ${pet.petStage.stageNumber}',
                        style: TextStyle(
                          fontFamily: GameTextStyles.bodyFamily,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: textSecondary,
                        ),
                      ),
                      Text(
                        '${pet.currentXp} / ${pet.requiredXpForNextLevel} XP',
                        style: TextStyle(
                          fontFamily: GameTextStyles.monoFamily,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  DuoProgressBar(
                    value: pet.progressToNextLevel,
                    height: 9,
                  ),

                  const SizedBox(height: 14),

                  // Feed Button
                  if (pet.availableFoodXp > 0)
                    TactileButton(
                      key: _feedKey,
                      text: 'Feed ${pet.name} (+${pet.availableFoodXp} XP)',
                      icon: const Icon(
                        Icons.restaurant_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                      height: 48,
                      color: isDark ? GameTheme.primaryLight : GameTheme.primary,
                      textColor: isDark ? const Color(0xFF0E1712) : Colors.white,
                      bottomLipColor: isDark ? const Color(0xFF3B7A56) : const Color(0xFF1B4332),
                      onPressed: () => _feedPet(pet.availableFoodXp),
                    )
                  else
                    Container(
                      key: _feedKey,
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.black26 : Colors.white60,
                        borderRadius: BorderRadius.circular(GameRadius.lg),
                        border: Border.all(
                          color: isDark ? Colors.white10 : Colors.white60,
                        ),
                      ),
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.restaurant_rounded, size: 16, color: textMuted),
                            const SizedBox(width: 8),
                            Text(
                              'No treats stored · Complete a habit',
                              style: TextStyle(
                                fontFamily: GameTextStyles.bodyFamily,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverlappingHabitsSheet({
    required BuildContext context,
    required List<Habit> pendingHabits,
    required List<Habit> completedHabits,
    required int completedCount,
    required int totalCount,
    required Color textPrimary,
    required Color textSecondary,
    required Color textMuted,
    required Color surfaceRaised,
    required Color borderSubtle,
    required bool isDark,
    required Pet pet,
  }) {
    return Transform.translate(
      offset: const Offset(0, -20),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF111614) : const Color(0xFFF7F5F0),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(32),
            topRight: Radius.circular(32),
          ),
          border: Border.all(
            color: isDark ? GameTheme.darkSurfaceBorder : GameTheme.surfaceBorder,
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.05),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 60),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Center sheet handle indicator
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: (isDark ? Colors.white24 : Colors.black12),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Inline streak recovery banner
            if (_recoveryMessage != null) ...[
              _buildRecoveryBanner(
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                surfaceRaised: surfaceRaised,
                borderSubtle: borderSubtle,
              ),
              const SizedBox(height: 14),
            ],

            // Section Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Today's Habits",
                      style: TextStyle(
                        fontFamily: GameTextStyles.displayFamily,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    Text(
                      '$completedCount of $totalCount completed',
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 12,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Habits segment filters
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  _buildSegmentPill(
                    label: 'All',
                    timeOfDay: null,
                    isDark: isDark,
                    surfaceRaised: surfaceRaised,
                    textPrimary: textPrimary,
                    textMuted: textMuted,
                  ),
                  const SizedBox(width: 8),
                  _buildSegmentPill(
                    label: 'Morning',
                    timeOfDay: HabitTimeOfDay.morning,
                    isDark: isDark,
                    surfaceRaised: surfaceRaised,
                    textPrimary: textPrimary,
                    textMuted: textMuted,
                  ),
                  const SizedBox(width: 8),
                  _buildSegmentPill(
                    label: 'Afternoon',
                    timeOfDay: HabitTimeOfDay.afternoon,
                    isDark: isDark,
                    surfaceRaised: surfaceRaised,
                    textPrimary: textPrimary,
                    textMuted: textMuted,
                  ),
                  const SizedBox(width: 8),
                  _buildSegmentPill(
                    label: 'Evening',
                    timeOfDay: HabitTimeOfDay.evening,
                    isDark: isDark,
                    surfaceRaised: surfaceRaised,
                    textPrimary: textPrimary,
                    textMuted: textMuted,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Habits List
            if (pendingHabits.isNotEmpty) ...[
              for (int i = 0; i < pendingHabits.length; i++) ...[
                _buildDashboardHabitItem(
                  key: i == 0 ? _habitKey : null,
                  habit: pendingHabits[i],
                  onToggle: () {
                    FeedbackService.habitCompleted();
                    final habit = pendingHabits[i];
                    final result = ref
                        .read(habitsProvider.notifier)
                        .toggleHabit(habit.id);
                    HabitToggleFeedback.afterToggle(
                      context,
                      ref,
                      habitId: habit.id,
                      result: result,
                    );
                  },
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                  borderSubtle: borderSubtle,
                  isDark: isDark,
                ),
                if (i < pendingHabits.length - 1)
                  const SizedBox(height: 8),
              ],
            ] else if (totalCount > 0 && pendingHabits.isEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 20,
                  horizontal: 8,
                ),
                child: Center(
                  child: Text(
                    _timeFilter == null
                        ? 'All daily rituals complete for today.'
                        : 'All ${_timeFilter!.label.toLowerCase()} rituals completed.',
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 13,
                      fontStyle: FontStyle.italic,
                      color: textSecondary,
                    ),
                  ),
                ),
              ),
            ] else if (totalCount == 0) ...[
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 24,
                  horizontal: 16,
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: GameTheme.primary.withValues(
                          alpha: 0.1,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.spa_outlined,
                        size: 30,
                        color: GameTheme.primary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'No Habits Yet',
                      style: TextStyle(
                        fontFamily: GameTextStyles.displayFamily,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Create your first daily routine to begin growing together.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 13,
                        color: textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: widget.onNavigateToHabits,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: GameTheme.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            GameRadius.pill,
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                      ),
                      child: const Text(
                        'Add Habit',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 16,
                  horizontal: 4,
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: GameTheme.accentGold.withValues(
                          alpha: 0.15,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.auto_awesome_rounded,
                        color: GameTheme.accentGold,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'All Done for Today',
                            style: TextStyle(
                              fontFamily: GameTextStyles.displayFamily,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Rest well, friend. Your consistency nourishes ${pet.name}.',
                            style: TextStyle(
                              fontFamily: GameTextStyles.bodyFamily,
                              fontSize: 12.5,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // ── Completed Today (Collapsible Accordion) ───────────
            if (completedHabits.isNotEmpty) ...[
              const SizedBox(height: 18),
              GestureDetector(
                onTap: () {
                  FeedbackService.lightTap();
                  setState(() => _isCompletedExpanded = !_isCompletedExpanded);
                },
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Completed today (${completedHabits.length})',
                        style: TextStyle(
                          fontFamily: GameTextStyles.displayFamily,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                      Icon(
                        _isCompletedExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: textSecondary,
                        size: 22,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (_isCompletedExpanded) ...[
                for (int i = 0; i < completedHabits.length; i++) ...[
                  _buildDashboardHabitItem(
                    key: pendingHabits.isEmpty && i == 0 ? _habitKey : null,
                    habit: completedHabits[i],
                    onToggle: () {
                      FeedbackService.habitCompleted();
                      final habit = completedHabits[i];
                      final result = ref
                          .read(habitsProvider.notifier)
                          .toggleHabit(habit.id);
                      HabitToggleFeedback.afterToggle(
                        context,
                        ref,
                        habitId: habit.id,
                        result: result,
                      );
                    },
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                    borderSubtle: borderSubtle,
                    isDark: isDark,
                  ),
                  if (i < completedHabits.length - 1)
                    const SizedBox(height: 8),
                ],
              ],
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSegmentPill({
    required String label,
    required HabitTimeOfDay? timeOfDay,
    required bool isDark,
    required Color surfaceRaised,
    required Color textPrimary,
    required Color textMuted,
  }) {
    final isSelected = _timeFilter == timeOfDay;
    return GestureDetector(
        onTap: () {
          FeedbackService.lightTap();
          setState(() => _timeFilter = timeOfDay);
        },
        child: AnimatedContainer(
        duration: GameMotion.base,
        curve: GameMotion.standard,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected
              ? GameTheme.primary.withValues(alpha: isDark ? 0.24 : 0.12)
              : surfaceRaised,
          borderRadius: BorderRadius.circular(GameRadius.pill),
          border: Border.all(
            color: isSelected
                ? GameTheme.primary.withValues(alpha: 0.45)
                : Colors.transparent,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 11.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? GameTheme.primary : textMuted,
          ),
        ),
      ),
    );
  }

  Widget _buildDashboardHabitItem({
    Key? key,
    required Habit habit,
    required VoidCallback onToggle,
    required Color textPrimary,
    required Color textSecondary,
    required Color borderSubtle,
    required bool isDark,
  }) {
    return _DashboardHabitRow(
      key: key,
      habit: habit,
      onToggle: onToggle,
      textPrimary: textPrimary,
      textSecondary: textSecondary,
      borderSubtle: borderSubtle,
      isDark: isDark,
    );
  }
}

class _DashboardHabitRow extends StatefulWidget {
  final Habit habit;
  final VoidCallback onToggle;
  final Color textPrimary;
  final Color textSecondary;
  final Color borderSubtle;
  final bool isDark;

  const _DashboardHabitRow({
    super.key,
    required this.habit,
    required this.onToggle,
    required this.textPrimary,
    required this.textSecondary,
    required this.borderSubtle,
    required this.isDark,
  });

  @override
  State<_DashboardHabitRow> createState() => _DashboardHabitRowState();
}

class _DashboardHabitRowState extends State<_DashboardHabitRow>
    with SingleTickerProviderStateMixin {
  bool _isPressed = false;
  late final AnimationController _bounceController;
  late final Animation<double> _scaleAnimation;
  bool _showFloatingXp = false;

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.8, end: 1.25)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.25, end: 1.0)
            .chain(CurveTween(curve: Curves.elasticOut)),
        weight: 55,
      ),
    ]).animate(_bounceController);
  }

  @override
  void dispose() {
    _bounceController.dispose();
    super.dispose();
  }

  void _handleToggle() {
    final wasDone = widget.habit.isCompletedToday;
    if (!wasDone) {
      _bounceController.forward(from: 0.0);
      setState(() => _showFloatingXp = true);
      Future.delayed(const Duration(milliseconds: 900), () {
        if (mounted) setState(() => _showFloatingXp = false);
      });
    }
    widget.onToggle();
  }

  @override
  Widget build(BuildContext context) {
    final habit = widget.habit;
    final isDone = habit.isCompletedToday;

    // Duolingo Warm Woodland tactile styling
    final Color cardBg;
    final Color cardBorder;
    final Color bottomLip;
    final Color titleColor;

    if (isDone) {
      cardBg = widget.isDark
          ? GameTheme.selectedFillDark
          : GameTheme.selectedFillLight;
      cardBorder = widget.isDark
          ? GameTheme.selectedBorderDark
          : GameTheme.selectedBorderLight;
      bottomLip = widget.isDark
          ? const Color(0xFF3B7A56)
          : const Color(0xFF1B4332);
      titleColor = widget.isDark
          ? GameTheme.darkTextPrimary
          : GameTheme.lightTextPrimary;
    } else {
      cardBg = widget.isDark ? GameTheme.darkSurfaceCard : Colors.white;
      cardBorder = widget.isDark
          ? GameTheme.darkSurfaceBorder
          : GameTheme.surfaceBorder;
      bottomLip = widget.isDark
          ? GameTheme.darkSurfaceBorderBottom
          : GameTheme.surfaceBorderBottom;
      titleColor = widget.textPrimary;
    }

    final double translateY = _isPressed ? 2.5 : 0.0;
    final double currentBottomBorder = _isPressed ? 1.0 : (isDone ? 3.0 : 3.5);

    return Semantics(
      label:
          '${habit.title}${habit.isCompletedToday ? ', completed' : ''}, ${habit.currentStreak} day streak, ${habit.xpReward} points',
      button: true,
      child: GestureDetector(
        onTapDown: (_) {
          FeedbackService.lightTap();
          setState(() => _isPressed = true);
        },
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        onTap: _handleToggle,
        onLongPress: () {
          FeedbackService.lightTap();
          HabitQuickActionSheet.show(context, habit);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 60),
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(0.0, translateY, 0.0),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(GameRadius.lg),
            border: Border(
              top: BorderSide(color: cardBorder, width: isDone ? 2.0 : 1.5),
              left: BorderSide(color: cardBorder, width: isDone ? 2.0 : 1.5),
              right: BorderSide(color: cardBorder, width: isDone ? 2.0 : 1.5),
              bottom: BorderSide(color: bottomLip, width: currentBottomBorder),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
            child: Row(
              children: [
                // Spring scale animated checkbox
                AnimatedBuilder(
                  animation: _bounceController,
                  builder: (context, child) {
                    final scale = _bounceController.isAnimating
                        ? _scaleAnimation.value
                        : (isDone ? 1.0 : 0.85);
                    return Transform.scale(
                      scale: scale,
                      child: child,
                    );
                  },
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDone ? GameTheme.primary : Colors.transparent,
                      border: Border.all(
                        color: isDone
                            ? GameTheme.primary
                            : (widget.isDark
                                ? GameTheme.darkTextMuted.withValues(alpha: 0.5)
                                : const Color(0xFFCBD5E1)),
                        width: 2.0,
                      ),
                    ),
                    child: Center(
                      child: isDone
                          ? const Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: Colors.white,
                            )
                          : null,
                    ),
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
                          color: isDone
                              ? titleColor.withValues(alpha: 0.65)
                              : titleColor,
                          decoration: isDone ? TextDecoration.lineThrough : null,
                          decorationColor: titleColor.withValues(alpha: 0.65),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Text(
                            habit.category.name,
                            style: TextStyle(
                              fontFamily: GameTextStyles.bodyFamily,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: widget.textSecondary,
                            ),
                          ),
                          Text(
                            ' · +${habit.xpReward} XP',
                            style: TextStyle(
                              fontFamily: GameTextStyles.bodyFamily,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: GameTheme.accent,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (_showFloatingXp)
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, child) {
                      return Transform.translate(
                        offset: Offset(0, -18 * value),
                        child: Opacity(
                          opacity: (1.0 - value).clamp(0.0, 1.0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: GameTheme.amberFill(widget.isDark),
                              borderRadius:
                                  BorderRadius.circular(GameRadius.pill),
                            ),
                            child: Text(
                              '+${habit.xpReward} XP',
                              style: const TextStyle(
                                fontFamily: GameTextStyles.monoFamily,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF16241C),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  )
                else if (habit.currentStreak > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: GameTheme.accent
                          .withValues(alpha: widget.isDark ? 0.2 : 0.12),
                      borderRadius: BorderRadius.circular(GameRadius.pill),
                      border: Border.all(
                        color: GameTheme.accent.withValues(alpha: 0.3),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.local_fire_department_rounded,
                          size: 13,
                          color: GameTheme.accent,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '${habit.currentStreak}',
                          style: const TextStyle(
                            fontFamily: GameTextStyles.monoFamily,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: GameTheme.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(width: 4),
                IconButton(
                  icon: const Icon(Icons.more_vert_rounded, size: 18),
                  color: widget.textSecondary.withValues(alpha: 0.6),
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 28, minHeight: 28),
                  tooltip: 'Quick adjust',
                  onPressed: () {
                    FeedbackService.lightTap();
                    HabitQuickActionSheet.show(context, habit);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Adventure Status Widgets ────────────────────────────────────

class _AdventureStatusBanner extends StatelessWidget {
  final Pet pet;
  final Color textSecondary;
  final Color textMuted;

  const _AdventureStatusBanner({
    required this.pet,
    required this.textSecondary,
    required this.textMuted,
  });

  @override
  Widget build(BuildContext context) {
    final elapsed = pet.adventureStartedAt != null
        ? DateTime.now().difference(pet.adventureStartedAt!)
        : Duration.zero;
    final remaining =
        Duration(hours: AdventureService.explorationDurationHours) - elapsed;
    final hoursLeft = remaining.inHours;
    final minsLeft = remaining.inMinutes % 60;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: GameTheme.accentCyan.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(GameRadius.lg),
        border: Border.all(color: GameTheme.accentCyan.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: const AlwaysStoppedAnimation<Color>(
                GameTheme.accentCyan,
              ),
              value:
                  elapsed.inMinutes /
                  (AdventureService.explorationDurationHours * 60),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${pet.name} is exploring...',
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hoursLeft > 0
                      ? 'Returns in ${hoursLeft}h ${minsLeft}m'
                      : 'Returns in ${minsLeft}m',
                  style: const TextStyle(
                    fontFamily: GameTextStyles.monoFamily,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: GameTheme.accentCyan,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.explore_rounded,
            size: 18,
            color: GameTheme.accentCyan.withValues(alpha: 0.6),
          ),
        ],
      ),
    );
  }
}

class _DiscoveryReadyBanner extends StatelessWidget {
  final String petName;
  final Color textSecondary;

  const _DiscoveryReadyBanner({
    required this.petName,
    required this.textSecondary,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        final petNotifier = ProviderScope.containerOf(context)
            .read(petProvider.notifier);
        final discovery = petNotifier.claimDiscovery();
        if (discovery != null) {
          final pet = ProviderScope.containerOf(context).read(petProvider);
          final flavorText = AdventureService.getAdventureFlavorText(pet);
          if (discovery.xpBonus > 0) {
            petNotifier.addBonusFoodXp(discovery.xpBonus);
          }
          FeedbackService.habitCompleted();
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (ctx) => AdventureDiscoveryDialog(
              discovery: discovery,
              petName: petName,
              flavorText: flavorText,
              onDismiss: () => Navigator.of(ctx).pop(),
            ),
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: GameTheme.accentGold.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(GameRadius.lg),
          border: Border.all(
            color: GameTheme.accentGold.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.card_giftcard_rounded,
              size: 18,
              color: GameTheme.accentGold,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$petName found something!',
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Tap to see discovery',
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: GameTheme.accentGold,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: GameTheme.accentGold.withValues(alpha: 0.6),
            ),
          ],
        ),
      ),
    );
  }
}

class _EnergyBarBanner extends StatelessWidget {
  final int energy;
  final int maxEnergy;
  final Color textMuted;
  final bool isDark;

  const _EnergyBarBanner({
    required this.energy,
    required this.maxEnergy,
    required this.textMuted,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final progress = energy / maxEnergy;
    final percentage = (progress * 100).round();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.04)
            : Colors.black.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(GameRadius.md),
      ),
      child: Row(
        children: [
          Icon(
            Icons.bolt_rounded,
            size: 14,
            color: GameTheme.primary.withValues(alpha: 0.7),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Adventure Energy',
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: textMuted,
                      ),
                    ),
                    Text(
                      '$percentage%',
                      style: const TextStyle(
                        fontFamily: GameTextStyles.monoFamily,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: GameTheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 3,
                    backgroundColor: isDark ? Colors.white12 : Colors.black12,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      GameTheme.primary,
                    ),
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

class _WoodlandStagePainter extends CustomPainter {
  final bool isDark;
  final double animValue;

  const _WoodlandStagePainter({required this.isDark, required this.animValue});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Woodland Sky Gradient
    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? const [Color(0xFF13221B), Color(0xFF1B3328)]
            : const [Color(0xFFE6F0EA), Color(0xFFCFE3D6)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), skyPaint);

    // 2. Soft Ambient Sun/Moon Glow
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          (isDark ? const Color(0xFF52B788) : const Color(0xFFFEF3C7))
              .withValues(alpha: isDark ? 0.15 : 0.45),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(w * 0.5, h * 0.32),
          radius: w * 0.45,
        ),
      );
    canvas.drawCircle(Offset(w * 0.5, h * 0.32), w * 0.45, glowPaint);

    // 3. Distant Soft Pine Silhouettes
    final pinePaint = Paint()
      ..color = (isDark ? const Color(0xFF0F291E) : const Color(0xFFB5D1C0))
          .withValues(alpha: 0.5)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < 7; i++) {
      final px = (w / 6) * i;
      final py = h * 0.52;
      final pineTree = Path()
        ..moveTo(px, py - 32)
        ..lineTo(px + 18, py + 8)
        ..lineTo(px - 18, py + 8)
        ..close()
        ..moveTo(px, py - 48)
        ..lineTo(px + 14, py - 16)
        ..lineTo(px - 14, py - 16)
        ..close();
      canvas.drawPath(pineTree, pinePaint);
    }

    // 4. Rolling Mossy Foreground Hills
    final hillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? const [Color(0xFF18382B), Color(0xFF12281F)]
            : const [Color(0xFFA3C9B2), Color(0xFF8BB79D)],
      ).createShader(Rect.fromLTWH(0, h * 0.45, w, h * 0.55));

    final hillPath = Path()
      ..moveTo(0, h * 0.58)
      ..quadraticBezierTo(w * 0.25, h * 0.50, w * 0.50, h * 0.54)
      ..quadraticBezierTo(w * 0.78, h * 0.58, w, h * 0.50)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(hillPath, hillPaint);

    // 5. Gentle Floating Botanical / Firefly Particles
    final particlePaint = Paint()
      ..color = (isDark ? const Color(0xFFFDE047) : const Color(0xFF52B788))
          .withValues(alpha: isDark ? 0.65 : 0.35);
    for (int i = 0; i < 6; i++) {
      final angle = animValue * 2 * math.pi + (i * 1.05);
      final px = (w * 0.15) + (i * (w * 0.14)) + math.cos(angle) * 12;
      final py = (h * 0.25) + math.sin(angle * 1.3) * 20;
      canvas.drawCircle(Offset(px, py), 2.2, particlePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _WoodlandStagePainter oldDelegate) =>
      oldDelegate.isDark != isDark || oldDelegate.animValue != animValue;
}

class _XpHaloPainter extends CustomPainter {
  final double progress;
  final bool isDark;

  const _XpHaloPainter({required this.progress, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 4;

    // Track
    final trackPaint = Paint()
      ..color = Colors.white.withValues(alpha: isDark ? 0.12 : 0.60)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0;
    canvas.drawCircle(center, radius, trackPaint);

    // Progress Arc
    if (progress > 0.0) {
      final progressPaint = Paint()
        ..color = isDark ? const Color(0xFF68B684) : const Color(0xFF2D6A4F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        progress.clamp(0.0, 1.0) * 2 * math.pi,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _XpHaloPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.isDark != isDark;
}
