import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../models/habit.dart';
import '../../providers/app_providers.dart';
import '../../core/theme/game_theme.dart';
import '../widgets/pet_canvas.dart';
import '../widgets/hud_bar.dart';
import '../widgets/streak_badge.dart';
import '../widgets/rank_badge.dart';
import '../widgets/habit_card.dart';
import '../widgets/pet_evolution_dialog.dart';
import 'pet_sanctuary_screen.dart';
import '../../services/feedback_service.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  final VoidCallback onNavigateToHabits;

  const DashboardScreen({
    super.key,
    required this.onNavigateToHabits,
  });

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _isFeeding = false;
  final Set<String> _fadingHabitIds = {};
  final ScrollController _scrollController = ScrollController();
  String? _petSpeech;
  Timer? _speechTimer;
  bool _isPetPressed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkStarterPet();
      _checkStreakMilestones();
    });
  }

  void _checkStarterPet() {
    final storage = ref.read(storageServiceProvider);
    if (!storage.loadHasSelectedStarterPet()) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const PetSanctuaryScreen(isStarterSelection: true),
        ),
      );
    }
  }

  void _checkStreakMilestones() {
    final habits = ref.read(habitsProvider);
    final maxStreak = habits.fold<int>(
      0,
      (prev, h) => h.currentStreak > prev ? h.currentStreak : prev,
    );
    if (maxStreak < 3) return;

    final storage = ref.read(storageServiceProvider);
    final claimed = storage.loadClaimedMilestones();
    const milestones = [30, 14, 7, 3];

    for (final m in milestones) {
      if (maxStreak >= m && !claimed.contains(m)) {
        storage.saveClaimedMilestone(m);
        final bonusTreats = m * 20;
        ref.read(petProvider.notifier).addBonusFoodXp(bonusTreats);
        FeedbackService.levelUp();

        showDialog(
          context: context,
          builder: (ctx) {
            final isDark = Theme.of(ctx).brightness == Brightness.dark;
            return AlertDialog(
              backgroundColor: isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Row(
                children: [
                  const Icon(Icons.local_fire_department_rounded, color: GameTheme.accentGold, size: 24),
                  const SizedBox(width: 8),
                  Text(
                    '$m-Day Streak Milestone!',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: GameTheme.accentGold,
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Incredible devotion! You kept your habits alive for $m days consecutively.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: GameTheme.accentGold.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: GameTheme.accentGold.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.cookie_rounded, size: 16, color: GameTheme.accentGold),
                        const SizedBox(width: 6),
                        Text(
                          '+$bonusTreats Bonus Treat XP Deposited',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: GameTheme.accentGold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              actions: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: GameTheme.accentGold,
                    foregroundColor: Colors.black,
                  ),
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Claim Reward', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ],
            );
          },
        );
        break;
      }
    }
  }

  bool _showAffectionHearts = false;

  void _onPetTapped() {
    FeedbackService.lightTap();
    setState(() {
      _isPetPressed = true;
      _showAffectionHearts = true;
      final quotes = [
        'Discipline builds legends!',
        'Every habit completed makes us stronger.',
        'Ready for adventure, Adventurer!',
        'Your focus fuels my power!',
        'Together, we ascend!',
      ];
      _petSpeech = quotes[DateTime.now().second % quotes.length];
    });

    Future.delayed(const Duration(milliseconds: 140), () {
      if (mounted) setState(() => _isPetPressed = false);
    });

    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _showAffectionHearts = false);
    });

    _speechTimer?.cancel();
    _speechTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _petSpeech = null);
    });
  }

  void _showRenamePetDialog() {
    final pet = ref.read(petProvider);
    final controller = TextEditingController(text: pet.name);
    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'Rename Companion',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary,
            ),
          ),
          content: TextField(
            controller: controller,
            maxLength: 18,
            autofocus: true,
            style: TextStyle(
              color: isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary,
            ),
            decoration: InputDecoration(
              hintText: 'Enter companion nickname',
              counterText: '',
              hintStyle: const TextStyle(color: GameTheme.textMuted),
              filled: true,
              fillColor: isDark ? GameTheme.darkSurface : GameTheme.lightSurface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: isDark ? GameTheme.darkSurfaceBorder : GameTheme.lightSurfaceBorder,
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: GameTheme.textMuted)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: GameTheme.primary,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                final newName = controller.text.trim();
                if (newName.isNotEmpty) {
                  ref.read(petProvider.notifier).rename(newName);
                  FeedbackService.lightTap();
                }
                Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _speechTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _triggerFeed(int amount) {
    if (amount <= 0) return;
    FeedbackService.feedPet();
    setState(() => _isFeeding = true);
    // feedPet with commitImmediately: false so state in home does not jump ahead before celebration
    final levelUpEvent = ref.read(petProvider.notifier).feedPet(amount, commitImmediately: false);

    Future.delayed(const Duration(milliseconds: 600), () async {
      if (mounted) {
        setState(() => _isFeeding = false);
        if (levelUpEvent != null) {
          FeedbackService.levelUp();
          // Show celebration dialog with resulting evolved pet FIRST
          await PetEvolutionDialog.show(
            context,
            pet: levelUpEvent.resultingPet,
            event: levelUpEvent,
          );
          // Only after user views/closes celebration dialog, update the home pet state!
          if (mounted) {
            ref.read(petProvider.notifier).commitPendingPet(levelUpEvent.resultingPet);
          }
        }
      }
    });
  }

  void _handleHabitToggle(Habit habit) {
    if (!habit.isCompletedToday) {
      FeedbackService.questComplete();
      // Habit is being marked as completed: smoothly fade out first, then shift down
      setState(() {
        _fadingHabitIds.add(habit.id);
      });

      Future.delayed(const Duration(milliseconds: 380), () async {
        if (mounted) {
          final levelUpEvent = ref.read(habitsProvider.notifier).toggleHabit(
                habit.id,
                commitLevelUpImmediately: false,
              );
          setState(() {
            _fadingHabitIds.remove(habit.id);
          });

          final petName = ref.read(petProvider).name;
          final isPro = ref.read(profileProvider).isPro;
          final awardedXp = isPro ? habit.xpReward * 2 : habit.xpReward;
          final proBonusTag = isPro ? ' (2x Pro Bonus!)' : '';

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
                    child: Text('Quest completed! +$awardedXp XP$proBonusTag added to $petName.'),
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
      });
    } else {
      FeedbackService.lightTap();
      // Unchecking habit: toggle immediately
      ref.read(habitsProvider.notifier).toggleHabit(habit.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pet = ref.watch(petProvider);
    final profile = ref.watch(profileProvider);
    // homeHabitsProvider sorts uncompleted to top, completed to bottom
    final sortedHabits = ref.watch(homeHabitsProvider);

    // Derive counts from sortedHabits to avoid a second watch on habitsProvider
    final completedCount = sortedHabits.where((h) => h.isCompletedToday).length;
    final totalCount = sortedHabits.length;
    final todayFormatted = DateFormat('EEEE, MMM d').format(DateTime.now());
    final remoteConfig = ref.watch(remoteConfigProvider).value;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary;
    final textSecondary = isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary;
    final surfaceColor = isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard;
    final borderColor = isDark ? GameTheme.darkSurfaceBorder : GameTheme.lightSurfaceBorder;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          controller: _scrollController,
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Clean In-Page Title Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        todayFormatted.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                          color: GameTheme.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Home',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.6,
                          color: textPrimary,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      StreakBadge(
                        streakDays: sortedHabits.fold<int>(
                          0,
                          (prev, h) => h.currentStreak > prev ? h.currentStreak : prev,
                        ),
                        shields: profile.streakShields,
                      ),
                      const SizedBox(width: 8),
                      RankBadge(rank: profile.rankTier, compact: true),
                    ],
                  ),
                ],
              ),
              if (remoteConfig?.announcement != null && remoteConfig!.announcement!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: GameTheme.accentGold.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: GameTheme.accentGold.withValues(alpha: 0.35)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.campaign_rounded, color: GameTheme.accentGold, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          remoteConfig.announcement!,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: GameTheme.accentGold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (remoteConfig != null && remoteConfig.xpMultiplier > 1.0) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: GameTheme.accentCyan.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: GameTheme.accentCyan.withValues(alpha: 0.35)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.bolt_rounded, color: GameTheme.accentCyan, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        '${remoteConfig.xpMultiplier.toStringAsFixed(1)}x XP EVENT ACTIVE',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: GameTheme.accentCyan,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),

              // Companion Arena Stage
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: pet.species.isPremium
                        ? GameTheme.accentGold.withValues(alpha: 0.3)
                        : borderColor,
                    width: pet.species.isPremium ? 1.2 : 1.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: pet.species.baseColor.withValues(alpha: isDark ? 0.12 : 0.06),
                      blurRadius: 20,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  pet.name,
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                    color: textPrimary,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                InkWell(
                                  borderRadius: BorderRadius.circular(4),
                                  onTap: _showRenamePetDialog,
                                  child: Padding(
                                    padding: const EdgeInsets.all(2.0),
                                    child: Icon(
                                      Icons.edit_outlined,
                                      size: 15,
                                      color: textSecondary.withValues(alpha: 0.7),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${pet.species.name} : ${pet.stageTitle}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: pet.species.baseColor,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
                              decoration: BoxDecoration(
                                color: GameTheme.primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'LVL ${pet.level}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: GameTheme.primaryLight,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Sanctuary Gallery Button
                            Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const PetSanctuaryScreen(),
                                    ),
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: GameTheme.accentGold.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: GameTheme.accentGold.withValues(alpha: 0.3),
                                      width: 1.0,
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.auto_awesome_rounded,
                                        size: 14,
                                        color: GameTheme.accentGold,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        'Sanctuary',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: GameTheme.accentGold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Interactive Companion Stage with Ambient Aura
                    GestureDetector(
                      onTap: _onPetTapped,
                      child: Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: [
                          // Ambient Aura Glow (Base)
                          Container(
                            width: 140,
                            height: 140,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  pet.species.baseColor.withValues(alpha: isDark ? 0.25 : 0.15),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),

                          // Exclusive Pro Celestial Shimmer Aura
                          if (profile.isPro) ...[
                            Container(
                              width: 168,
                              height: 168,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: GameTheme.accentGold.withValues(alpha: 0.35),
                                  width: 1.5,
                                ),
                                gradient: RadialGradient(
                                  colors: [
                                    GameTheme.accentGold.withValues(alpha: 0.16),
                                    GameTheme.accentCyan.withValues(alpha: 0.08),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                            Positioned(
                              top: 2,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: GameTheme.darkBackground.withValues(alpha: 0.8),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: GameTheme.accentGold.withValues(alpha: 0.5),
                                    width: 0.8,
                                  ),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.stars_rounded,
                                      size: 11,
                                      color: GameTheme.accentGold,
                                    ),
                                    SizedBox(width: 3),
                                    Text(
                                      'PRO CELESTIAL AURA',
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.6,
                                        color: GameTheme.accentGold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],

                          // Soft Pedestal Shadow
                          Positioned(
                            bottom: 12,
                            child: Container(
                              width: 100,
                              height: 14,
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.3),
                                borderRadius: BorderRadius.circular(50),
                              ),
                            ),
                          ),

                          // Animated Pet Canvas
                          AnimatedScale(
                            scale: _isPetPressed ? 0.93 : 1.0,
                            duration: const Duration(milliseconds: 140),
                            curve: Curves.easeOutBack,
                            child: SizedBox(
                              height: 160,
                              child: Center(
                                child: PetCanvas(
                                  pet: pet,
                                  size: 155,
                                  isFeeding: _isFeeding,
                                ),
                              ),
                            ),
                          ),

                          // Floating Affection Sparkles / Hearts on Tap
                          if (_showAffectionHearts)
                            Positioned(
                              top: 20,
                              right: 20,
                              child: TweenAnimationBuilder<double>(
                                duration: const Duration(milliseconds: 700),
                                tween: Tween(begin: 0.0, end: 1.0),
                                builder: (context, val, child) {
                                  return Opacity(
                                    opacity: (1.0 - val).clamp(0.0, 1.0),
                                    child: Transform.translate(
                                      offset: Offset(0, -25 * val),
                                      child: child,
                                    ),
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: GameTheme.accentRuby.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: GameTheme.accentRuby.withValues(alpha: 0.6),
                                      width: 1.0,
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.favorite_rounded, size: 13, color: GameTheme.accentRuby),
                                      SizedBox(width: 4),
                                      Text(
                                        '+Affection',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          color: GameTheme.accentRuby,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                          // Speech Bubble on Tap
                          if (_petSpeech != null)
                            Positioned(
                              top: 0,
                              child: AnimatedOpacity(
                                duration: const Duration(milliseconds: 200),
                                opacity: _petSpeech != null ? 1.0 : 0.0,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: GameTheme.darkBackground.withValues(alpha: 0.9),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: pet.species.baseColor.withValues(alpha: 0.5),
                                      width: 1.0,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.3),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    _petSpeech!,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Progress Meters
                    HudBar(
                      label: 'XP to Level ${pet.level + 1}',
                      currentText: '${pet.currentXp} / ${pet.requiredXpForNextLevel} XP',
                      progress: pet.progressToNextLevel,
                      fillColor: GameTheme.primary,
                      icon: Icons.bolt_rounded,
                    ),
                    const SizedBox(height: 8),
                    HudBar(
                      label: 'Happiness',
                      currentText: '${(pet.happiness * 100).toInt()}%',
                      progress: pet.happiness,
                      fillColor: GameTheme.accentGold,
                      icon: Icons.favorite_rounded,
                    ),
                    const SizedBox(height: 14),

                    // Quick Feeding Row
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'TREAT BANK',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                  color: GameTheme.textMuted,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Row(
                                children: [
                                  const Icon(Icons.cookie_rounded, size: 16, color: GameTheme.accentGold),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${pet.availableFoodXp} XP',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                      color: textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 1),
                              Text(
                                'Feed treats to level up your companion',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (pet.availableFoodXp > 0)
                          Wrap(
                            spacing: 8,
                            children: [
                              _feedButton(
                                label: '+15 XP',
                                amount: 15,
                                enabled: pet.availableFoodXp >= 15 && !_isFeeding,
                              ),
                              _feedButton(
                                label: '+50 XP',
                                amount: 50,
                                enabled: pet.availableFoodXp >= 50 && !_isFeeding,
                              ),
                              _feedButton(
                                label: 'ALL',
                                amount: pet.availableFoodXp,
                                enabled: !_isFeeding,
                                isAccent: true,
                              ),
                            ],
                          )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.04)
                                  : Colors.black.withValues(alpha: 0.03),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: borderColor),
                            ),
                            child: const Text(
                              'Complete quests to earn',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: GameTheme.textMuted,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Today Quests Section
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Today's Quests",
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$completedCount / $totalCount done today',
                            style: TextStyle(
                              fontSize: 13,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                      TextButton(
                        onPressed: widget.onNavigateToHabits,
                        child: const Text(
                          'View All',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: GameTheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Habits List
                  sortedHabits.isEmpty
                      ? Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: surfaceColor,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: borderColor),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: GameTheme.primary.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.checklist_rounded,
                                  size: 24,
                                  color: GameTheme.primary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No Habit Quests Yet',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Start building your daily routine to feed your companion and protect your streak.',
                                style: TextStyle(
                                  color: GameTheme.textMuted,
                                  fontSize: 12,
                                  height: 1.4,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 14),
                              ElevatedButton.icon(
                                onPressed: widget.onNavigateToHabits,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: GameTheme.primary,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                icon: const Icon(Icons.add_rounded, size: 16),
                                label: const Text(
                                  'Create First Quest',
                                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                                ),
                              ),
                            ],
                          ),
                        )
                      : Column(
                          children: sortedHabits.map((habit) {
                            final isFading = _fadingHabitIds.contains(habit.id);
                            return HabitCard(
                              key: ValueKey(habit.id),
                              habit: habit,
                              isFadingOut: isFading,
                              onToggle: () => _handleHabitToggle(habit),
                            );
                          }).toList(),
                        ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _feedButton({
    required String label,
    required int amount,
    required bool enabled,
    bool isAccent = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final btnBg = isAccent
        ? GameTheme.accentGold
        : (enabled
            ? (isDark ? GameTheme.darkSurfaceElevated : Colors.white)
            : (isDark ? GameTheme.darkSurface : GameTheme.lightBackground));
    final btnFg = isAccent
        ? Colors.black
        : (enabled
            ? (isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary)
            : GameTheme.textMuted);
    final borderCol = isAccent
        ? GameTheme.accentGold
        : (enabled
            ? (isDark ? GameTheme.darkSurfaceBorder : GameTheme.lightSurfaceBorder)
            : (isDark ? GameTheme.darkSurfaceBorderSubtle : GameTheme.lightSurfaceBorderSubtle));

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      decoration: BoxDecoration(
        color: btnBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderCol, width: 1.0),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: isAccent
                      ? GameTheme.accentGold.withValues(alpha: 0.25)
                      : Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: enabled ? () => _triggerFeed(amount) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: btnFg,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
