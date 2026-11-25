import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/game_theme.dart';
import '../../providers/app_providers.dart';
import '../../services/ad_service.dart';
import '../../services/feedback_service.dart';

/// Rewarded ad dialog offering three optional rewards:
/// 1. 2X Daily Points Boost (10-minute boost, once per day)
/// 2. Food Treats (+60 food treats to feed and grow pet)
/// 3. Streak Shield (+1 Streak Shield to protect consistency)
class RewardedAdDialog extends ConsumerStatefulWidget {
  const RewardedAdDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      sheetAnimationStyle: AnimationStyle(
        duration: const Duration(milliseconds: 320),
        reverseDuration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
      builder: (_) => const RepaintBoundary(child: RewardedAdDialog()),
    );
  }

  @override
  ConsumerState<RewardedAdDialog> createState() => _RewardedAdDialogState();
}

class _RewardedAdDialogState extends ConsumerState<RewardedAdDialog> {
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  String _todayKey() {
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  void _claimDoubleXp() {
    FeedbackService.lightTap();
    AdService.showRewardedAd(
      onRewardEarned: (amount, type) {
        ref
            .read(profileProvider.notifier)
            .activateDoubleXp(const Duration(minutes: 10));
        ref.read(storageServiceProvider).saveLastDoubleXpAdDate(_todayKey());
        FeedbackService.levelUp();
        if (mounted) {
          _showRewardBanner(
            icon: Icons.bolt_rounded,
            color: GameTheme.accentGold,
            title: '2X Points Boost Active!',
            subtitle: 'All points doubled for the next 10 minutes.',
          );
        }
      },
      onAdFailed: (msg) {
        if (mounted) _showErrorBanner(msg);
      },
    );
  }

  void _claimFoodTreats() {
    final storage = ref.read(storageServiceProvider);
    final today = _todayKey();
    if (storage.loadDailyAdTreatCount(today) >= 3) {
      _showErrorBanner('Daily limit reached (3/3). Available again tomorrow.');
      return;
    }
    FeedbackService.lightTap();
    AdService.showRewardedAd(
      onRewardEarned: (amount, type) {
        ref.read(petProvider.notifier).addFoodXp(60);
        storage.incrementDailyAdTreatCount(today);
        FeedbackService.levelUp();
        if (mounted) {
          _showRewardBanner(
            icon: Icons.restaurant_rounded,
            color: GameTheme.primary,
            title: '+60 Food Treats!',
            subtitle: 'Feed your pet to help them grow.',
          );
        }
      },
      onAdFailed: (msg) {
        if (mounted) _showErrorBanner(msg);
      },
    );
  }

  void _claimStreakShield() {
    final storage = ref.read(storageServiceProvider);
    final today = _todayKey();
    if (storage.loadDailyAdShieldCount(today) >= 1) {
      _showErrorBanner('Daily limit reached (1/1). Available again tomorrow.');
      return;
    }
    FeedbackService.lightTap();
    AdService.showRewardedAd(
      onRewardEarned: (amount, type) {
        ref.read(profileProvider.notifier).addStreakShield(1);
        storage.incrementDailyAdShieldCount(today);
        FeedbackService.levelUp();
        if (mounted) {
          _showRewardBanner(
            icon: Icons.shield_rounded,
            color: GameTheme.accentCyan,
            title: 'Streak Shield Acquired!',
            subtitle: 'Your streak is protected from your next missed day.',
          );
        }
      },
      onAdFailed: (msg) {
        if (mounted) _showErrorBanner(msg);
      },
    );
  }

  void _showRewardBanner({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
  }) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(GameRadius.lg),
        ),
        content: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  Text(subtitle, style: const TextStyle(fontSize: 11)),
                ],
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showErrorBanner(String msg) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(GameRadius.lg),
        ),
        content: Text(msg),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final profile = ref.watch(profileProvider);
    final pet = ref.watch(petProvider);
    final storage = ref.watch(storageServiceProvider);

    final today = _todayKey();
    final lastClaimedDoubleXpDate = storage.loadLastDoubleXpAdDate();
    final hasClaimedDoubleXpToday = lastClaimedDoubleXpDate == today;
    final isDoubleXpActive = profile.isDoubleXpActive;
    final remainingDoubleXp = profile.doubleXpUntil != null
        ? profile.doubleXpUntil!.difference(DateTime.now())
        : Duration.zero;

    final treatsCount = storage.loadDailyAdTreatCount(today);
    final hasMaxTreatsToday = treatsCount >= 3;
    final shieldCount = storage.loadDailyAdShieldCount(today);
    final hasMaxShieldToday = shieldCount >= 1;

    final sheetBg = isDark ? GameTheme.darkSurfaceCard : GameTheme.surface;
    final textPrimary = isDark
        ? GameTheme.darkTextPrimary
        : GameTheme.lightTextPrimary;
    final textSecondary = isDark
        ? GameTheme.darkTextSecondary
        : GameTheme.lightTextSecondary;
    final borderSubtle = isDark
        ? GameTheme.darkSurfaceBorder
        : GameTheme.surfaceBorderSubtle;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: borderSubtle, width: 1.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.12),
            blurRadius: 16,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag Handle
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: isDark
                        ? GameTheme.darkTextMuted.withValues(alpha: 0.3)
                        : GameTheme.lightTextMuted,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Title Section
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Daily Boost',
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
                          'Optional bonuses to support daily consistency.',
                          style: TextStyle(
                            fontFamily: GameTextStyles.bodyFamily,
                            fontSize: 13,
                            color: textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 22),
                    color: textSecondary,
                    constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // ── Blessing 1: 2X Points Boost ──
              _buildBlessingCard(
                isDark: isDark,
                icon: Icons.bolt_rounded,
                accentColor: GameTheme.accentGold,
                title: '2X Points Boost',
                badge: isDoubleXpActive
                    ? '${remainingDoubleXp.inMinutes}:${(remainingDoubleXp.inSeconds % 60).toString().padLeft(2, '0')} ACTIVE'
                    : (hasClaimedDoubleXpToday
                          ? 'CLAIMED TODAY'
                          : 'ONCE DAILY'),
                badgeActive: isDoubleXpActive,
                description: 'Doubles all points earned from completed habits for 10 minutes.',
                actionLabel: isDoubleXpActive
                    ? 'Boost Active'
                    : (hasClaimedDoubleXpToday
                          ? 'Available Tomorrow'
                          : 'Activate Boost'),
                isActionDisabled: isDoubleXpActive || hasClaimedDoubleXpToday,
                onTap: _claimDoubleXp,
              ),

              const SizedBox(height: 14),

              // ── Blessing 2: Food Treats ──
              _buildBlessingCard(
                isDark: isDark,
                icon: Icons.restaurant_rounded,
                accentColor: GameTheme.primary,
                title: 'Food Treats (+60)',
                badge: hasMaxTreatsToday
                    ? 'DAILY LIMIT (3/3)'
                    : '${3 - treatsCount} LEFT TODAY',
                badgeActive: false,
                description:
                    'Instant +60 food treats added directly to your feeder. Feed ${pet.name} to help them grow.',
                actionLabel: hasMaxTreatsToday
                    ? 'Daily Limit Reached'
                    : 'Get Treats',
                isActionDisabled: hasMaxTreatsToday,
                onTap: _claimFoodTreats,
              ),

              const SizedBox(height: 14),

              // ── Blessing 3: Streak Shield ──
              _buildBlessingCard(
                isDark: isDark,
                icon: Icons.shield_rounded,
                accentColor: GameTheme.accentCyan,
                title: 'Streak Shield',
                badge: hasMaxShieldToday
                    ? 'DAILY LIMIT (1/1)'
                    : '${profile.streakShields}/5 Shields',
                badgeActive: profile.streakShields > 0,
                description: 'Protects your active habit streaks when life gets in the way. Automatically used on missed days.',
                actionLabel: hasMaxShieldToday
                    ? 'Available Tomorrow'
                    : (profile.streakShields >= 5
                          ? 'Max Capacity (5/5)'
                          : 'Get Shield'),
                isActionDisabled:
                    hasMaxShieldToday || profile.streakShields >= 5,
                onTap: _claimStreakShield,
              ),

              const SizedBox(height: 20),

              // Footer Assurance Note
              Center(
                child: Text(
                  'Ads are 100% voluntary and support ongoing pet growth.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 11,
                    color: isDark
                        ? GameTheme.darkTextMuted
                        : GameTheme.lightTextMuted,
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

  Widget _buildBlessingCard({
    required bool isDark,
    required IconData icon,
    required Color accentColor,
    required String title,
    required String badge,
    required bool badgeActive,
    required String description,
    required String actionLabel,
    required bool isActionDisabled,
    required VoidCallback onTap,
  }) {
    final cardBg = isDark ? GameTheme.darkSurface : GameTheme.surfaceRaised;
    final cardBorder = isDark
        ? GameTheme.darkSurfaceBorder
        : GameTheme.surfaceBorderSubtle;
    final textPrimary = isDark
        ? GameTheme.darkTextPrimary
        : GameTheme.lightTextPrimary;
    final textSecondary = isDark
        ? GameTheme.darkTextSecondary
        : GameTheme.lightTextSecondary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(GameRadius.md),
                ),
                child: Icon(icon, color: accentColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontFamily: GameTextStyles.displayFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeActive
                      ? accentColor.withValues(alpha: 0.18)
                      : (isDark
                            ? Colors.white10
                            : Colors.black.withValues(alpha: 0.05)),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    fontFamily: GameTextStyles.monoFamily,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: badgeActive ? accentColor : textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            description,
            style: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              fontSize: 12.5,
              height: 1.45,
              color: textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isActionDisabled ? null : onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: accentColor,
                foregroundColor: Colors.white,
                disabledBackgroundColor: isDark
                    ? Colors.white12
                    : Colors.black12,
                disabledForegroundColor: textSecondary.withValues(alpha: 0.6),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(GameRadius.lg),
                ),
                elevation: 0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (!isActionDisabled) ...[
                    const Icon(Icons.play_arrow_rounded, size: 18),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    actionLabel,
                    style: const TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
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
}
