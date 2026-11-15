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
import '../widgets/pet_face_avatar.dart';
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
    final textPrimary = isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary;
    final textSecondary = isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary;
    final dividerColor = isDark ? GameTheme.darkSurfaceBorder : GameTheme.surfaceBorder;

    final userIndex = entries.indexWhere((e) => e.isCurrentUser);
    final userEntry = userIndex >= 0 ? entries[userIndex] : null;
    final userRank = userIndex >= 0 ? userIndex + 1 : null;
    final isOffline = syncStatus == SyncStatus.offlineCached;

    return Scaffold(
      backgroundColor: isDark ? GameTheme.darkBackground : GameTheme.canvas,
      body: SafeArea(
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
                        'Community',
                        style: TextStyle(
                          fontFamily: GameTextStyles.displayFamily,
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                      Text(
                        _timeLeft,
                        style: TextStyle(
                          fontFamily: GameTextStyles.bodyFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: textSecondary,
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
                color: GameTheme.primary,
                onRefresh: () {
                  FeedbackService.lightTap();
                  return ref.refresh(liveLeaderboardProvider.future);
                },
                child: leaderboardAsync.isLoading && entries.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20),
                        child: LeaderboardSkeleton(),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        itemCount: entries.length,
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          thickness: 0.5,
                          color: dividerColor,
                        ),
                        itemBuilder: (context, index) {
                          final entry = entries[index];
                          final rank = index + 1;
                          return _buildStandingsRow(
                            rank: rank,
                            entry: entry,
                            isDark: isDark,
                            textPrimary: textPrimary,
                            textSecondary: textSecondary,
                          );
                        },
                      ),
              ),
            ),

            // ── Current User Pin (Subtle bottom bar) ──────────────────────
            if (userEntry != null && userRank != null)
              Container(
                decoration: BoxDecoration(
                  color: isDark ? GameTheme.darkSurfaceCard : Colors.white,
                  border: Border(
                    top: BorderSide(color: dividerColor, width: 0.5),
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: GameTheme.primary,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '$userRank',
                          style: const TextStyle(
                            fontFamily: GameTextStyles.bodyFamily,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      PetFaceAvatar(species: userEntry.petSpecies, size: 36),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${userEntry.username} (You)',
                              style: TextStyle(
                                fontFamily: GameTextStyles.bodyFamily,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${userEntry.petName} · Level ${userEntry.petLevel}',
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
                        '${userEntry.weeklyXp} XP',
                        style: TextStyle(
                          fontFamily: GameTextStyles.bodyFamily,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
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

  Widget _buildStandingsRow({
    required int rank,
    required LeaderboardEntry entry,
    required bool isDark,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final isTop3 = rank <= 3;
    final isUser = entry.isCurrentUser;
    final rankColor = isUser
        ? (isDark ? GameTheme.primaryLight : GameTheme.primary)
        : (isTop3 ? (isDark ? GameTheme.accentAmberTextDark : GameTheme.accentAmberTextLight) : textSecondary);

    final rowContent = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isUser ? 12 : 4,
        vertical: isUser ? 10 : 12,
      ),
      child: Row(
        children: [
          // Sleek custom metallic rank badge for top 3, or numeric label
          _buildRankBadge(rank, rankColor),
          const SizedBox(width: 10),

          PetFaceAvatar(species: entry.petSpecies, size: 38),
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
                          fontWeight: isUser || isTop3 ? FontWeight.w700 : FontWeight.w500,
                          color: isUser
                              ? GameTheme.selectedCardTitle(isDark)
                              : textPrimary,
                        ),
                      ),
                    ),
                    if (isUser) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF3B7A56) : const Color(0xFF2D6A4F),
                          borderRadius: BorderRadius.circular(GameRadius.pill),
                        ),
                        child: const Text(
                          'YOU',
                          style: TextStyle(
                            fontFamily: GameTextStyles.bodyFamily,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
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

  Widget _buildRankBadge(int rank, Color fallbackColor) {
    if (rank == 1) {
      return Container(
        height: 26,
        padding: const EdgeInsets.symmetric(horizontal: 7),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF3C7),
          borderRadius: BorderRadius.circular(GameRadius.pill),
          border: Border.all(color: const Color(0xFFF59E0B), width: 1.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(
              Icons.workspace_premium_rounded,
              size: 14,
              color: Color(0xFFB45309),
            ),
            SizedBox(width: 2),
            Text(
              '1',
              style: TextStyle(
                fontFamily: GameTextStyles.monoFamily,
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: Color(0xFFB45309),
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
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(GameRadius.pill),
          border: Border.all(color: const Color(0xFF94A3B8), width: 1.5),
        ),
        alignment: Alignment.center,
        child: const Text(
          '2',
          style: TextStyle(
            fontFamily: GameTextStyles.monoFamily,
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: Color(0xFF475569),
          ),
        ),
      );
    } else if (rank == 3) {
      return Container(
        height: 26,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          color: const Color(0xFFFFEDD5),
          borderRadius: BorderRadius.circular(GameRadius.pill),
          border: Border.all(color: const Color(0xFFD97706), width: 1.5),
        ),
        alignment: Alignment.center,
        child: const Text(
          '3',
          style: TextStyle(
            fontFamily: GameTextStyles.monoFamily,
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: Color(0xFF9A3412),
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
