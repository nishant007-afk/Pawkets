import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/app_providers.dart';
import '../../models/leaderboard_entry.dart';
import '../../core/theme/game_theme.dart';
import '../../services/sync_service.dart';
import '../widgets/rank_badge.dart';

class LeaderboardScreen extends ConsumerStatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  ConsumerState<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends ConsumerState<LeaderboardScreen> {
  Timer? _countdownTimer;
  String _timeLeft = '';

  @override
  void initState() {
    super.initState();
    _updateCountdown();
    // Refresh countdown every minute in production
    if (!Platform.environment.containsKey('FLUTTER_TEST')) {
      _countdownTimer = Timer.periodic(const Duration(minutes: 1), (_) {
        if (mounted) _updateCountdown();
      });
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _updateCountdown() {
    final now = DateTime.now();
    // Reset happens every Monday at midnight local time
    final daysUntilMonday = (DateTime.monday - now.weekday + 7) % 7;
    final nextReset = DateTime(
      now.year,
      now.month,
      now.day + (daysUntilMonday == 0 ? 7 : daysUntilMonday),
    );
    final diff = nextReset.difference(now);
    final days = diff.inDays;
    final hours = diff.inHours % 24;
    setState(() {
      _timeLeft = '${days}d ${hours}h left';
    });
  }

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(leaderboardProvider);
    final syncStatus = ref.watch(syncStatusProvider).value ??
        ref.watch(syncServiceProvider).status;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary;
    final textSecondary = isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary;
    final surfaceColor = isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard;
    final dividerColor = isDark ? GameTheme.darkSurfaceBorder : GameTheme.lightSurfaceBorder;
    final timerColor = isDark ? GameTheme.accentGold : const Color(0xFFD97706);

    final userIndex = entries.indexWhere((e) => e.isCurrentUser);
    final userEntry = userIndex >= 0 ? entries[userIndex] : null;
    final userRank = userIndex >= 0 ? userIndex + 1 : null;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: GameTheme.primary,
          edgeOffset: 12,
          displacement: 56,
          onRefresh: () => ref.refresh(liveLeaderboardProvider.future),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // League Hero Header Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [
                            const Color(0xFF1E293B),
                            const Color(0xFF0F172A),
                          ]
                        : [
                            const Color(0xFFF8FAFC),
                            const Color(0xFFEEF2F6),
                          ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: GameTheme.accentGold.withValues(alpha: 0.35),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: GameTheme.accentGold.withValues(alpha: isDark ? 0.08 : 0.04),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: GameTheme.accentGold.withValues(alpha: 0.15),
                                border: Border.all(
                                  color: GameTheme.accentGold.withValues(alpha: 0.4),
                                ),
                              ),
                              child: const Icon(
                                Icons.shield_rounded,
                                size: 20,
                                color: GameTheme.accentGold,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'RANKS & EXPEDITION',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.5,
                                    color: textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Diamond Expedition League',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: (syncStatus == SyncStatus.onlineLive
                                        ? GameTheme.accentEmerald
                                        : GameTheme.accentGold)
                                    .withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: (syncStatus == SyncStatus.onlineLive
                                          ? GameTheme.accentEmerald
                                          : GameTheme.accentGold)
                                      .withValues(alpha: 0.4),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: syncStatus == SyncStatus.onlineLive
                                          ? GameTheme.accentEmerald
                                          : GameTheme.accentGold,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    syncStatus == SyncStatus.onlineLive
                                        ? 'LIVE'
                                        : (syncStatus == SyncStatus.syncing
                                            ? 'SYNCING'
                                            : 'OFFLINE'),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                      color: syncStatus == SyncStatus.onlineLive
                                          ? GameTheme.accentEmerald
                                          : GameTheme.accentGold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: timerColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: timerColor.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.timer_outlined, size: 13, color: timerColor),
                                  const SizedBox(width: 4),
                                  Text(
                                    _timeLeft,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: timerColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Divider(color: dividerColor, height: 1),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(
                          Icons.stars_rounded,
                          size: 16,
                          color: GameTheme.accentEmerald,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Top 3 pet guardians earn promotion bonuses at the Monday reset.',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // User Position Highlight Banner (if in standings)
              if (userEntry != null && userRank != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    color: GameTheme.primary.withValues(alpha: isDark ? 0.12 : 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: GameTheme.primary.withValues(alpha: 0.4),
                      width: 1.1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: GameTheme.primary,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '#$userRank',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  userEntry.username,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: textPrimary,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: GameTheme.primary.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                  child: const Text(
                                    'YOU',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: GameTheme.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              userRank <= 3
                                  ? 'Guaranteed promotion zone!'
                                  : 'Complete quests to climb into the top 3 podium!',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${userEntry.weeklyXp} XP',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: GameTheme.accentGold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Top 3 Gamified 3D Podium
              if (entries.length >= 3) ...[
                _buildPodium(entries[0], entries[1], entries[2], surfaceColor, textPrimary, textSecondary, isDark),
                const SizedBox(height: 24),
              ],

              // Standings Section Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'LEADERBOARD STANDINGS',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: GameTheme.textMuted,
                    ),
                  ),
                  Text(
                    '${entries.length} Guardian${entries.length == 1 ? '' : 's'}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: GameTheme.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Rankings list
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: entries.length,
                separatorBuilder: (_, i) => const SizedBox(height: 6),
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  return _buildRankRow(index + 1, entry, textPrimary, textSecondary, surfaceColor, dividerColor, isDark);
                },
              ),
              const SizedBox(height: 16),

              if (entries.length < 3) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: dividerColor),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.cloud_sync_rounded, size: 18, color: GameTheme.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'You are the vanguard of your league! Global companions and live rivals synchronize when online.',
                          style: TextStyle(
                            fontSize: 12,
                            color: textSecondary,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

  Widget _buildPodium(
    LeaderboardEntry first,
    LeaderboardEntry second,
    LeaderboardEntry third,
    Color surfaceColor,
    Color textPrimary,
    Color textSecondary,
    bool isDark,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // 2nd Place (Silver)
        Expanded(
          child: _buildPodiumPedestal(
            entry: second,
            rank: 2,
            height: 120,
            badgeColor: const Color(0xFFCBD5E1),
            glowColor: const Color(0xFF94A3B8),
            gradientColors: isDark
                ? [
                    const Color(0xFF334155).withValues(alpha: 0.6),
                    const Color(0xFF1E293B).withValues(alpha: 0.9),
                  ]
                : [
                    const Color(0xFFF1F5F9),
                    const Color(0xFFE2E8F0),
                  ],
            surfaceColor: surfaceColor,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
            isDark: isDark,
          ),
        ),
        const SizedBox(width: 10),

        // 1st Place (Gold - Tallest & Center)
        Expanded(
          child: _buildPodiumPedestal(
            entry: first,
            rank: 1,
            height: 150,
            badgeColor: const Color(0xFFFFD700),
            glowColor: GameTheme.accentGold,
            gradientColors: isDark
                ? [
                    const Color(0xFF78350F).withValues(alpha: 0.45),
                    const Color(0xFF1E293B).withValues(alpha: 0.95),
                  ]
                : [
                    const Color(0xFFFEF9C3),
                    const Color(0xFFFEF08A).withValues(alpha: 0.5),
                  ],
            surfaceColor: surfaceColor,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
            isDark: isDark,
          ),
        ),
        const SizedBox(width: 10),

        // 3rd Place (Bronze)
        Expanded(
          child: _buildPodiumPedestal(
            entry: third,
            rank: 3,
            height: 100,
            badgeColor: const Color(0xFFCD7F32),
            glowColor: const Color(0xFFB45309),
            gradientColors: isDark
                ? [
                    const Color(0xFF451A03).withValues(alpha: 0.4),
                    const Color(0xFF1E293B).withValues(alpha: 0.9),
                  ]
                : [
                    const Color(0xFFFFEDD5),
                    const Color(0xFFFED7AA).withValues(alpha: 0.5),
                  ],
            surfaceColor: surfaceColor,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
            isDark: isDark,
          ),
        ),
      ],
    );
  }

  Widget _buildPodiumPedestal({
    required LeaderboardEntry entry,
    required int rank,
    required double height,
    required Color badgeColor,
    required Color glowColor,
    required List<Color> gradientColors,
    required Color surfaceColor,
    required Color textPrimary,
    required Color textSecondary,
    required bool isDark,
  }) {
    final isFirst = rank == 1;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Trophy/Medal Icon
        Container(
          width: isFirst ? 40 : 34,
          height: isFirst ? 40 : 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: glowColor.withValues(alpha: 0.15),
            border: Border.all(
              color: badgeColor.withValues(alpha: 0.7),
              width: 1.5,
            ),
            boxShadow: isFirst
                ? [
                    BoxShadow(
                      color: glowColor.withValues(alpha: 0.35),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: Icon(
              isFirst ? Icons.emoji_events_rounded : Icons.military_tech_rounded,
              size: isFirst ? 22 : 18,
              color: badgeColor,
            ),
          ),
        ),
        const SizedBox(height: 6),

        // Username
        Text(
          entry.username,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: isFirst ? 13.5 : 12.5,
            fontWeight: FontWeight.w800,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 2),

        // XP Reward text
        Text(
          '${entry.weeklyXp} XP',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w900,
            color: badgeColor,
          ),
        ),
        const SizedBox(height: 8),

        // Pedestal Column
        Container(
          height: height,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradientColors,
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            border: Border.all(
              color: badgeColor.withValues(alpha: isFirst ? 0.6 : 0.35),
              width: isFirst ? 1.5 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: glowColor.withValues(alpha: isFirst ? 0.15 : 0.05),
                blurRadius: isFirst ? 10 : 4,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Rank badge ring
              Container(
                width: isFirst ? 36 : 30,
                height: isFirst ? 36 : 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: badgeColor.withValues(alpha: 0.18),
                  border: Border.all(
                    color: badgeColor.withValues(alpha: 0.6),
                    width: 1.2,
                  ),
                ),
                child: Center(
                  child: Text(
                    '#$rank',
                    style: TextStyle(
                      fontSize: isFirst ? 16 : 13,
                      fontWeight: FontWeight.w900,
                      color: badgeColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Lvl ${entry.petLevel}',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  entry.petName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: GameTheme.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRankRow(
    int position,
    LeaderboardEntry entry,
    Color textPrimary,
    Color textSecondary,
    Color surfaceColor,
    Color dividerColor,
    bool isDark,
  ) {
    final isMe = entry.isCurrentUser;
    final isTop3 = position <= 3;

    Color rankColor;
    if (position == 1) {
      rankColor = GameTheme.accentGold;
    } else if (position == 2) {
      rankColor = const Color(0xFFCBD5E1);
    } else if (position == 3) {
      rankColor = const Color(0xFFCD7F32);
    } else {
      rankColor = GameTheme.textMuted;
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: isMe
            ? GameTheme.primary.withValues(alpha: isDark ? 0.12 : 0.08)
            : surfaceColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isMe
              ? GameTheme.primary.withValues(alpha: 0.5)
              : dividerColor.withValues(alpha: 0.6),
          width: isMe ? 1.2 : 0.8,
        ),
      ),
      child: Row(
        children: [
          // Rank position badge
          SizedBox(
            width: 32,
            child: Row(
              children: [
                if (isTop3) ...[
                  Icon(
                    Icons.military_tech_rounded,
                    size: 16,
                    color: rankColor,
                  ),
                ],
                Text(
                  '#$position',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: rankColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Country pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: GameTheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              entry.country,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: GameTheme.primary,
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Username & Companion Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      entry.username,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: isMe ? GameTheme.primary : textPrimary,
                      ),
                    ),
                    if (isMe) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: GameTheme.primary,
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: const Text(
                          'YOU',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${entry.petName} (Lvl ${entry.petLevel} ${entry.petSpecies.name})',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: textSecondary,
                  ),
                ),
              ],
            ),
          ),

          // XP and Rank badge
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${entry.weeklyXp} XP',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                  color: GameTheme.accentGold,
                ),
              ),
              const SizedBox(height: 2),
              RankBadge(rank: entry.rankTier, compact: true),
            ],
          ),
        ],
      ),
    );
  }
}
