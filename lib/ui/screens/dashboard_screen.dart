import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/habit.dart';
import '../../models/pet.dart';
import '../../models/user_profile.dart';
import '../../providers/app_providers.dart';
import '../../core/theme/game_theme.dart';
import '../widgets/sanctuary_scenery_painter.dart';
import '../widgets/pet_canvas.dart';
import '../widgets/pawkets_chip.dart';
import '../widgets/pawkets_icons.dart';
import '../widgets/streak_badge.dart';
import '../widgets/pet_evolution_dialog.dart';
import '../widgets/shimmer_skeleton.dart';
import '../widgets/habit_toggle_toast.dart';
import '../widgets/habit_quick_action_sheet.dart';
import '../widgets/tactile_widgets.dart';
import '../widgets/pawkets_mascot.dart';
import '../widgets/streak_playbook_sheet.dart';
import '../dialogs/resurrection_welcome_dialog.dart';
import 'create_habit_page.dart';
import 'pet_garden_screen.dart';
import '../../services/adventure_service.dart';
import '../../services/daily_quest_service.dart';
import '../../services/feedback_service.dart';
import '../dialogs/adventure_discovery_dialog.dart';
import '../../services/streak_experiment_service.dart';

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
  late final AnimationController _entranceCtl;
  late final Animation<double> _entranceFade;
  late final Animation<Offset> _entranceSlide;
  late final Animation<double> _jumpAnim;

  @override
  void initState() {
    super.initState();
    _feedAnimCtl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    // Static scenery: previously this repeated forever, repainting the
    // full-width gradient/tree painter at 60fps (including while
    // scrolling and while the tab was hidden). The pet itself still
    // animates - that's the focal point; the backdrop doesn't need to.
    _ambientStageCtl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5600),
    )..value = 0.5;
    _entranceCtl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    _entranceFade = CurvedAnimation(
      parent: _entranceCtl,
      curve: Curves.easeOutCubic,
    );
    _entranceSlide =
        Tween<Offset>(begin: const Offset(0, 0.03), end: Offset.zero).animate(
          CurvedAnimation(parent: _entranceCtl, curve: Curves.easeOutCubic),
        );
    _entranceCtl.forward();
    _jumpAnim = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.0,
          end: -16.0,
        ).chain(CurveTween(curve: Curves.easeOutQuad)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: -16.0,
          end: 0.0,
        ).chain(CurveTween(curve: Curves.bounceOut)),
        weight: 60,
      ),
    ]).animate(_feedAnimCtl);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _runStartupSequence();
    });
  }

  Future<void> _runStartupSequence() async {
    if (!mounted) return;
    ref.read(habitsProvider.notifier).recheckRollover();
    StreakExperimentService.initSession(ref.read(storageServiceProvider).prefs);
    _initRecoveryBanner();
    setState(() => _isLoading = false);

    final storage = ref.read(storageServiceProvider);

    // Priority 1: Starter Pet Selection (for fresh installs / unselected starter)
    if (!storage.loadHasSelectedStarterPet() &&
        !storage.loadHasSeenTutorial()) {
      await Navigator.push(
        context,
        GameTheme.smoothRoute(const PetGardenScreen(isStarterSelection: true)),
      );
      return;
    }

    // Priority 2: Resurrection Welcome Modal (for users away 7+ days)
    final now = DateTime.now();
    final todayKey = Habit.formatDate(now);
    final lastOpen = storage.loadLastAppOpenDate();
    storage.saveLastAppOpenDate(todayKey);

    if (lastOpen != null && lastOpen.isNotEmpty) {
      final lastDate = DateTime.tryParse(lastOpen);
      if (lastDate != null) {
        final daysAway = now.difference(lastDate).inDays;
        if (daysAway >= 7) {
          await ResurrectionWelcomeDialog.show(context, daysAway: daysAway);
          if (!mounted) return;
        }
      }
    }

  }

  @override
  void dispose() {
    _speechResetTimer?.cancel();
    _feedAnimCtl.dispose();
    _ambientStageCtl.dispose();
    _entranceCtl.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ΓöÇΓöÇ Inline recovery messaging ΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇ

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
            if (shields <= 0) {
              StreakExperimentService.recordStreakLost(
                storage.prefs,
                yesterdayKey,
              );
            }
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
      StreakExperimentService.recordStreakSaved(
        ref.read(storageServiceProvider).prefs,
      );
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

  void _repairStreakWithDewdrops() {
    final habitId = _recoveryHabitId;
    if (habitId == null) {
      StreakPlaybookSheet.show(context);
      return;
    }
    final profile = ref.read(profileProvider);
    if (profile.dewdrops < 25) {
      StreakPlaybookSheet.show(context);
      return;
    }

    final yesterdayKey = Habit.formatDate(
      DateTime.now().subtract(const Duration(days: 1)),
    );
    final applied = ref
        .read(habitsProvider.notifier)
        .useShieldOn(habitId, yesterdayKey);
    if (applied) {
      ref.read(profileProvider.notifier).addDewdrops(-25);
      StreakExperimentService.recordStreakSaved(
        ref.read(storageServiceProvider).prefs,
      );
      FeedbackService.levelUp();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              'Streak repaired with 25 Dewdrops! Forgiveness applied.',
            ),
            duration: Duration(seconds: 3),
          ),
        );
    } else {
      StreakPlaybookSheet.show(context);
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
    final mascot = PawketsMascot(
      size: 36,
      mood: _recoveryCanShield ? MascotMood.curious : MascotMood.happy,
    );
    final message = Text(
      _recoveryMessage ?? '',
      style: TextStyle(
        fontFamily: GameTextStyles.bodyFamily,
        fontSize: 13,
        height: 1.4,
        color: textPrimary,
      ),
    );
    final actionButton = _recoveryCanShield
        ? TextButton(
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
          )
        : TextButton(
            onPressed: _repairStreakWithDewdrops,
            child: const Text(
              'Repair (25 Dewdrops)',
              style: TextStyle(
                fontFamily: GameTextStyles.bodyFamily,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFFD97706),
              ),
            ),
          );
    final closeButton = IconButton(
      onPressed: _dismissRecoveryBanner,
      icon: Icon(Icons.close_rounded, size: 16, color: textSecondary),
      tooltip: 'Dismiss',
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
      decoration: BoxDecoration(
        color: surfaceRaised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderSubtle),
      ),
      // Narrow effective widths (small phones, large text) cannot fit
      // mascot + message + action + close on one row: stack the action
      // below. (Screen width x text scale as the effective-width proxy;
      // a LayoutBuilder here would break intrinsic-height layout above.)
      child: MediaQuery.sizeOf(context).width *
                  (MediaQuery.textScalerOf(context).scale(16) / 16) <
              440
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    mascot,
                    const SizedBox(width: 10),
                    Expanded(child: message),
                    closeButton,
                  ],
                ),
                Align(alignment: Alignment.centerRight, child: actionButton),
              ],
            )
          : Row(
              children: [
                mascot,
                const SizedBox(width: 10),
                Expanded(child: message),
                actionButton,
                closeButton,
              ],
            ),
    );
  }

  void _feedPet(int amount) async {
    final pet = ref.read(petProvider);
    if (_isFeeding || pet.availableFoodXp <= 0) {
      return;
    }

    final actualAmount = amount > pet.availableFoodXp
        ? pet.availableFoodXp
        : amount;
    FeedbackService.feedPet();
    setState(() {
      _lastFedAmount = actualAmount;
      _isFeeding = true;
    });
    _feedAnimCtl.forward(from: 0.0);
    Future.delayed(const Duration(milliseconds: 650), () {
      if (mounted) setState(() => _isFeeding = false);
    });
    if (actualAmount > 0) {
      DailyQuestService.markFed(
        ref.read(storageServiceProvider).prefs,
      );
      ref.read(fedTodayProvider.notifier).state = true;
    }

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

  void _claimAdventureDiscovery(Pet pet) {
    final notifier = ref.read(petProvider.notifier);
    // Claim a fresh discovery while exploring; after an interrupted
    // claim (status already ready) reuse the stored discovery.
    final discovery = notifier.claimDiscovery() ?? pet.lastDiscovery;
    if (discovery == null) return;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AdventureDiscoveryDialog(
        discovery: discovery,
        petName: pet.name,
        flavorText:
            '${pet.name} returns with eyes sparkling and a new story to tell!',
        onDismiss: () {
          notifier.dismissDiscovery();
          Navigator.of(dialogContext).pop();
        },
      ),
    );
  }

  /// Adventure journey stepper: Exploring (active) -> Returning ->
  /// Treasure, mirroring the tracking timelines in delivery/EV apps.
  Widget _buildAdventureStepper(Pet pet, {required bool isDark}) {
    final remaining = pet.adventureStartedAt == null
        ? AdventureService.explorationDurationHours
        : (AdventureService.explorationDurationHours -
                  DateTime.now()
                      .difference(pet.adventureStartedAt!)
                      .inHours)
              .clamp(1, AdventureService.explorationDurationHours);
    final primaryCol = GameTheme.primaryOf(isDark);
    final mutedCol = GameTheme.surfaceElevatedOf(isDark);

    Widget step(int index, String label) {
      final isActive = index == 0;
      return SizedBox(
        width: 72,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isActive ? primaryCol : mutedCol,
                border: isActive
                    ? Border.all(color: primaryCol, width: 2)
                    : null,
              ),
              child: Center(
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isActive ? Colors.white : mutedCol,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: GameTextStyles.bodyFamily,
                fontSize: 11,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive
                    ? GameTheme.textPrimaryOf(isDark)
                    : GameTheme.textMutedOf(isDark),
              ),
            ),
          ],
        ),
      );
    }

    Widget connector() {
      return Expanded(
        child: Container(
          height: 2,
          margin: const EdgeInsets.only(bottom: 29),
          color: mutedCol,
        ),
      );
    }

    return Semantics(
      label: '${pet.name} is exploring, back in ~${remaining}h',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${pet.name} is exploring ┬╖ back in ~${remaining}h',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: GameTheme.textSecondaryOf(isDark),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              step(0, 'Exploring'),
              connector(),
              step(1, 'Returning'),
              connector(),
              step(2, 'Treasure'),
            ],
          ),
        ],
      ),
    );
  }

  /// Last-7-days completion strip (adapted from daily check-in patterns):
  /// a filled check for days with any habit completed (shielded days
  /// count), day numbers otherwise, today ringed.

  int _quoteIndex = 0;
  String? _customPetSpeech;
  Timer? _speechResetTimer;

  static const List<String> _companionQuotes = [
    "Every small ritual feeds our inner flame!",
    "I believe in you! Let's conquer today's goals.",
    "Look how much we've grown together!",
    "One habit at a time, step by step.",
    "You're doing great! Keep the momentum alive.",
    "Even on quiet days, showing up counts.",
    "Ready for the next adventure? I am!",
    "Your consistency is my favorite super-power.",
  ];

  void _onPetTapped() {
    FeedbackService.petTapped();
    _feedAnimCtl.forward(from: 0.0);
    setState(() {
      _customPetSpeech =
          _companionQuotes[_quoteIndex % _companionQuotes.length];
      _quoteIndex++;
    });
    _speechResetTimer?.cancel();
    _speechResetTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) setState(() => _customPetSpeech = null);
    });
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

    final maxStreak = ref.watch(sanctuaryStreakProvider);

    return Scaffold(
      backgroundColor: GameTheme.surfaceOf(isDark),
      body: Stack(
        children: [
          AnimatedSwitcher(
            duration: GameMotion.slow,
            child: _isLoading
                ? const DashboardSkeleton(key: ValueKey('dashboard-skeleton'))
                : FadeTransition(
                    key: const ValueKey('dashboard-content'),
                    opacity: MediaQuery.of(context).disableAnimations
                        ? const AlwaysStoppedAnimation(1.0)
                        : _entranceFade,
                    child: SlideTransition(
                      position: MediaQuery.of(context).disableAnimations
                          ? const AlwaysStoppedAnimation(Offset.zero)
                          : _entranceSlide,
                      child: CustomScrollView(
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
                  ),
          ),

          // Status bar fade gradient (non-blocking) so scrolling content fades before the clock
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.paddingOf(context).top + 16,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      GameTheme.canvasOf(isDark).withValues(alpha: 0.85),
                      GameTheme.canvasOf(isDark).withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Compact companion summary that fades in as the woodland stage
          // scrolls away, so the pet never just disappears mid-scroll.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _scrollController,
                builder: (context, _) {
                  final offset = _scrollController.hasClients
                      ? _scrollController.offset
                      : 0.0;
                  final t = ((offset - 140) / 120).clamp(0.0, 1.0);
                  if (t == 0) return const SizedBox.shrink();
                  final reduceMotion =
                      MediaQuery.of(context).disableAnimations;
                  return SafeArea(
                    bottom: false,
                    child: Opacity(
                      opacity: t,
                      child: Transform.translate(
                        offset: Offset(0, reduceMotion ? 0 : (1 - t) * -10),
                        child: _buildCompactCompanionBar(
                          pet: pet,
                          profile: profile,
                          maxStreak: maxStreak,
                          isDark: isDark,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Slim pinned summary shown once the stage header scrolls away.
  Widget _buildCompactCompanionBar({
    required Pet pet,
    required UserProfile profile,
    required int maxStreak,
    required bool isDark,
  }) {
    final primaryCol = GameTheme.primaryOf(isDark);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: GameTheme.surfaceOf(isDark),
        borderRadius: BorderRadius.circular(GameRadius.pill),
        border: Border.all(color: GameTheme.borderOf(isDark), width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipOval(
            child: SizedBox(
              width: 28,
              height: 28,
              child: PetCanvas(pet: pet, size: 28, showAmbientGlow: false),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              pet.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: GameTextStyles.displayFamily,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: GameTheme.textPrimaryOf(isDark),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: primaryCol.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(GameRadius.pill),
            ),
            child: Text(
              'Lv. ${pet.level}',
              style: TextStyle(
                fontFamily: GameTextStyles.monoFamily,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: primaryCol,
              ),
            ),
          ),
          const Spacer(),
          DuoStreakFlameBadge(
            streakDays: maxStreak,
            shields: profile.streakShields,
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
              builder: (context, _) => RepaintBoundary(
                child: CustomPaint(
                  painter: _WoodlandStagePainter(
                    isDark: isDark,
                    animValue: reduceMotion ? 0.5 : _ambientStageCtl.value,
                  ),
                ),
              ),
            ),
          ),

          SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                MediaQuery.paddingOf(context).top > 0 ? 8 : 16,
                20,
                34,
              ),
              child: Column(
                children: [
                  // Top Bar: Compact Streak / Shield Pill on Right (keeps scenery open)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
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
                    onTap: _onPetTapped,
                    onLongPress: () {
                      FeedbackService.lightTap();
                      Navigator.push(
                        context,
                        GameTheme.smoothRoute(const PetGardenScreen()),
                      );
                    },
                    child: SizedBox(
                      width: 150,
                      height: 150,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Single Clean Circular XP Progress Halo
                          RepaintBoundary(
                            child: CustomPaint(
                              size: const Size(150, 150),
                              painter: _XpHaloPainter(
                                progress: pet.progressToNextLevel,
                                isDark: isDark,
                              ),
                            ),
                          ),

                          // Companion with Happy Jump Animation
                          AnimatedBuilder(
                            animation: _jumpAnim,
                            builder: (context, child) => Transform.translate(
                              offset: Offset(0, _jumpAnim.value),
                              child: PetCanvas(
                                pet: pet,
                                size: 132,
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
                                final opacity = (1.0 - (progress * 1.5)).clamp(
                                  0.0,
                                  1.0,
                                );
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

                  // Speech only after tapping the companion, so the
                  // stage stays quiet the rest of the time.
                  AnimatedSize(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    child: _customPetSpeech == null
                        ? const SizedBox(width: double.infinity)
                        : Container(
                            key: ValueKey(_customPetSpeech),
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6.5,
                            ),
                            decoration: BoxDecoration(
                              color: GameTheme.surfaceOf(isDark),
                              borderRadius: BorderRadius.circular(
                                GameRadius.pill,
                              ),
                              border: Border.all(
                                color: primaryCol.withValues(alpha: 0.35),
                                width: 1.2,
                              ),
                            ),
                            child: Text(
                              _customPetSpeech!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: GameTextStyles.bodyFamily,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: textPrimary,
                              ),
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
                        Flexible(
                          child: Text(
                            pet.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: GameTextStyles.displayFamily,
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                            ),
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
                            borderRadius: BorderRadius.circular(
                              GameRadius.pill,
                            ),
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

                  const SizedBox(height: 8),

                  Builder(
                    builder: (context) {
                      final current = PetStage.fromLevel(pet.level);
                      final next = current.index + 1 < PetStage.values.length
                          ? PetStage.values[current.index + 1]
                          : null;
                      if (next == null) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'Next form: ${next.title} at Lv. ${next.minLevel}',
                          style: TextStyle(
                            fontFamily: GameTextStyles.bodyFamily,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: textSecondary,
                          ),
                        ),
                      );
                    },
                  ),

                  // Full-Width Smooth XP Progress Bar
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          pet.petStage.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: GameTextStyles.bodyFamily,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: textSecondary,
                          ),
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
                          final fillWidth =
                              constraints.maxWidth *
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
                                  borderRadius: BorderRadius.circular(
                                    GameRadius.pill,
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Adventure return: claim the discovery the pet brought
                  // back (without this, adventures could never be claimed
                  // from the UI and their cosmetics stayed unobtainable).
                  if (pet.pendingDiscoveryId != null) ...[
                    const SizedBox(height: 10),
                    TactileButton(
                      text: '${pet.name} returned! Claim discovery',
                      icon: Icon(
                        Icons.auto_awesome_rounded,
                        size: 18,
                        color: GameTheme.onPrimaryOf(isDark),
                      ),
                      height: 48,
                      onPressed: () => _claimAdventureDiscovery(pet),
                    ),
                  ] else if (pet.isExploring) ...[
                    const SizedBox(height: 10),
                    _buildAdventureStepper(pet, isDark: isDark),
                  ],


                  // Feed Button (Warm Terracotta & Oat Tokens)
                  KeyedSubtree(
                    child: pet.availableFoodXp > 0
                        ? TactileButton(
                            text:
                                'Feed ${pet.name} (+${pet.availableFoodXp} XP)',
                            icon: PawketsIcon(
                              type: PawketsIconType.treats,
                              size: 18,
                              filled: true,
                              color: GameTheme.onPrimaryOf(isDark),
                            ),
                            height: 48,
                            color: primaryCol,
                            textColor: GameTheme.onPrimaryOf(isDark),
                            bottomLipColor: GameTheme.primaryBottomOf(isDark),
                            onPressed: () => _feedPet(pet.availableFoodXp),
                          )
: const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),

          // 4. Seamless rounded top cap for the habits sheet below (no Transform.translate gap)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: 24,
            child: Container(
              decoration: BoxDecoration(
                color: GameTheme.surfaceOf(isDark),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(32),
                  topRight: Radius.circular(32),
                ),
                border: Border(
                  top: BorderSide(
                    color: GameTheme.borderOf(isDark),
                    width: 0.8,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAllDoneState({
    required bool isDark,
    required Color textPrimary,
    required Color textSecondary,
    required HabitTimeOfDay? filter,
    required int completedCount,
  }) {
    final headline = filter == null
        ? 'All done for today'
        : 'All ${filter.label.toLowerCase()} rituals done';
    final ritualLabel = completedCount == 1 ? 'ritual' : 'rituals';
    final body = filter == null
        ? '$completedCount $ritualLabel complete. Your sanctuary is resting easy.'
        : '$completedCount $ritualLabel done. This part of your day is clear.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: GameTheme.surfaceOf(isDark).withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(GameRadius.xl),
        border: Border.all(color: GameTheme.borderOf(isDark), width: 0.8),
      ),
      child: Column(
        children: [
          const PawketsMascot(size: 64, mood: MascotMood.sleepy),
          const SizedBox(height: 12),
          Text(
            headline,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: GameTextStyles.displayFamily,
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            body,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              fontSize: 13,
              height: 1.4,
              color: textSecondary,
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
    // Pending plus completed is exactly the set the active filter matches.
    final filteredCount = pendingHabits.length + completedHabits.length;
    return Container(
      width: double.infinity,
      color: GameTheme.surfaceOf(isDark),
      // Bottom clearance for the floating dock (extendBody) so the last
      // habit row isn't hidden behind it on 3-button-nav phones.
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        GameTheme.navBarClearance(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),

          // Section Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: GestureDetector(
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
                        Flexible(
                          child: Text(
                            "Today's rituals",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: GameTextStyles.displayFamily,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                            ),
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
                      totalCount > 0 && completedCount == totalCount
                          ? 'All done today'
                          : (totalCount - completedCount) == 1 && totalCount > 1
                              ? '1 left — almost there'
                              : '$completedCount of $totalCount completed',
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 12,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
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

          _buildDailyQuests(
            isDark: isDark,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
          ),

          if (_recoveryMessage != null) ...[
            _buildRecoveryBanner(
              textPrimary: textPrimary,
              textSecondary: textSecondary,
              surfaceRaised: surfaceRaised,
              borderSubtle: borderSubtle,
            ),
            const SizedBox(height: 12),
          ],

          // Habits segment filters
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const ClampingScrollPhysics(),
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
                  label: 'Noon',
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
          KeyedSubtree(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (pendingHabits.isNotEmpty) ...[
                    for (int i = 0; i < pendingHabits.length; i++) ...[
                      _staggerIn(
                        i,
                        _buildDashboardHabitItem(
                        key: ValueKey(pendingHabits[i].id),
                        habit: pendingHabits[i],
                        onToggle: () {
                          final habit = pendingHabits[i];
                          if (!habit.isCompletedToday) {
                            FeedbackService.habitCompleted();
                          }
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
                      child: filteredCount == 0
                          ? Center(
                              child: Text(
                                _timeFilter == null
                                    ? 'No daily rituals set yet.'
                                    : 'No ${_timeFilter!.label.toLowerCase()} rituals set yet.',
                                style: TextStyle(
                                  fontFamily: GameTextStyles.bodyFamily,
                                  fontSize: 13,
                                  fontStyle: FontStyle.italic,
                                  color: textSecondary,
                                ),
                              ),
                            )
                          : _buildAllDoneState(
                              isDark: isDark,
                              textPrimary: textPrimary,
                              textSecondary: textSecondary,
                              filter: _timeFilter,
                              completedCount: completedCount,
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
                          const PawketsMascot(
                            size: 68,
                            mood: MascotMood.waving,
                          ),
                          const SizedBox(height: 12),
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
                            'Pick a gentle start, or make your own.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: GameTextStyles.bodyFamily,
                              fontSize: 13,
                              color: textSecondary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.center,
                            children: [
                              for (final starter in const [
                                ('Drink water', 'health', 10),
                                ('Read 10 min', 'focus', 15),
                                ('Stretch', 'fitness', 10),
                              ])
                                ActionChip(
                                  label: Text(starter.$1),
                                  onPressed: () {
                                    FeedbackService.lightTap();
                                    Navigator.push(
                                      context,
                                      GameTheme.smoothRoute(
                                        CreateHabitPage(
                                          initialTitle: starter.$1,
                                          initialCategoryId: starter.$2,
                                          initialXpReward: starter.$3,
                                        ),
                                      ),
                                    );
                                  },
                                  backgroundColor: GameTheme.surfaceOf(isDark),
                                  side: BorderSide(
                                    color: GameTheme.borderOf(isDark),
                                    width: 0.8,
                                  ),
                                  labelStyle: TextStyle(
                                    fontFamily: GameTextStyles.bodyFamily,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: textPrimary,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      GameRadius.pill,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextButton(
                            onPressed: () {
                              FeedbackService.lightTap();
                              Navigator.push(
                                context,
                                GameTheme.smoothRoute(const CreateHabitPage()),
                              );
                            },
                            child: Text(
                              'Create your own',
                              style: TextStyle(
                                fontFamily: GameTextStyles.bodyFamily,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: GameTheme.primaryOf(isDark),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // ΓöÇΓöÇ Completed Today (Animated Collapsible Accordion) ΓöÇΓöÇ
                  if (completedHabits.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    GestureDetector(
                      onTap: () {
                        FeedbackService.lightTap();
                        setState(
                          () => _isCompletedExpanded = !_isCompletedExpanded,
                        );
                      },
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                              'Completed today (${completedHabits.length})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: GameTextStyles.displayFamily,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: textPrimary,
                              ),
                              ),
                            ),
                            AnimatedRotation(
                              turns: _isCompletedExpanded ? 0.5 : 0.0,
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              child: Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: textSecondary,
                                size: 22,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child: AnimatedOpacity(
                        opacity: _isCompletedExpanded ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 180),
                        child: _isCompletedExpanded
                            ? Column(
                                children: [
                                  for (
                                    int i = 0;
                                    i < completedHabits.length;
                                    i++
                                  ) ...[
                                    _buildDashboardHabitItem(
                                      key: ValueKey(completedHabits[i].id),
                                      habit: completedHabits[i],
                                      onToggle: () {
                                        final habit = completedHabits[i];
                                        if (!habit.isCompletedToday) {
                                          FeedbackService.habitCompleted();
                                        }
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
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _claimQuest(DailyQuest quest) {
    final storage = ref.read(storageServiceProvider);
    DailyQuestService.markClaimed(storage.prefs, quest.id);
    ref.read(profileProvider.notifier).addDewdrops(quest.reward);
    ref
        .read(questClaimsProvider.notifier)
        .state = DailyQuestService.claimed(storage.prefs);
    FeedbackService.habitCompleted();
  }

  /// Three compact daily objectives. Hidden once everything is claimed so
  /// the home list stays calm.
  Widget _buildDailyQuests({
    required bool isDark,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final quests = ref.watch(dailyQuestsProvider);
    if (quests.isEmpty || quests.every((q) => q.claimed)) {
      return const SizedBox.shrink();
    }
    final primaryCol = GameTheme.primaryOf(isDark);
    final claimedCount = quests.where((q) => q.claimed).length;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      decoration: BoxDecoration(
        color: GameTheme.surfaceElevatedOf(isDark),
        borderRadius: BorderRadius.circular(GameRadius.lg),
        border: Border.all(color: GameTheme.borderOf(isDark), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  "Today's quests",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: textSecondary,
                  ),
                ),
              ),
              Text(
                '$claimedCount/${quests.length}',
                style: TextStyle(
                  fontFamily: GameTextStyles.monoFamily,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          for (final quest in quests)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Icon(
                    quest.claimed
                        ? Icons.check_circle_rounded
                        : quest.icon,
                    size: 15,
                    color: quest.claimed || quest.isComplete
                        ? primaryCol
                        : textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      quest.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: quest.claimed ? textSecondary : textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    '${quest.progress}/${quest.target}',
                    style: TextStyle(
                      fontFamily: GameTextStyles.monoFamily,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: textSecondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (quest.canClaim)
                    GestureDetector(
                      onTap: () => _claimQuest(quest),
                      child: Semantics(
                        button: true,
                        label: 'Claim ${quest.reward} dewdrops for ${quest.label}',
                        child: Container(
                          constraints: const BoxConstraints(minWidth: 40),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: GameTheme.amberFill(isDark),
                            borderRadius: BorderRadius.circular(
                              GameRadius.pill,
                            ),
                            border: Border.all(
                              color: GameTheme.amberBorder(
                                isDark,
                              ).withValues(alpha: 0.45),
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            '+${quest.reward}',
                            style: TextStyle(
                              fontFamily: GameTextStyles.monoFamily,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: GameTheme.amberText(isDark),
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    const SizedBox(width: 40),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// Staggered entrance for list rows: each row fades and lifts in a
  /// little after the one above it, driven by the page entrance controller.
  Widget _staggerIn(int index, Widget child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final start = (0.20 + index * 0.08).clamp(0.0, 0.75);
    final end = (start + 0.35).clamp(0.0, 1.0);
    final animation = CurvedAnimation(
      parent: _entranceCtl,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.05),
          end: Offset.zero,
        ).animate(animation),
        child: child,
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
    return PawketsChip(
      label: label,
      fontSize: 11.5,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      tone: isSelected ? PawketsChipTone.soft : PawketsChipTone.neutral,
      onTap: () {
        FeedbackService.lightTap();
        setState(() => _timeFilter = timeOfDay);
      },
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
        tween: Tween<double>(
          begin: 0.8,
          end: 1.25,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.25,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.elasticOut)),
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
      if (!MediaQuery.disableAnimationsOf(context)) {
        _bounceController.forward(from: 0.0);
      }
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
              border: Border.all(color: cardBorder, width: 1.0),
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
                      return Transform.scale(scale: scale, child: child);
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
                            decoration: isDone
                                ? TextDecoration.lineThrough
                                : null,
                            decorationColor: titleColor.withValues(alpha: 0.65),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                habit.category.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: GameTextStyles.bodyFamily,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: widget.textSecondary,
                                ),
                              ),
                            ),
                            Flexible(
                              child: Text(
                              ' ┬╖ +${habit.xpReward} XP',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: GameTextStyles.bodyFamily,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: GameTheme.amberText(isDark),
                              ),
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
                                borderRadius: BorderRadius.circular(
                                  GameRadius.pill,
                                ),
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
                          BurningFlame(
                            streakDays: habit.currentStreak,
                            size: 13,
                            showOuterGlow: false,
                            animate: false,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '${habit.currentStreak}',
                            style: TextStyle(
                              fontFamily: GameTextStyles.monoFamily,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? const Color(0xFFFFB74D)
                                  : const Color(0xFFC2410C),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: PawketsIcon(
                      type: PawketsIconType.edit,
                      size: 18,
                      color: widget.textSecondary.withValues(alpha: 0.65),
                    ),
                    color: widget.textSecondary.withValues(alpha: 0.6),
                    padding: const EdgeInsets.all(10),
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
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

// ΓöÇΓöÇ Adventure Status Widgets ΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇΓöÇ

class _WoodlandStagePainter extends CustomPainter {
  final bool isDark;
  final double animValue;

  const _WoodlandStagePainter({required this.isDark, required this.animValue});

  @override
  void paint(Canvas canvas, Size size) {
    SanctuarySceneryPainter.paintAtmosphere(
      canvas,
      size,
      isDark: isDark,
      phase: animValue,
      horizonBias: 0.50,
      opacityScale: isDark ? 1.15 : 1.0,
    );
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

    // Soft radial mist pad inside the halo (blends smoothly without a hard circle edge)
    final padColor = isDark ? GameTheme.darkSurface : GameTheme.surface;
    final padPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          padColor.withValues(alpha: isDark ? 0.52 : 0.78),
          padColor.withValues(alpha: isDark ? 0.24 : 0.45),
          padColor.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.72, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius - 1));
    canvas.drawCircle(center, radius - 1, padPaint);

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
