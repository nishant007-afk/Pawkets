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
import '../widgets/pet_evolution_dialog.dart';
import '../widgets/shimmer_skeleton.dart';
import '../widgets/habit_toggle_toast.dart';
import '../widgets/habit_quick_action_sheet.dart';
import '../widgets/tactile_widgets.dart';
import '../dialogs/adventure_discovery_dialog.dart';
import '../../services/adventure_service.dart';
import 'create_habit_page.dart';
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
  final ScrollController _scrollController = ScrollController();
  HabitTimeOfDay? _timeFilter;
  late final AnimationController _feedAnimCtl;
  late final AnimationController _ambientStageCtl;
  late final Animation<double> _jumpAnim;

  @override
  void initState() {
    super.initState();
    _feedAnimCtl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _ambientStageCtl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5600),
    )..repeat(reverse: true);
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

      setState(() => _isLoading = false);
    });
  }

  @override
  void dispose() {
    _feedAnimCtl.dispose();
    _ambientStageCtl.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _checkStarterPet() {
    final storage = ref.read(storageServiceProvider);
    if (!storage.loadHasSelectedStarterPet() && !storage.loadHasSeenTutorial()) {
      Navigator.push(
        context,
        GameTheme.smoothRoute(
          const PetGardenScreen(isStarterSelection: true),
        ),
      );
    }
  }

  // ── Inline recovery messaging ──────────────────────────────────────────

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
      return "All done for today! We're unstoppable together.";
    }
    if (pet.availableFoodXp >= 30) {
      return "I smell treats ready! Feed me to help me grow.";
    }
    if (completedToday > 0) {
      return "Nice work! One small ritual makes the next one easier.";
    }
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) {
      return "Good morning! Ready for our first ritual?";
    } else if (hour >= 12 && hour < 17) {
      return "A mindful step now keeps today moving.";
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

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final textPrimary = GameTheme.textPrimaryOf(isDark);
    final textSecondary = GameTheme.textSecondaryOf(isDark);
    final textMuted = GameTheme.textMutedOf(isDark);
    final surfaceRaised = GameTheme.surfaceElevatedOf(isDark);
    final borderSubtle = GameTheme.borderOf(isDark);

    final maxStreak = allHabits.fold<int>(
      0,
      (prev, h) => h.currentStreak > prev ? h.currentStreak : prev,
    );

    return Scaffold(
      backgroundColor: GameTheme.canvasOf(isDark),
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
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final primaryCol = GameTheme.primaryOf(isDark);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? const [Color(0xFF141110), Color(0xFF1D1816)]
              : const [Color(0xFFFAF7F2), Color(0xFFF3ECE3)],
        ),
      ),
      child: Stack(
        children: [
          // Background Woodland Illustration Layers (Continuously Animated)
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _ambientStageCtl,
              builder: (context, _) => CustomPaint(
                painter: _WoodlandStagePainter(
                  isDark: isDark,
                  animValue: reduceMotion ? 0.5 : _ambientStageCtl.value,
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
                  // Top Bar: Greeting & Honest Streak / Shield Pills
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Good day, ${profile.effectiveDisplayName}!',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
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
                      ),
                      const SizedBox(width: 8),
                      DuoStreakFlameBadge(
                        streakDays: maxStreak,
                        shields: profile.streakShields,
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  // Center Stage: Circular XP Halo & Companion
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      FeedbackService.lightTap();
                      Navigator.push(
                        context,
                        GameTheme.smoothRoute(const PetGardenScreen()),
                      );
                    },
                    child: SizedBox(
                      width: 175,
                      height: 175,
                      child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Single Clean Circular XP Progress Halo
                        CustomPaint(
                          size: const Size(175, 175),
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
                              size: 155,
                              isFeeding: _isFeeding,
                              showAmbientGlow: false,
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
                              final opacity =
                                  (1.0 - (progress * 1.5)).clamp(0.0, 1.0);
                              final floatY = -25.0 - (progress * 35.0);
                              return Transform.translate(
                                offset: Offset(0, floatY),
                                child: Opacity(
                                  opacity: opacity,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF59E0B),
                                      borderRadius: BorderRadius.circular(
                                        GameRadius.pill,
                                      ),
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
                  ),

                  const SizedBox(height: 6),

                  // Companion Name & Tappable Level / Evolution Pill
                  GestureDetector(
                    onTap: () {
                      FeedbackService.lightTap();
                      Navigator.push(
                        context,
                        GameTheme.smoothRoute(const PetGardenScreen()),
                      );
                    },
                    behavior: HitTestBehavior.opaque,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          pet.name,
                          style: TextStyle(
                            fontFamily: GameTextStyles.displayFamily,
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: primaryCol.withValues(alpha: 0.18),
                            borderRadius:
                                BorderRadius.circular(GameRadius.pill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Lv. ${pet.level}',
                                style: TextStyle(
                                  fontFamily: GameTextStyles.monoFamily,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: primaryCol,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 14,
                                color: primaryCol,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 4),
                  Text(
                    _getPetSpeech(pet, completedCount, totalCount),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: textSecondary,
                    ),
                  ),

                  const SizedBox(height: 10),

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
                  ClipRRect(
                    borderRadius: BorderRadius.circular(GameRadius.pill),
                    child: Container(
                      height: 7,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: GameTheme.xpTrackOf(isDark),
                        borderRadius: BorderRadius.circular(GameRadius.pill),
                      ),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final fillWidth = constraints.maxWidth *
                              pet.progressToNextLevel.clamp(0.0, 1.0);
                          return Stack(
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeOutCubic,
                                width: fillWidth,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: primaryCol,
                                  borderRadius:
                                      BorderRadius.circular(GameRadius.pill),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Feed Button (Warm Terracotta & Oat Tokens)
                  if (pet.availableFoodXp > 0)
                    TactileButton(
                      text: 'Feed ${pet.name} (+${pet.availableFoodXp} XP)',
                      icon: Icon(
                        Icons.restaurant_rounded,
                        size: 18,
                        color: GameTheme.onPrimaryOf(isDark),
                      ),
                      height: 48,
                      color: primaryCol,
                      textColor: GameTheme.onPrimaryOf(isDark),
                      bottomLipColor: GameTheme.primaryBottomOf(isDark),
                      onPressed: () => _feedPet(pet.availableFoodXp),
                    )
                  else
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.black.withValues(alpha: 0.28)
                            : Colors.white.withValues(alpha: 0.68),
                        borderRadius: BorderRadius.circular(GameRadius.lg),
                        border: Border.all(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.08)
                              : Colors.white.withValues(alpha: 0.7),
                        ),
                      ),
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.restaurant_rounded,
                              size: 16,
                              color: textMuted,
                            ),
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

                  // Adventure Discovery / Exploration Banner
                  if (pet.pendingDiscoveryId != null) ...[
                    const SizedBox(height: 10),
                    _DiscoveryReadyBanner(
                      petName: pet.name,
                      textSecondary: textSecondary,
                    ),
                  ] else if (pet.isExploring) ...[
                    const SizedBox(height: 10),
                    _AdventureStatusBanner(
                      pet: pet,
                      textSecondary: textSecondary,
                      textMuted: textMuted,
                    ),
                  ],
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
          color: GameTheme.surfaceOf(isDark),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(32),
            topRight: Radius.circular(32),
          ),
          border: Border(
            top: BorderSide(
              color: borderSubtle,
              width: 0.8,
            ),
          ),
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
                  color: isDark ? Colors.white24 : Colors.black12,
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
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    FeedbackService.lightTap();
                    widget.onNavigateToHabits();
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            "Home Habits",
                            style: TextStyle(
                              fontFamily: GameTextStyles.displayFamily,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 13,
                            color: textSecondary,
                          ),
                        ],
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
                ),
                IconButton(
                  icon: Icon(
                    Icons.add_circle_outline_rounded,
                    color: GameTheme.primaryOf(isDark),
                    size: 22,
                  ),
                  tooltip: 'New Habit',
                  onPressed: () {
                    FeedbackService.lightTap();
                    Navigator.push(
                      context,
                      GameTheme.smoothRoute(const CreateHabitPage()),
                    );
                  },
                ),
              ],
            ),

            const SizedBox(height: 12),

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
                  key: ValueKey(pendingHabits[i].id),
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
                if (i < pendingHabits.length - 1) const SizedBox(height: 8),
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
                        color: GameTheme.primarySurfaceOf(isDark),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.spa_outlined,
                        size: 30,
                        color: GameTheme.primaryOf(isDark),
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
                      onPressed: () {
                        FeedbackService.lightTap();
                        Navigator.push(
                          context,
                          GameTheme.smoothRoute(const CreateHabitPage()),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: GameTheme.primaryOf(isDark),
                        foregroundColor: GameTheme.onPrimaryOf(isDark),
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
                          fontWeight: FontWeight.w700,
                        ),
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
                    key: ValueKey(completedHabits[i].id),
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
                  if (i < completedHabits.length - 1) const SizedBox(height: 8),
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
    final primaryCol = GameTheme.primaryOf(isDark);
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
              ? primaryCol.withValues(alpha: isDark ? 0.22 : 0.14)
              : surfaceRaised,
          borderRadius: BorderRadius.circular(GameRadius.pill),
          border: Border.all(
            color: isSelected
                ? primaryCol.withValues(alpha: 0.45)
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
            color: isSelected ? primaryCol : textMuted,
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
    final isDark = widget.isDark;

    final Color cardBg = isDone
        ? GameTheme.completedRowFill(isDark)
        : GameTheme.surfaceElevatedOf(isDark);
    final Color cardBorder = isDone
        ? GameTheme.completedRowBorder(isDark)
        : GameTheme.borderOf(isDark);
    final Color titleColor = widget.textPrimary;
    final Color checkColor = GameTheme.forestOf(isDark);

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
        child: AnimatedScale(
          scale: _isPressed ? 0.985 : 1.0,
          duration: const Duration(milliseconds: 80),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(GameRadius.lg),
              border: Border.all(
                color: cardBorder,
                width: 1.0,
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
                          : (isDone ? 1.0 : 0.88);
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
                        color: isDone ? checkColor : Colors.transparent,
                        border: Border.all(
                          color: isDone
                              ? checkColor
                              : GameTheme.textMutedOf(isDark)
                                  .withValues(alpha: 0.55),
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
                            decoration:
                                isDone ? TextDecoration.lineThrough : null,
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
                                fontWeight: FontWeight.w600,
                                color: GameTheme.amberText(isDark),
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
                                color: GameTheme.amberFill(isDark),
                                borderRadius:
                                    BorderRadius.circular(GameRadius.pill),
                                border: Border.all(
                                  color: GameTheme.amberBorder(isDark)
                                      .withValues(alpha: 0.5),
                                  width: 0.8,
                                ),
                              ),
                              child: Text(
                                '+${habit.xpReward} XP',
                                style: TextStyle(
                                  fontFamily: GameTextStyles.monoFamily,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: GameTheme.amberText(isDark),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    )
                  else if (habit.currentStreak > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: GameTheme.amberFill(isDark),
                        borderRadius: BorderRadius.circular(GameRadius.pill),
                        border: Border.all(
                          color: GameTheme.amberBorder(isDark)
                              .withValues(alpha: 0.45),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.local_fire_department_rounded,
                            size: 13,
                            color: GameTheme.amberText(isDark),
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '${habit.currentStreak}',
                            style: TextStyle(
                              fontFamily: GameTextStyles.monoFamily,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: GameTheme.amberText(isDark),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 18),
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
    final hoursLeft = remaining.inHours.clamp(0, 24);
    final minsLeft = (remaining.inMinutes % 60).clamp(0, 59);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: GameTheme.accentCyan.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(GameRadius.lg),
        border: Border.all(color: GameTheme.accentCyan.withValues(alpha: 0.28)),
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
              value: (elapsed.inMinutes /
                      (AdventureService.explorationDurationHours * 60))
                  .clamp(0.05, 1.0),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${pet.name} is exploring the woodland...',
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
                    fontWeight: FontWeight.w600,
                    color: GameTheme.accentCyan,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.explore_rounded,
            size: 18,
            color: GameTheme.accentCyan.withValues(alpha: 0.7),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
          color: GameTheme.amberFill(isDark),
          borderRadius: BorderRadius.circular(GameRadius.lg),
          border: Border.all(
            color: GameTheme.amberBorder(isDark).withValues(alpha: 0.6),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.card_giftcard_rounded,
              size: 18,
              color: GameTheme.amberText(isDark),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$petName found a sanctuary treasure!',
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: GameTheme.textPrimaryOf(isDark),
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    'Tap to claim your discovery reward',
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: GameTheme.amberText(isDark),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: GameTheme.amberText(isDark),
            ),
          ],
        ),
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
    final wave = math.sin(animValue * math.pi);
    final sway = (animValue - 0.5) * 2.0;

    // 1. Soft Botanical Mist Sky Gradient (~20% opacity feel)
    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? [
                GameTheme.darkBackground,
                GameTheme.primaryLight.withValues(alpha: 0.08),
                GameTheme.primaryLight.withValues(alpha: 0.14),
                GameTheme.darkSurface,
              ]
            : [
                GameTheme.canvas,
                GameTheme.primary.withValues(alpha: 0.06),
                GameTheme.primary.withValues(alpha: 0.12),
                GameTheme.surfaceRaised,
              ],
        stops: const [0.0, 0.38, 0.72, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), skyPaint);

    // 2. Soft Ambient Sanctuary Sun / Moon Glow & Celestial Disc
    final sunCenter = Offset(w * 0.80, h * 0.20 - 2.0 * wave);
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          (isDark ? GameTheme.primaryLight : GameTheme.primary)
              .withValues(alpha: (isDark ? 0.16 : 0.18) + 0.04 * wave),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: sunCenter,
          radius: 56 + 6 * wave,
        ),
      );
    canvas.drawCircle(sunCenter, 56 + 6 * wave, glowPaint);

    final discPaint = Paint()
      ..color = (isDark ? GameTheme.darkTextPrimary : Colors.white)
          .withValues(alpha: isDark ? 0.22 : 0.68)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(sunCenter, 13, discPaint);

    // Drifting horizon clouds
    final cloudPaint = Paint()
      ..color = (isDark ? GameTheme.primaryLight : Colors.white)
          .withValues(alpha: isDark ? 0.10 : 0.36)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(w * 0.22 + 8 * animValue, h * 0.19),
          width: 44,
          height: 11,
        ),
        const Radius.circular(6),
      ),
      cloudPaint,
    );

    // 3. Far Distant Misty Ridge (~14% opacity)
    final farRidgePaint = Paint()
      ..color = (isDark ? GameTheme.primaryLight : GameTheme.primary)
          .withValues(alpha: isDark ? 0.10 : 0.12)
      ..style = PaintingStyle.fill;
    final farRidge = Path()
      ..moveTo(0, h * 0.46)
      ..quadraticBezierTo(w * 0.30, h * 0.40, w * 0.58, h * 0.45)
      ..quadraticBezierTo(w * 0.82, h * 0.41, w, h * 0.46)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(farRidge, farRidgePaint);

    // 4. Clustered Organic Pine Groves with gentle wind sway (~20% opacity)
    final pinePaint = Paint()
      ..color = (isDark ? GameTheme.primaryLight : GameTheme.primary)
          .withValues(alpha: isDark ? 0.18 : 0.18)
      ..style = PaintingStyle.fill;

    void drawTree(double cx, double cy, double scale, double treeSway) {
      final tree = Path()
        ..moveTo(cx + treeSway, cy - 42 * scale)
        ..lineTo(cx + 11 * scale + treeSway * 0.4, cy - 14 * scale)
        ..lineTo(cx - 11 * scale + treeSway * 0.4, cy - 14 * scale)
        ..close()
        ..moveTo(cx + treeSway * 0.5, cy - 28 * scale)
        ..lineTo(cx + 14 * scale, cy + 4 * scale)
        ..lineTo(cx - 14 * scale, cy + 4 * scale)
        ..close();
      canvas.drawPath(tree, pinePaint);
    }

    drawTree(w * 0.08, h * 0.52, 0.85, sway);
    drawTree(w * 0.15, h * 0.49, 1.12, -sway * 0.8);
    drawTree(w * 0.23, h * 0.53, 0.78, sway);

    drawTree(w * 0.78, h * 0.50, 1.05, -sway);
    drawTree(w * 0.86, h * 0.52, 0.85, sway * 0.9);
    drawTree(w * 0.93, h * 0.54, 0.70, -sway);

    // 5. Midground Sage Dune (~18% opacity)
    final midHillPaint = Paint()
      ..color = (isDark ? GameTheme.primaryLight : GameTheme.primary)
          .withValues(alpha: isDark ? 0.14 : 0.16)
      ..style = PaintingStyle.fill;
    final midHill = Path()
      ..moveTo(0, h * 0.53)
      ..quadraticBezierTo(w * 0.28, h * 0.58, w * 0.58, h * 0.52)
      ..quadraticBezierTo(w * 0.82, h * 0.48, w, h * 0.52)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(midHill, midHillPaint);

    // 6. Foreground Rolling Sage Meadow (~22% opacity)
    final hillPaint = Paint()
      ..color = (isDark ? GameTheme.primaryLight : GameTheme.primary)
          .withValues(alpha: isDark ? 0.20 : 0.22)
      ..style = PaintingStyle.fill;

    final hillPath = Path()
      ..moveTo(0, h * 0.59)
      ..quadraticBezierTo(w * 0.25, h * 0.52, w * 0.52, h * 0.56)
      ..quadraticBezierTo(w * 0.78, h * 0.60, w, h * 0.53)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(hillPath, hillPaint);

    // 7. Gentle Floating Botanical Fireflies
    final particlePaint = Paint()
      ..color = (isDark ? GameTheme.primaryLight : GameTheme.primary)
          .withValues(alpha: (isDark ? 0.35 : 0.24) + 0.10 * wave);
    for (int i = 0; i < 6; i++) {
      final angle = animValue * math.pi + (i * 1.05);
      final px = (w * 0.14) + (i * (w * 0.14)) + math.cos(angle) * 8;
      final py = (h * 0.28) + math.sin(angle * 1.3) * 12;
      canvas.drawCircle(Offset(px, py), 2.0, particlePaint);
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

    // Soft sanctuary grounding pad inside the halo
    final padPaint = Paint()
      ..color = (isDark ? GameTheme.darkSurface : GameTheme.surface)
          .withValues(alpha: isDark ? 0.55 : 0.65)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius - 3, padPaint);

    // Track
    final trackPaint = Paint()
      ..color = Colors.white.withValues(alpha: isDark ? 0.14 : 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0;
    canvas.drawCircle(center, radius, trackPaint);

    // Progress Arc
    if (progress > 0.0) {
      final progressPaint = Paint()
        ..color = isDark ? GameTheme.primaryLight : GameTheme.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.8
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
