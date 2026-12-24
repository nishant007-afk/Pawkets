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
import '../widgets/pawkets_mascot.dart';
import '../widgets/streak_badge.dart';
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
    // Rebuild only when the current user's avatar preset changes (the
    // podium/standings builders read it below); previously they called
    // ref.watch(profileProvider) themselves, rebuilding on any profile
    // field change.
    ref.watch(profileProvider.select((p) => p.avatarPreset));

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
                    children: [
                      Expanded(
                        child: Text(
                          'Leaderboard',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: GameTextStyles.displayFamily,
                            fontSize: 25,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4,
                            color: textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: GameTheme.surfaceElevatedOf(isDark),
                            borderRadius: BorderRadius.circular(
                              GameRadius.pill,
                            ),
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
                              Flexible(
                                child: Text(
                                  _timeLeft,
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
                        padding: EdgeInsets.fromLTRB(
                          20,
                          8,
                          20,
                          GameTheme.navBarClearance(context),
                        ),
                        children: [
                          if (entries.length >= 3) ...[
                            _buildTopThreePodium(
                              entries.take(3).toList(),
                              isDark: isDark,
                              textPrimary: textPrimary,
                              textSecondary: textSecondary,
                            ),
                            const SizedBox(height: 16),
                          ] else if (entries.isNotEmpty) ...[
                            // Fewer than three ranks: a podium of
                            // placeholders looks broken, so show the
                            // standings rows we actually have.
                            Container(
                              decoration: BoxDecoration(
                                color: GameTheme.surfaceOf(isDark),
                                borderRadius: BorderRadius.circular(
                                  GameRadius.lg,
                                ),
                                border: Border.all(
                                  color: dividerColor,
                                  width: 0.8,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Column(
                                children: [
                                  for (int i = 0; i < entries.length; i++) ...[
                                    if (i > 0)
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
                            const SizedBox(height: 16),
                            _buildEmptyStandingsCard(
                              isDark: isDark,
                              textPrimary: textPrimary,
                              textSecondary: textSecondary,
                            ),
                          ] else ...[
                            _buildEmptyStandingsCard(
                              isDark: isDark,
                              textPrimary: textPrimary,
                              textSecondary: textSecondary,
                            ),
                          ],
                          if (entries.length > 3)
                            Container(
                              decoration: BoxDecoration(
                                color: GameTheme.surfaceOf(isDark),
                                borderRadius: BorderRadius.circular(
                                  GameRadius.lg,
                                ),
                                border: Border.all(
                                  color: dividerColor,
                                  width: 0.8,
                                ),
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
    if (top.isEmpty) return const SizedBox.shrink();

    final rank1 = top[0];
    final rank2 = top.length > 1 ? top[1] : null;
    final rank3 = top.length > 2 ? top[2] : null;

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 16, 10, 0),
      decoration: BoxDecoration(
        color: GameTheme.surfaceOf(isDark),
        borderRadius: BorderRadius.circular(GameRadius.xl),
        border: Border.all(color: GameTheme.borderOf(isDark), width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // 2nd Place (Silver - Left)
          Expanded(
            child: _buildPodiumStep(
              rank: 2,
              entry: rank2,
              pedestalHeight: 96,
              medalColor: const Color(0xFFA0AEC0),
              pedestalGradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFCBD5E0), Color(0xFF718096)],
              ),
              isDark: isDark,
              textPrimary: textPrimary,
              textSecondary: textSecondary,
            ),
          ),
          const SizedBox(width: 8),

          // 1st Place (Gold - Center - Tallest!)
          Expanded(
            child: _buildPodiumStep(
              rank: 1,
              entry: rank1,
              pedestalHeight: 126,
              medalColor: const Color(0xFFE5BA5C),
              pedestalGradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFF6D365), Color(0xFFD4A034)],
              ),
              isDark: isDark,
              textPrimary: textPrimary,
              textSecondary: textSecondary,
            ),
          ),
          const SizedBox(width: 8),

          // 3rd Place (Bronze - Right)
          Expanded(
            child: _buildPodiumStep(
              rank: 3,
              entry: rank3,
              pedestalHeight: 76,
              medalColor: const Color(0xFFC98A5B),
              pedestalGradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFE0A97E), Color(0xFFA86237)],
              ),
              isDark: isDark,
              textPrimary: textPrimary,
              textSecondary: textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPodiumStep({
    required int rank,
    required LeaderboardEntry? entry,
    required double pedestalHeight,
    required Color medalColor,
    required Gradient pedestalGradient,
    required bool isDark,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final isFirst = rank == 1;
    final avatarSize = isFirst ? 50.0 : 42.0;

    if (entry == null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: avatarSize,
            height: avatarSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: GameTheme.canvasOf(isDark),
              border: Border.all(color: GameTheme.borderOf(isDark)),
            ),
            child: Icon(
              Icons.person_outline_rounded,
              color: textSecondary,
              size: 22,
            ),
          ),
          const SizedBox(height: 8),
          Text('-', style: TextStyle(color: textSecondary, fontSize: 13)),
          const SizedBox(height: 12),
          Container(
            height: pedestalHeight,
            decoration: BoxDecoration(
              color: GameTheme.canvasOf(isDark),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(GameRadius.md),
              ),
              border: Border.all(color: GameTheme.borderOf(isDark)),
            ),
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              '$rank',
              style: GameTextStyles.monoNumber(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: textSecondary.withValues(alpha: 0.5),
              ),
            ),
          ),
        ],
      );
    }

    final isMe = entry.isCurrentUser;
    final primaryCol = GameTheme.primaryOf(isDark);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Crown for 1st place, or space placeholder
        if (isFirst)
          const Padding(
            padding: EdgeInsets.only(bottom: 2),
            child: Icon(
              Icons.workspace_premium_rounded,
              color: Color(0xFFF59E0B),
              size: 24,
            ),
          )
        else
          const SizedBox(height: 26),

        // Avatar with medal-colored ring
        Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Container(
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: SweepGradient(
                  colors: [
                    medalColor,
                    medalColor.withValues(alpha: 0.5),
                    medalColor,
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: medalColor.withValues(alpha: 0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: UserAvatarBadge(
                presetId: isMe
                    ? ref.read(profileProvider).avatarPreset
                    : UserAvatarBadge
                          .presets[entry.username.hashCode.abs() %
                              UserAvatarBadge.presets.length]
                          .id,
                size: avatarSize,
                fallbackInitial: entry.username,
              ),
            ),
            if (isMe)
              Positioned(
                bottom: -5,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: primaryCol,
                    borderRadius: BorderRadius.circular(GameRadius.pill),
                  ),
                  child: Text(
                    'YOU',
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                      color: GameTheme.onPrimaryOf(isDark),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),

        // Username
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            entry.username,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              fontSize: isFirst ? 13.5 : 12.0,
              fontWeight: FontWeight.w700,
              color: isMe ? primaryCol : textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 2),

        // XP & Streak pills. Wrap (not Row): at 320dp each podium cell is
        // ~81dp wide and the side-by-side pills (~90-104dp) overflowed;
        // wrapping stacks them inside the cell instead.
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 4,
          runSpacing: 4,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: medalColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(GameRadius.pill),
              ),
              child: Text(
                '${entry.weeklyXp} XP',
                style: GameTextStyles.monoNumber(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: isDark
                      ? medalColor
                      : Color.lerp(medalColor, Colors.black, 0.25)!,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF2A170A)
                    : const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(GameRadius.pill),
                border: Border.all(
                  color: const Color(0xFFFF8A1F).withValues(alpha: 0.5),
                  width: 0.8,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  BurningFlame(
                    streakDays: entry.streakDays,
                    size: 10,
                    animate: false,
                  ),
                  const SizedBox(width: 2.5),
                  Text(
                    '${entry.streakDays}d',
                    style: TextStyle(
                      fontFamily: GameTextStyles.monoFamily,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: isDark
                          ? const Color(0xFFFFB74D)
                          : const Color(0xFFC2410C),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // 3D Stepped Pedestal Block
        Container(
          height: pedestalHeight,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: pedestalGradient,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(GameRadius.lg),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 6,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$rank',
                style: GameTextStyles.monoNumber(
                  fontSize: isFirst ? 34 : 26,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              Icon(
                isFirst ? Icons.star_rounded : Icons.military_tech_rounded,
                size: isFirst ? 18 : 14,
                color: Colors.white.withValues(alpha: 0.8),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyStandingsCard({
    required bool isDark,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: GameTheme.surfaceOf(isDark),
        borderRadius: BorderRadius.circular(GameRadius.xl),
        border: Border.all(color: GameTheme.borderOf(isDark)),
      ),
      child: Column(
        children: [
          const PawketsMascot(size: 68, mood: MascotMood.cheering),
          const SizedBox(height: 14),
          Text(
            'The Woodland Arena Awaits!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: GameTextStyles.displayFamily,
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'The podium is waiting for its champions this week. Complete your daily rituals to earn XP and take the crown!',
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
    // At accessibility text scales the trailing XP/streak column squeezes
    // the name to a couple of letters, so it moves under the subtitle.
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.4;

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
                ? ref.read(profileProvider).avatarPreset
                : UserAvatarBadge
                      .presets[entry.username.hashCode.abs() %
                          UserAvatarBadge.presets.length]
                      .id,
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 12.5,
                    color: isUser
                        ? GameTheme.selectedCardSubtitle(isDark)
                        : textSecondary,
                  ),
                ),
                if (largeText) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '${entry.weeklyXp} XP',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: GameTextStyles.monoFamily,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: isUser
                                ? GameTheme.selectedCardTitle(isDark)
                                : textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      BurningFlame(
                        streakDays: entry.streakDays,
                        size: 11,
                        animate: false,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '${entry.streakDays}d',
                        style: TextStyle(
                          fontFamily: GameTextStyles.monoFamily,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? const Color(0xFFFFB74D)
                              : const Color(0xFFC2410C),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          if (!largeText)
            Flexible(
              fit: FlexFit.loose,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${entry.weeklyXp} XP',
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: GameTextStyles.monoFamily,
                      fontSize: 14,
                      fontWeight: isUser || isTop3
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isUser
                          ? GameTheme.selectedCardTitle(isDark)
                          : textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      BurningFlame(
                        streakDays: entry.streakDays,
                        size: 11,
                        animate: false,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '${entry.streakDays}d',
                        style: TextStyle(
                          fontFamily: GameTextStyles.monoFamily,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? const Color(0xFFFFB74D)
                              : const Color(0xFFC2410C),
                        ),
                      ),
                    ],
                  ),
                ],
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
