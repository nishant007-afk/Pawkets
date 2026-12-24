import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/game_theme.dart';
import '../../models/habit.dart';
import '../../models/pet.dart';
import '../../models/user_profile.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_provider.dart';
import '../../services/feedback_service.dart';
import '../widgets/pet_face_avatar.dart';
import '../widgets/pawkets_icons.dart';
import '../widgets/streak_badge.dart';
import '../widgets/user_avatar_badge.dart';
import '../widgets/weekly_recap_card.dart';
import 'auth_page.dart';
import 'edit_profile_screen.dart';
import 'pet_garden_screen.dart';
import 'sanctuary_shop_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  Widget _buildProfileAvatar(
    UserProfile profile,
    bool isDark, {
    double size = 48,
  }) {
    final mappedPreset = switch (profile.avatarPreset) {
      'panda' => 'leaf',
      'fox' => 'sun',
      'snow' || 'leopard' => 'moon',
      'bear' => 'mountain',
      _ => profile.avatarPreset,
    };
    return UserAvatarBadge(
      presetId: mappedPreset,
      size: size,
      fallbackInitial: profile.effectiveDisplayName,
    );
  }

  void _navigateToEditProfile() {
    FeedbackService.lightTap();
    Navigator.push(context, GameTheme.smoothRoute(const EditProfileScreen()));
  }

  void _showEditProfileSheet(UserProfile profile, Pet pet) {
    _navigateToEditProfile();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final pet = ref.watch(petProvider);
    final habits = ref.watch(habitsProvider);
    final authState = ref.watch(authProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final tp = GameTheme.textPrimaryOf(isDark);
    final ts = GameTheme.textSecondaryOf(isDark);
    final tm = GameTheme.textMutedOf(isDark);
    final primaryCol = GameTheme.primaryOf(isDark);
    final isGuest = authState.user == null || authState.user!.isGuest;

    final maxStreak = ref.watch(sanctuaryStreakProvider);

    final today = DateTime.now();
    final activeHabits = habits.where((h) => !h.isArchived).toList();
    final completedCount = activeHabits
        .where((h) => h.isCompletedOnDate(today))
        .length;
    final completionRate = activeHabits.isNotEmpty
        ? ((completedCount / activeHabits.length) * 100).round()
        : 0;

    return Scaffold(
      backgroundColor: GameTheme.canvasOf(isDark),
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                GameTheme.navBarClearance(context),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Header Title & Settings Icon Button ─────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          'Profile',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: GameTextStyles.displayFamily,
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                            color: tp,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: GameTheme.surfaceOf(isDark),
                            borderRadius: BorderRadius.circular(GameRadius.md),
                            border: Border.all(
                              color: GameTheme.borderOf(isDark),
                              width: 0.8,
                            ),
                          ),
                          child: Center(
                            child: Icon(
                              Icons.settings_rounded,
                              size: 20,
                              color: ts,
                            ),
                          ),
                        ),
                        tooltip: 'Settings',
                        onPressed: () {
                          FeedbackService.lightTap();
                          Navigator.push(
                            context,
                            GameTheme.smoothRoute(const SettingsScreen()),
                          );
                        },
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // ── Unified Profile Card ────────────────────────────
                  _buildUnifiedProfileCard(
                    profile: profile,
                    pet: pet,
                    maxStreak: maxStreak,
                    totalXp: profile.totalLifetimeXp,
                    completionRate: completionRate,
                    isGuest: isGuest,
                    email: authState.user?.email,
                    habits: activeHabits,
                    tp: tp,
                    ts: ts,
                    tm: tm,
                    isDark: isDark,
                  ),

                  // Calm recap of the same rolling week the chart shows;
                  // hides itself when nothing was completed this week.
                  WeeklyRecapCard(habits: activeHabits),

                  if (isGuest) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: GameTheme.surfaceOf(isDark),
                        borderRadius: BorderRadius.circular(GameRadius.lg),
                        border: Border.all(
                          color: primaryCol.withValues(alpha: 0.25),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: primaryCol.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(
                                GameRadius.md,
                              ),
                            ),
                            child: Center(
                              child: Icon(
                                Icons.cloud_outlined,
                                size: 18,
                                color: primaryCol,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Guest account',
                                  style: TextStyle(
                                    fontFamily: GameTextStyles.bodyFamily,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: tp,
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  'Sign in to back up and sync your progress',
                                  style: TextStyle(
                                    fontFamily: GameTextStyles.bodyFamily,
                                    fontSize: 12,
                                    color: ts,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            flex: 0,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: TextButton(
                                onPressed: () {
                                  FeedbackService.lightTap();
                                  Navigator.push(
                                    context,
                                    GameTheme.smoothRoute(
                                      const AuthPage(isInitialAuth: false),
                                    ),
                                  );
                                },
                                style: TextButton.styleFrom(
                                  backgroundColor: primaryCol.withValues(
                                    alpha: 0.12,
                                  ),
                                  foregroundColor: primaryCol,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      GameRadius.pill,
                                    ),
                                  ),
                                ),
                                child: const Text(
                                  'Sign in',
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontFamily: GameTextStyles.bodyFamily,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // ── COMPANION & SANCTUARY ───────────────────────────
                  _buildSectionHeader('Companion', tm),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: GameTheme.surfaceOf(isDark),
                      borderRadius: BorderRadius.circular(GameRadius.lg),
                      border: Border.all(
                        color: GameTheme.borderOf(isDark),
                        width: 0.8,
                      ),
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            PetFaceAvatar(
                              species: pet.species,
                              size: 48,
                              accessoryId: null,
                              accentColorValue: null,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          pet.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontFamily:
                                                GameTextStyles.displayFamily,
                                            fontSize: 16.5,
                                            fontWeight: FontWeight.w600,
                                            color: tp,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: primaryCol.withValues(
                                            alpha: 0.12,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            GameRadius.xs,
                                          ),
                                        ),
                                        child: Text(
                                          'Lv. ${pet.level}',
                                          style: TextStyle(
                                            fontFamily:
                                                GameTextStyles.monoFamily,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: primaryCol,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${pet.stageTitle} · ${pet.species.name}',
                                    style: TextStyle(
                                      fontFamily: GameTextStyles.bodyFamily,
                                      fontSize: 12.5,
                                      color: ts,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Divider(
                          height: 1,
                          thickness: 0.6,
                          color: GameTheme.borderOf(isDark),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  FeedbackService.lightTap();
                                  Navigator.push(
                                    context,
                                    GameTheme.smoothRoute(
                                      const PetGardenScreen(),
                                    ),
                                  );
                                },
                                icon: PawketsIcon(
                                  type: PawketsIconType.garden,
                                  size: 16,
                                  color: tp,
                                ),
                                label: const Text('Garden'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: tp,
                                  side: BorderSide(
                                    color: GameTheme.borderOf(isDark),
                                    width: 0.8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      GameRadius.md,
                                    ),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 11,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  FeedbackService.lightTap();
                                  Navigator.push(
                                    context,
                                    GameTheme.smoothRoute(
                                      const SanctuaryShopScreen(),
                                    ),
                                  );
                                },
                                icon: Icon(
                                  Icons.water_drop_outlined,
                                  size: 15,
                                  color: primaryCol,
                                ),
                                label: Text(
                                  '${profile.dewdrops} · Shop',
                                  style: TextStyle(
                                    fontFamily: GameTextStyles.bodyFamily,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: tp,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: primaryCol.withValues(
                                    alpha: 0.08,
                                  ),
                                  side: BorderSide(
                                    color: primaryCol.withValues(alpha: 0.25),
                                    width: 0.8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      GameRadius.md,
                                    ),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 11,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Bottom breathing room comes from the scroll padding's
                  // nav clearance above, not a fixed spacer that classed
                  // with the old 44dp total.
                ],
              ),
            ),
          ),

          // Status bar fade gradient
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
                      GameTheme.canvasOf(isDark),
                      GameTheme.canvasOf(isDark).withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Helper UI Methods ───────────────────────────────────────────────────

  Widget _buildSectionHeader(String title, Color tm) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: TextStyle(
          fontFamily: GameTextStyles.bodyFamily,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: tm,
        ),
      ),
    );
  }

  Widget _buildUnifiedProfileCard({
    required UserProfile profile,
    required Pet pet,
    required int maxStreak,
    required int totalXp,
    required int completionRate,
    required bool isGuest,
    required String? email,
    required List<Habit> habits,
    required Color tp,
    required Color ts,
    required Color tm,
    required bool isDark,
  }) {
    final primaryCol = GameTheme.primaryOf(isDark);
    return Container(
      decoration: BoxDecoration(
        color: GameTheme.surfaceOf(isDark),
        borderRadius: BorderRadius.circular(GameRadius.lg),
        border: Border.all(color: GameTheme.borderOf(isDark), width: 0.8),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: Row(
              children: [
                _buildProfileAvatar(profile, isDark, size: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              profile.effectiveDisplayName,
                              style: TextStyle(
                                fontFamily: GameTextStyles.displayFamily,
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: tp,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 1),
                      Text(
                        '${profile.effectiveHandle} · ${profile.woodlandTitle}',
                        style: TextStyle(
                          fontFamily: GameTextStyles.bodyFamily,
                          fontSize: 12.5,
                          color: ts,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (!isGuest && email != null) ...[
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Icon(
                              Icons.verified_outlined,
                              size: 13,
                              color: primaryCol,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                email,
                                style: TextStyle(
                                  fontFamily: GameTextStyles.monoFamily,
                                  fontSize: 11.5,
                                  color: ts,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  flex: 0,
                  child: OutlinedButton(
                    onPressed: () => _showEditProfileSheet(profile, pet),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: tp,
                      side: BorderSide(
                        color: GameTheme.borderOf(isDark),
                        width: 0.8,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(GameRadius.sm),
                      ),
                    ),
                    child: const Text(
                      'Edit',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 0.6, color: GameTheme.borderOf(isDark)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    iconWidget: BurningFlame(
                      streakDays: maxStreak,
                      size: 15,
                      showOuterGlow: false,
                    ),
                    value: '${maxStreak}d',
                    label: 'Streak',
                    tp: tp,
                    ts: ts,
                  ),
                ),
                _buildStatDivider(isDark),
                Expanded(
                  child: _buildStatItem(
                    iconWidget: PawketsIcon(
                      type: PawketsIconType.xp,
                      size: 15,
                      filled: true,
                      color: GameTheme.amberText(isDark),
                    ),
                    value: '$totalXp',
                    label: 'Total XP',
                    tp: tp,
                    ts: ts,
                  ),
                ),
                _buildStatDivider(isDark),
                Expanded(
                  child: _buildStatItem(
                    iconWidget: PawketsIcon(
                      type: PawketsIconType.dewdrop,
                      size: 15,
                      filled: true,
                      color: primaryCol,
                    ),
                    value: '${profile.dewdrops}',
                    label: 'Dewdrops',
                    tp: tp,
                    ts: ts,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 0.6, color: GameTheme.borderOf(isDark)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: _buildWeeklyChart(habits, tp: tp, ts: ts, isDark: isDark),
          ),
        ],
      ),
    );
  }

  /// Last-7-days completion bar chart (analytics pattern from banking/
  /// EV dashboards), computed from existing completedDates.
  Widget _buildWeeklyChart(
    List<Habit> habits, {
    required Color tp,
    required Color ts,
    required bool isDark,
  }) {
    const weekdayNames = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = List.generate(7, (i) => today.subtract(Duration(days: 6 - i)));
    final counts = days.map((d) {
      final key = Habit.formatDate(d);
      return habits.where((h) => h.completedDates.contains(key)).length;
    }).toList();
    final maxCount = counts.fold<int>(1, (m, c) => c > m ? c : m);
    final primaryCol = GameTheme.primaryOf(isDark);

    // Week-over-week delta (analytics pattern from banking dashboards).
    final thisWeek = counts.fold<int>(0, (s, c) => s + c);
    final prevWeek = List.generate(7, (i) {
      final d = today.subtract(Duration(days: 13 - i));
      final key = Habit.formatDate(d);
      return habits.where((h) => h.completedDates.contains(key)).length;
    }).fold<int>(0, (s, c) => s + c);
    final delta = thisWeek - prevWeek;
    final deltaLabel = delta == 0
        ? 'Same as last week'
        : '${delta > 0 ? '▲' : '▼'} ${delta.abs()} vs last week';
    final deltaColor = delta == 0
        ? ts
        : (delta > 0 ? primaryCol : GameTheme.accentRuby);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                'This week',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: GameTextStyles.displayFamily,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: tp,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: deltaColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(GameRadius.pill),
                ),
                child: Text(
                  deltaLabel,
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: deltaColor,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          'Habits completed per day',
          style: TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 12,
            color: ts,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(7, (i) {
            final count = counts[i];
            final isToday = i == 6;
            return Semantics(
              label: '${weekdayNames[days[i].weekday - 1]}: $count completed',
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    width: 26,
                    height: 10 + 44 * (count / maxCount),
                    decoration: BoxDecoration(
                      color: count == 0
                          ? GameTheme.surfaceElevatedOf(isDark)
                          : (isToday
                                ? primaryCol
                                : primaryCol.withValues(alpha: 0.45)),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(6),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    weekdayNames[days[i].weekday - 1][0],
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: ts,
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildStatItem({
    IconData? icon,
    Color? iconColor,
    Widget? iconWidget,
    required String value,
    required String label,
    required Color tp,
    required Color ts,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            iconWidget ?? Icon(icon, size: 14, color: iconColor),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                value,
                style: TextStyle(
                  fontFamily: GameTextStyles.monoFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: tp,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 11,
            color: ts,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildStatDivider(bool isDark) {
    return Container(height: 24, width: 0.8, color: GameTheme.borderOf(isDark));
  }
}
