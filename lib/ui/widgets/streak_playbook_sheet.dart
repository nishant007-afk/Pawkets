import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/game_theme.dart';
import '../../models/habit.dart';
import '../../models/user_profile.dart';
import '../../providers/app_providers.dart';
import '../../services/ad_service.dart';
import '../../services/feedback_service.dart';
import '../../services/streak_experiment_service.dart';
import 'duo_progress_bar.dart';
import 'streak_badge.dart';
import 'tactile_widgets.dart';

/// Interactive Streak Playbook Sheet
/// Implements Duolingo & Finch style streak retention mechanics:
/// - Hero burning flame with split-flap tactile counter
/// - 7-day calendar strip (Monday-Sunday) with completed, shielded, and today states
/// - The Streak Society VIP card (3.6x consistency milestone for 7+ days)
/// - Streak Freeze / Shield equipped status & Dewdrop refill / Ad reward
/// - Streak Repair & Earn-Back for broken streaks within 3 days
/// - Share streak achievement
class StreakPlaybookSheet extends ConsumerStatefulWidget {
  final int streakDays;
  final int shields;

  const StreakPlaybookSheet({
    super.key,
    required this.streakDays,
    this.shields = 0,
  });

  static Future<void> show(
    BuildContext context, {
    int? streakDays,
    int? shields,
  }) {
    FeedbackService.lightTap();
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      sheetAnimationStyle: AnimationStyle(
        duration: const Duration(milliseconds: 320),
        reverseDuration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
      builder: (ctx) => RepaintBoundary(
        child: Consumer(
          builder: (context, ref, _) {
            final habits = ref.watch(habitsProvider);
            final profile = ref.watch(profileProvider);
            final computedStreak = streakDays ??
                StreakExperimentService.computeSanctuaryStreak(
                  habits,
                  DateTime.now(),
                );
            final currentShields = shields ?? profile.streakShields;
            return StreakPlaybookSheet(
              streakDays: computedStreak,
              shields: currentShields,
            );
          },
        ),
      ),
    );
  }

  @override
  ConsumerState<StreakPlaybookSheet> createState() => _StreakPlaybookSheetState();
}

class _StreakPlaybookSheetState extends ConsumerState<StreakPlaybookSheet> {
  bool _isProcessingAction = false;

  void _refillShieldWithDewdrops(UserProfile profile) {
    if (_isProcessingAction) return;
    if (profile.streakShields >= 5) {
      _showToast('Maximum 5 Streak Shields already equipped!');
      return;
    }
    const cost = 30;
    if (profile.dewdrops < cost) {
      _showToast('Need ${cost - profile.dewdrops} more Dewdrops to get a shield.');
      return;
    }

    setState(() => _isProcessingAction = true);
    final ok = ref
        .read(profileProvider.notifier)
        .purchaseWithDewdrops('perk_streak_shield', cost, isConsumable: true);
    setState(() => _isProcessingAction = false);

    if (ok) {
      FeedbackService.levelUp();
      _showToast('Streak Shield equipped! Your streak is protected.');
    }
  }

  void _claimAdShield() {
    if (_isProcessingAction) return;
    final storage = ref.read(storageServiceProvider);
    final todayKey = Habit.formatDate(DateTime.now());
    final usedToday = storage.loadDailyAdShieldCount(todayKey);
    if (usedToday >= 2) {
      _showToast('Daily ad shield limit reached (2/2). Try again tomorrow!');
      return;
    }

    setState(() => _isProcessingAction = true);
    AdService.showRewardedAd(
      onRewardEarned: (_, _) async {
        if (!mounted) return;
        await storage.incrementDailyAdShieldCount(todayKey);
        ref.read(profileProvider.notifier).addStreakShield(1);
        FeedbackService.levelUp();
        setState(() => _isProcessingAction = false);
        _showToast('Free Streak Shield earned from sponsor!');
      },
      onAdFailed: (err) {
        if (!mounted) return;
        setState(() => _isProcessingAction = false);
        _showToast('Ad unavailable right now. Try again later.');
      },
    );
  }

  void _repairBrokenStreak(String habitId, String gapDateKey) {
    if (_isProcessingAction) return;
    final profile = ref.read(profileProvider);
    const repairCost = 25;
    if (profile.dewdrops < repairCost) {
      _showToast('Need ${repairCost - profile.dewdrops} more Dewdrops to repair streak.');
      return;
    }

    setState(() => _isProcessingAction = true);
    final applied = ref
        .read(habitsProvider.notifier)
        .useShieldOn(habitId, gapDateKey);

    if (applied) {
      ref.read(profileProvider.notifier).addDewdrops(-repairCost);
      StreakExperimentService.recordStreakSaved(ref.read(storageServiceProvider).prefs);
      FeedbackService.levelUp();
      _showToast('Streak restored! Forgiveness applied for $gapDateKey.');
    } else {
      _showToast('Unable to repair this streak.');
    }
    setState(() => _isProcessingAction = false);
  }

  void _shareStreak(int streak) {
    FeedbackService.lightTap();
    final text = 'I am on a $streak-day streak in Pawkets! Keeping my daily rituals burning bright.';
    Clipboard.setData(ClipboardData(text: text));
    _showToast('Streak achievement copied to clipboard!');
  }

  void _showToast(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(msg),
          duration: const Duration(seconds: 3),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = GameTheme.textPrimaryOf(isDark);
    final textSecondary = GameTheme.textSecondaryOf(isDark);
    final primaryCol = GameTheme.primaryOf(isDark);
    final surface = GameTheme.surfaceOf(isDark);
    final surfaceElevated = GameTheme.surfaceElevatedOf(isDark);
    final border = GameTheme.borderOf(isDark);

    final profile = ref.watch(profileProvider);
    final allHabits = ref.watch(habitsProvider);
    final activeHabits = allHabits.where((h) => !h.isArchived).toList();

    final now = DateTime.now();
    final todayKey = Habit.formatDate(now);
    final yesterdayKey = Habit.formatDate(now.subtract(const Duration(days: 1)));
    final dayBeforeKey = Habit.formatDate(now.subtract(const Duration(days: 2)));

    // Detect broken streak in the last 3 days for earn-back / repair
    Habit? brokenHabit;
    String? brokenDateKey;
    for (final h in activeHabits) {
      if (h.currentStreak == 0 &&
          h.completedDates.contains(dayBeforeKey) &&
          !h.completedDates.contains(yesterdayKey) &&
          !h.shieldedDates.contains(yesterdayKey)) {
        brokenHabit = h;
        brokenDateKey = yesterdayKey;
        break;
      }
    }

    final streak = widget.streakDays;
    final shields = profile.streakShields;
    final isSociety = streak >= 7;

    // Calculate current week Monday to Sunday
    final monday = now.subtract(Duration(days: now.weekday - 1));
    final weekDates = List.generate(
      7,
      (i) => DateTime(monday.year, monday.month, monday.day + i),
    );

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.90,
      ),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(GameRadius.xxl),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.15),
            blurRadius: 32,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag Handle
            const SizedBox(height: 12),
            Container(
              width: 42,
              height: 4.5,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.black12,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(height: 10),

            // Top Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                    children: [
                      const Icon(
                        Icons.local_fire_department_rounded,
                        color: Color(0xFFFF7B00),
                        size: 20,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                        'STREAK PLAYBOOK',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: GameTextStyles.bodyFamily,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                          color: textSecondary,
                        ),
                        ),
                      ),
                    ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, size: 22, color: textSecondary),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Scrollable Content
            Flexible(
              child: ListView(
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  // 1. Hero Card: Burning Flame & Split-Flap Tactile Counter
                  Center(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
                      decoration: BoxDecoration(
                        color: surfaceElevated,
                        borderRadius: BorderRadius.circular(GameRadius.xl),
                        border: Border.all(
                          color: streak > 0
                              ? const Color(0xFFFF8A1F).withValues(alpha: isDark ? 0.45 : 0.28)
                              : border,
                          width: 1.2,
                        ),
                      ),
                      child: Column(
                        children: [
                          BurningFlame(
                            streakDays: streak,
                            size: 68,
                            showOuterGlow: true,
                          ),
                          const SizedBox(height: 14),

                          // Split-Flap Style Counter Badge
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF24160B) : const Color(0xFFFFF7ED),
                              borderRadius: BorderRadius.circular(GameRadius.lg),
                              border: Border.all(
                                color: const Color(0xFFFF8A1F).withValues(alpha: isDark ? 0.65 : 0.45),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFFF5722).withValues(alpha: isDark ? 0.28 : 0.14),
                                  blurRadius: 18,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Text(
                              '$streak DAY STREAK',
                              style: TextStyle(
                                fontFamily: GameTextStyles.monoFamily,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2,
                                color: isDark ? const Color(0xFFFFB74D) : const Color(0xFFC2410C),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),

                          Text(
                            streak == 0
                                ? 'One small ritual counts as showing up today. Check off 1 habit to ignite your flame!'
                                : streak < 7
                                    ? 'You are on fire! $streak days of showing up. One small habit keeps your flame burning tomorrow.'
                                    : 'Woodland Streak Society Legend! Reaching 7+ days makes you 3.6x more likely to master your goals.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: GameTextStyles.bodyFamily,
                              fontSize: 13.5,
                              height: 1.45,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 2. Weekly Calendar Strip (PDF Page 3 & 6)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: surfaceElevated,
                      borderRadius: BorderRadius.circular(GameRadius.xl),
                      border: Border.all(color: border, width: 0.8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'THIS WEEK',
                              style: TextStyle(
                                fontFamily: GameTextStyles.bodyFamily,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                                color: textSecondary,
                              ),
                            ),
                            Text(
                              'Rule 1: 1 habit = day saved',
                              style: TextStyle(
                                fontFamily: GameTextStyles.bodyFamily,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: primaryCol,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // 7 Day Nodes
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: List.generate(7, (idx) {
                            final date = weekDates[idx];
                            final dayKey = Habit.formatDate(date);
                            final isToday = dayKey == todayKey;
                            final isFuture = date.isAfter(now) && !isToday;

                            final isCompleted = activeHabits.any(
                              (h) => h.completedDates.contains(dayKey),
                            );
                            final isShielded = activeHabits.any(
                              (h) => h.shieldedDates.contains(dayKey),
                            );

                            final dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

                            Color circleBg;
                            Color circleBorder;
                            Widget centerWidget;

                            if (isCompleted) {
                              circleBg = isDark ? const Color(0xFF381F0D) : const Color(0xFFFFF0DD);
                              circleBorder = const Color(0xFFFF7B00);
                              centerWidget = const Icon(
                                Icons.local_fire_department_rounded,
                                size: 18,
                                color: Color(0xFFFF7B00),
                              );
                            } else if (isShielded) {
                              circleBg = (isDark ? const Color(0xFF1E3A5F) : const Color(0xFFEFF6FF));
                              circleBorder = const Color(0xFF60A5FA);
                              centerWidget = const Icon(
                                Icons.shield_rounded,
                                size: 16,
                                color: Color(0xFF60A5FA),
                              );
                            } else if (isToday) {
                              circleBg = isDark ? const Color(0xFF1E2721) : const Color(0xFFEAF4EE);
                              circleBorder = primaryCol;
                              centerWidget = Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: primaryCol,
                                  shape: BoxShape.circle,
                                ),
                              );
                            } else {
                              circleBg = isDark ? const Color(0xFF181F1A) : const Color(0xFFEFEFEF);
                              circleBorder = border;
                              centerWidget = isFuture
                                  ? const SizedBox.shrink()
                                  : Container(
                                      width: 4,
                                      height: 4,
                                      decoration: BoxDecoration(
                                        color: textSecondary.withValues(alpha: 0.4),
                                        shape: BoxShape.circle,
                                      ),
                                    );
                            }

                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  dayLabels[idx],
                                  style: TextStyle(
                                    fontFamily: GameTextStyles.bodyFamily,
                                    fontSize: 12,
                                    fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
                                    color: isToday ? primaryCol : textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: circleBg,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: circleBorder,
                                      width: isToday || isCompleted || isShielded ? 1.6 : 0.8,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: centerWidget,
                                ),
                                const SizedBox(height: 4),
                                if (isToday)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: primaryCol,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'TODAY',
                                      style: TextStyle(
                                        fontFamily: GameTextStyles.monoFamily,
                                        fontSize: 7.5,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  )
                                else
                                  const SizedBox(height: 12),
                              ],
                            );
                          }),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 3. Milestones & Streak Society
                  Builder(
                    builder: (context) {
                      const milestones = [3, 7, 14, 30, 50, 100, 365];
                      int? nextMilestone;
                      for (final m in milestones) {
                        if (streak < m) {
                          nextMilestone = m;
                          break;
                        }
                      }
                      final prevMilestone = nextMilestone == null
                          ? 365
                          : milestones
                              .where((m) => m < nextMilestone!)
                              .fold<int>(0, (p, m) => m > p ? m : p);
                      final milestoneProgress = nextMilestone == null
                          ? 1.0
                          : ((streak - prevMilestone) / (nextMilestone - prevMilestone))
                              .clamp(0.0, 1.0);
                      final bestHabitStreak = activeHabits.isEmpty
                          ? streak
                          : activeHabits
                              .map((h) => h.bestStreak)
                              .fold<int>(streak, (p, v) => v > p ? v : p);

                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isSociety
                              ? (isDark ? const Color(0xFF261D0C) : const Color(0xFFFFFBEB))
                              : surfaceElevated,
                          borderRadius: BorderRadius.circular(GameRadius.xl),
                          border: Border.all(
                            color: isSociety
                                ? const Color(0xFFE5BA5C)
                                : border,
                            width: isSociety ? 1.4 : 0.8,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE5BA5C).withValues(alpha: 0.18),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.workspace_premium_rounded,
                                    color: Color(0xFFE5BA5C),
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            'THE STREAK SOCIETY',
                                            style: TextStyle(
                                              fontFamily: GameTextStyles.displayFamily,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 0.6,
                                              color: textPrimary,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFE5BA5C),
                                              borderRadius: BorderRadius.circular(GameRadius.pill),
                                            ),
                                            child: Text(
                                              isSociety ? 'VIP MEMBER' : '7+ DAYS',
                                              style: const TextStyle(
                                                fontFamily: GameTextStyles.monoFamily,
                                                fontSize: 8.5,
                                                fontWeight: FontWeight.w900,
                                                color: Colors.black,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        isSociety
                                            ? 'You\'ve reached the 7-day consistency milestone. Keep your flame steady.'
                                            : 'Reach 7 days to join. Consistent 7-day streaks make habits much easier to keep.',
                                        style: TextStyle(
                                          fontFamily: GameTextStyles.bodyFamily,
                                          fontSize: 12,
                                          height: 1.35,
                                          color: textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  nextMilestone == null
                                      ? 'All milestones reached'
                                      : 'Next milestone: $nextMilestone days',
                                  style: TextStyle(
                                    fontFamily: GameTextStyles.bodyFamily,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: textSecondary,
                                  ),
                                ),
                                Text(
                                  nextMilestone == null ? '$streak days' : '$streak / $nextMilestone',
                                  style: const TextStyle(
                                    fontFamily: GameTextStyles.monoFamily,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFFE5BA5C),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            DuoProgressBar(
                              value: milestoneProgress,
                              fillColor: const Color(0xFFE5BA5C),
                              height: 7,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Best streak: $bestHabitStreak days',
                              style: TextStyle(
                                fontFamily: GameTextStyles.bodyFamily,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 14),

                  // 4. Streak Freeze / Shield Protection (PDF Page 2 & 3)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: surfaceElevated,
                      borderRadius: BorderRadius.circular(GameRadius.xl),
                      border: Border.all(color: border, width: 0.8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.shield_rounded,
                                  color: Color(0xFF60A5FA),
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'STREAK FREEZE',
                                  style: TextStyle(
                                    fontFamily: GameTextStyles.bodyFamily,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.8,
                                    color: textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              '$shields / 5 EQUIPPED',
                              style: TextStyle(
                                fontFamily: GameTextStyles.monoFamily,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF60A5FA),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // Visual 5 Shield Slots
                        Row(
                          children: List.generate(5, (idx) {
                            final isEquipped = idx < shields;
                            return Expanded(
                              child: Container(
                                margin: const EdgeInsets.symmetric(horizontal: 3),
                                height: 32,
                                decoration: BoxDecoration(
                                  color: isEquipped
                                      ? (isDark ? const Color(0xFF1E3A5F) : const Color(0xFFDBEAFE))
                                      : (isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.04)),
                                  borderRadius: BorderRadius.circular(GameRadius.sm),
                                  border: Border.all(
                                    color: isEquipped
                                        ? const Color(0xFF60A5FA)
                                        : border,
                                    width: 1.0,
                                  ),
                                ),
                                child: Icon(
                                  Icons.shield_rounded,
                                  size: 16,
                                  color: isEquipped
                                      ? const Color(0xFF60A5FA)
                                      : textSecondary.withValues(alpha: 0.3),
                                ),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 10),

                        Text(
                          'A freeze automatically covers you at midnight if life gets busy. One missed day never kills your streak.',
                          style: TextStyle(
                            fontFamily: GameTextStyles.bodyFamily,
                            fontSize: 12,
                            height: 1.35,
                            color: textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Action Buttons: Buy Shield or Watch Ad
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: shields >= 5 ? null : () => _refillShieldWithDewdrops(profile),
                                icon: const Icon(Icons.water_drop_rounded, size: 15, color: Color(0xFF38BDF8)),
                                label: Text(
                                  shields >= 5 ? 'Shields Maxed' : 'Refill · 30 Dewdrops',
                                  style: const TextStyle(
                                    fontFamily: GameTextStyles.bodyFamily,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: primaryCol,
                                  side: BorderSide(color: primaryCol.withValues(alpha: 0.6)),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(GameRadius.pill),
                                  ),
                                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton.filledTonal(
                              onPressed: shields >= 5 ? null : _claimAdShield,
                              icon: const Icon(Icons.videocam_rounded, size: 18),
                              tooltip: 'Get Free Shield via Ad',
                              style: IconButton.styleFrom(
                                backgroundColor: const Color(0xFF60A5FA).withValues(alpha: 0.16),
                                foregroundColor: const Color(0xFF60A5FA),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // 5. Streak Repair / Earn-Back Section (PDF Page 3 & 4)
                  if (brokenHabit != null && brokenDateKey != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF2E1715) : const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(GameRadius.xl),
                        border: Border.all(
                          color: const Color(0xFFEF4444).withValues(alpha: isDark ? 0.6 : 0.4),
                          width: 1.2,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEF4444).withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.restore_rounded,
                                  color: Color(0xFFEF4444),
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'STREAK REPAIR AVAILABLE',
                                  style: TextStyle(
                                    fontFamily: GameTextStyles.displayFamily,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6,
                                    color: isDark ? const Color(0xFFFCA5A5) : const Color(0xFFDC2626),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Yesterday slipped for "${brokenHabit.title}". Rule 4: A broken streak can be earned back within 3 days. Your momentum is worth saving!',
                            style: TextStyle(
                              fontFamily: GameTextStyles.bodyFamily,
                              fontSize: 12.5,
                              height: 1.38,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => _repairBrokenStreak(brokenHabit!.id, brokenDateKey!),
                                  icon: const Icon(Icons.auto_fix_high_rounded, size: 16),
                                  label: const Text(
                                    'Repair · 25 Dewdrops',
                                    style: TextStyle(
                                      fontFamily: GameTextStyles.bodyFamily,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFEF4444),
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(GameRadius.pill),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 18),

                  // 6. Action Row: Share Streak & Keep Going
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _shareStreak(streak),
                          icon: const Icon(Icons.share_rounded, size: 16),
                          label: const Text(
                            'Share Streak',
                            style: TextStyle(
                              fontFamily: GameTextStyles.bodyFamily,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: textPrimary,
                            side: BorderSide(color: border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(GameRadius.pill),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 46),
                          child: TactileButton(
                            text: 'Keep Going',
                            height: 46,
                            onPressed: () => Navigator.pop(context),
                          ),
                        ),
                      ),
                    ],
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
