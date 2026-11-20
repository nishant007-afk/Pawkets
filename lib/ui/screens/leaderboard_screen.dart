import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/app_providers.dart';
import '../../models/leaderboard_entry.dart';
import '../../core/theme/game_theme.dart';
import '../../services/sync_service.dart';
import '../../services/feedback_service.dart';
import '../widgets/user_avatar_badge.dart';
import '../widgets/shimmer_skeleton.dart';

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
    if (!kIsWeb && !Platform.environment.containsKey('FLUTTER_TEST')) {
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
    final daysUntilMonday = (DateTime.monday - now.weekday + 7) % 7;
    final nextReset = DateTime(
      now.year,
      now.month,
      now.day + (daysUntilMonday == 0 ? 7 : daysUntilMonday),
    );
    final diff = nextReset.difference(now);
    setState(() {
      _timeLeft = '${diff.inDays}d ${diff.inHours % 24}h left';
    });
  }

  @override
  Widget build(BuildContext context) {
    final leaderboardAsync = ref.watch(liveLeaderboardProvider);
    final entries = leaderboardAsync.value ?? const <LeaderboardEntry>[];
    final syncStatus =
        ref.watch(syncStatusProvider).value ??
        ref.watch(syncServiceProvider).status;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = GameTheme.textPrimaryOf(isDark);
    final textSecondary = GameTheme.textSecondaryOf(isDark);
    final dividerColor = GameTheme.borderOf(isDark);
    final primaryCol = GameTheme.primaryOf(isDark);

    final isOffline = syncStatus == SyncStatus.offlineCached;

    return Scaffold(
      backgroundColor: GameTheme.canvasOf(isDark),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // ── Top Header ───────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Leaderboard',
                        style: TextStyle(
                          fontFamily: GameTextStyles.displayFamily,
                          fontSize: 25,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                          color: textPrimary,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: GameTheme.surfaceElevatedOf(isDark),
                          borderRadius: BorderRadius.circular(GameRadius.pill),
                          border: Border.all(color: dividerColor, width: 0.8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              size: 13,
                              color: textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _timeLeft,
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
                    ],
                  ),
                  if (isOffline) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Showing last synced rankings',
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 12,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 8),

            // ── Standings List ───────────────────────────────────────────
            Expanded(
              child: RefreshIndicator(
                color: primaryCol,
                onRefresh: () {
                  FeedbackService.lightTap();
                  return ref.refresh(liveLeaderboardProvider.future);
                },
                child: leaderboardAsync.isLoading && entries.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20),
                        child: LeaderboardSkeleton(),
                      )
                    : ListView(
                        physics: const ClampingScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(20, 8, 20, MediaQuery.paddingOf(context).bottom + 96),
                        children: [
                          if (entries.isNotEmpty) ...[
                            _buildTopThreePodium(
                              entries.take(3).toList(),
                              isDark: isDark,
                              textPrimary: textPrimary,
                              textSecondary: textSecondary,
                            ),
                            const SizedBox(height: 16),
                          ],
                          if (entries.length > 3)
                            Container(
                              decoration: BoxDecoration(
                                color: GameTheme.surfaceOf(isDark),
                                borderRadius: BorderRadius.circular(GameRadius.lg),
                                border: Border.all(color: dividerColor, width: 0.8),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Column(
                                children: [
                                  for (int i = 3; i < entries.length; i++) ...[
                                    if (i > 3)
                                      Divider(
                                        height: 1,
                                        thickness: 0.5,
                                        color: dividerColor,
                                        indent: 56,
                                      ),
                                    _buildStandingsRow(
                                      rank: i + 1,
                                      entry: entries[i],
                                      isDark: isDark,
                                      textPrimary: textPrimary,
                                      textSecondary: textSecondary,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          if (entries.length <= 2)
                            Padding(
                              padding: const EdgeInsets.only(top: 20),
                              child: Center(
                                child: Text(
                                  'Complete daily habits to earn XP for this week\'s standings.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: GameTextStyles.bodyFamily,
                                    fontSize: 12.5,
                                    color: textSecondary,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopThreePodium(
    List<LeaderboardEntry> top, {
    required bool isDark,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final primaryCol = GameTheme.primaryOf(isDark);
    final border = GameTheme.borderOf(isDark);
    final medalColors = [
      const Color(0xFFE5BA5C),
      const Color(0xFF9CA89F),
      const Color(0xFFC98A5B),
    ];

    return Column(
      children: [
        for (int i = 0; i < top.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: top[i].isCurrentUser
                  ? GameTheme.selectedCardFill(isDark)
                  : GameTheme.surfaceOf(isDark),
              borderRadius: BorderRadius.circular(GameRadius.lg),
              border: Border.all(
                color: top[i].isCurrentUser ? primaryCol : border,
                width: top[i].isCurrentUser ? 1.4 : 0.8,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: medalColors[i].withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${i + 1}',
                    style: GameTextStyles.monoNumber(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: medalColors[i],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                UserAvatarBadge(
                  presetId: top[i].isCurrentUser
                      ? ref.watch(profileProvider).avatarPreset
                      : UserAvatarBadge
                          .presets[top[i].username.hashCode.abs() % UserAvatarBadge.presets.length]
                          .id,
                  size: 40,
                  fallbackInitial: top[i].username,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              top[i].username,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: GameTextStyles.bodyFamily,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: textPrimary,
                              ),
                            ),
                          ),
                          if (top[i].isCurrentUser) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: primaryCol,
                                borderRadius: BorderRadius.circular(GameRadius.pill),
                              ),
                              child: Text(
                                'YOU',
                                style: TextStyle(
                                  fontFamily: GameTextStyles.bodyFamily,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: GameTheme.onPrimaryOf(isDark),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${top[i].petName} · Lv. ${top[i].petLevel}',
                        style: TextStyle(
                          fontFamily: GameTextStyles.bodyFamily,
                          fontSize: 12,
                          color: textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${top[i].weeklyXp} XP',
                  style: GameTextStyles.monoNumber(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: top[i].isCurrentUser ? primaryCol : textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStandingsRow({
    required int rank,
    required LeaderboardEntry entry,
    required bool isDark,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final isTop3 = rank <= 3;
    final isUser = entry.isCurrentUser;
    final primaryCol = GameTheme.primaryOf(isDark);
    final rankColor = isUser
        ? primaryCol
        : (isTop3 ? GameTheme.amberText(isDark) : textSecondary);

    final rowContent = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isUser ? 12 : 4,
        vertical: isUser ? 10 : 12,
      ),
      child: Row(
        children: [
          _buildRankBadge(rank, rankColor, isDark),
          const SizedBox(width: 10),

          UserAvatarBadge(
            presetId: isUser
                ? ref.watch(profileProvider).avatarPreset
                : UserAvatarBadge.presets[entry.username.hashCode.abs() % UserAvatarBadge.presets.length].id,
            size: 40,
            fallbackInitial: entry.username,
          ),
          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        entry.username,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: GameTextStyles.bodyFamily,
                          fontSize: 14.5,
                          fontWeight: isUser || isTop3
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: isUser
                              ? GameTheme.selectedCardTitle(isDark)
                              : textPrimary,
                        ),
                      ),
                    ),
                    if (isUser) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6.5,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: primaryCol,
                          borderRadius: BorderRadius.circular(GameRadius.pill),
                        ),
                        child: Text(
                          'YOU',
                          style: TextStyle(
                            fontFamily: GameTextStyles.bodyFamily,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: GameTheme.onPrimaryOf(isDark),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${entry.petName} · Level ${entry.petLevel}',
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 12.5,
                    color: isUser
                        ? GameTheme.selectedCardSubtitle(isDark)
                        : textSecondary,
                  ),
                ),
              ],
            ),
          ),

          Text(
            '${entry.weeklyXp} XP',
            style: TextStyle(
              fontFamily: GameTextStyles.monoFamily,
              fontSize: 14,
              fontWeight: isUser || isTop3 ? FontWeight.w700 : FontWeight.w500,
              color: isUser
                  ? GameTheme.selectedCardTitle(isDark)
                  : textPrimary,
            ),
          ),
        ],
      ),
    );

    if (isUser) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: GameTheme.selectedCardFill(isDark),
          borderRadius: BorderRadius.circular(GameRadius.md),
          border: Border.all(
            color: GameTheme.selectedCardBorder(isDark),
            width: 1.5,
          ),
        ),
        child: rowContent,
      );
    }

    return rowContent;
  }

  Widget _buildRankBadge(int rank, Color fallbackColor, bool isDark) {
    if (rank == 1) {
      return Container(
        height: 26,
        padding: const EdgeInsets.symmetric(horizontal: 7),
        decoration: BoxDecoration(
          color: GameTheme.amberFill(isDark),
          borderRadius: BorderRadius.circular(GameRadius.pill),
          border: Border.all(color: GameTheme.amberBorder(isDark), width: 1.4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.workspace_premium_rounded,
              size: 14,
              color: GameTheme.amberText(isDark),
            ),
            const SizedBox(width: 2),
            Text(
              '1',
              style: TextStyle(
                fontFamily: GameTextStyles.monoFamily,
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: GameTheme.amberText(isDark),
              ),
            ),
          ],
        ),
      );
    } else if (rank == 2) {
      return Container(
        height: 26,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF282422) : const Color(0xFFF3EFEA),
          borderRadius: BorderRadius.circular(GameRadius.pill),
          border: Border.all(
            color: isDark ? const Color(0xFF6B6059) : const Color(0xFFB5A99F),
            width: 1.4,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          '2',
          style: TextStyle(
            fontFamily: GameTextStyles.monoFamily,
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: isDark ? const Color(0xFFD6CCC2) : const Color(0xFF574E47),
          ),
        ),
      );
    } else if (rank == 3) {
      return Container(
        height: 26,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          color: GameTheme.primarySurfaceOf(isDark),
          borderRadius: BorderRadius.circular(GameRadius.pill),
          border: Border.all(
            color: GameTheme.primaryOf(isDark).withValues(alpha: 0.65),
            width: 1.4,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          '3',
          style: TextStyle(
            fontFamily: GameTextStyles.monoFamily,
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: GameTheme.primaryOf(isDark),
          ),
        ),
      );
    }

    return SizedBox(
      width: 28,
      child: Text(
        '$rank',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: GameTextStyles.monoFamily,
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: fallbackColor,
        ),
      ),
    );
  }
}
