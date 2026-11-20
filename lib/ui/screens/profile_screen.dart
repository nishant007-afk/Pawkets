import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/game_constants.dart';
import '../../core/theme/game_theme.dart';
import '../../models/pet.dart';
import '../../models/user_profile.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_provider.dart';
import '../../services/feedback_service.dart';
import '../../services/streak_experiment_service.dart';
import '../widgets/pet_face_avatar.dart';
import '../widgets/user_avatar_badge.dart';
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

  void _showSanctuaryGuide(
    bool isDark,
    Color tp,
    Color ts,
    Color primaryCol,
    Color onPrimaryCol,
  ) {
    FeedbackService.lightTap();
    showModalBottomSheet(
      context: context,
      backgroundColor: GameTheme.surfaceOf(isDark),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(GameRadius.xxl),
        ),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 32,
                height: 3.5,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white24 : Colors.black12,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Sanctuary Guide',
              style: TextStyle(
                fontFamily: GameTextStyles.displayFamily,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: tp,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '• Completing daily rituals fills your food bowl with XP treats.\n'
              '• Feed your companion anytime to level them up from Egg to Adult.\n'
              '• Keep a steady daily rhythm to earn streak shields and rise on the leaderboard.',
              style: TextStyle(
                fontFamily: GameTextStyles.bodyFamily,
                fontSize: 13.5,
                height: 1.5,
                color: ts,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryCol,
                  foregroundColor: onPrimaryCol,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(GameRadius.pill),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Got it',
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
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
    final onPrimaryCol = GameTheme.onPrimaryOf(isDark);
    final isGuest = authState.user == null || authState.user!.isGuest;

    final maxStreak = StreakExperimentService.computeSanctuaryStreak(
      habits,
      DateTime.now(),
    );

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
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Header Title & Settings Icon Button ─────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        'Profile',
                        style: TextStyle(
                          fontFamily: GameTextStyles.displayFamily,
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                          color: tp,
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
                          child: Icon(
                            Icons.settings_outlined,
                            size: 19,
                            color: ts,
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
                    tp: tp,
                    ts: ts,
                    tm: tm,
                    isDark: isDark,
                  ),

                  if (isGuest) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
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
                          Icon(
                            Icons.cloud_outlined,
                            color: primaryCol,
                            size: 22,
                          ),
                          const SizedBox(width: 12),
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
                                  'Sign in to sync your habits, pets, and streaks to the cloud',
                                  style: TextStyle(
                                    fontFamily: GameTextStyles.bodyFamily,
                                    fontSize: 12,
                                    color: ts,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton(
                            onPressed: () {
                              FeedbackService.lightTap();
                              Navigator.push(
                                context,
                                GameTheme.smoothRoute(
                                  const AuthPage(isInitialAuth: false),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryCol,
                              foregroundColor: onPrimaryCol,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  GameRadius.md,
                                ),
                              ),
                            ),
                            child: const Text(
                              'Sign in',
                              style: TextStyle(
                                fontFamily: GameTextStyles.bodyFamily,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // ── COMPANION & SANCTUARY ───────────────────────────
                  _buildSectionHeader('Companion & sanctuary', tm),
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
                            PetFaceAvatar(species: pet.species, size: 48),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        pet.name,
                                        style: TextStyle(
                                          fontFamily:
                                              GameTextStyles.displayFamily,
                                          fontSize: 16.5,
                                          fontWeight: FontWeight.w600,
                                          color: tp,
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
                            IconButton(
                              icon: Icon(
                                Icons.info_outline_rounded,
                                size: 19,
                                color: tm,
                              ),
                              tooltip: 'Sanctuary guide',
                              onPressed: () => _showSanctuaryGuide(
                                isDark,
                                tp,
                                ts,
                                primaryCol,
                                onPrimaryCol,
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
                                icon: const Icon(
                                  Icons.nature_people_outlined,
                                  size: 16,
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
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  FeedbackService.lightTap();
                                  Navigator.push(
                                    context,
                                    GameTheme.smoothRoute(
                                      const SanctuaryShopScreen(),
                                    ),
                                  );
                                },
                                icon: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.water_drop_outlined,
                                      size: 14,
                                      color: onPrimaryCol,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${profile.dewdrops}',
                                      style: TextStyle(
                                        fontFamily: GameTextStyles.monoFamily,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: onPrimaryCol,
                                      ),
                                    ),
                                  ],
                                ),
                                label: const Text('Shop'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: primaryCol,
                                  foregroundColor: onPrimaryCol,
                                  elevation: 0,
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

                  const SizedBox(height: 24),

                  // ── HABIT JOURNEY STATS ─────────────────────────────
                  _buildSectionHeader('Ritual journey', tm),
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildJourneyMetric(
                          icon: Icons.checklist_rounded,
                          iconColor: ts,
                          value: '${activeHabits.length}',
                          label: 'Active habits',
                          tp: tp,
                          ts: ts,
                        ),
                        _buildStatDivider(isDark),
                        _buildJourneyMetric(
                          icon: Icons.task_alt_rounded,
                          iconColor: GameTheme.forestOf(isDark),
                          value: '$completedCount',
                          label: 'Done today',
                          tp: tp,
                          ts: ts,
                        ),
                        _buildStatDivider(isDark),
                        _buildJourneyMetric(
                          icon: Icons.shield_outlined,
                          iconColor: ts,
                          value: '${profile.streakShields}',
                          label: 'Shields',
                          tp: tp,
                          ts: ts,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),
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

  Widget _buildJourneyMetric({
    required IconData icon,
    required Color iconColor,
    required String value,
    required String label,
    required Color tp,
    required Color ts,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: iconColor),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            fontFamily: GameTextStyles.monoFamily,
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: tp,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 11.5,
            color: ts,
          ),
        ),
      ],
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
                OutlinedButton(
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
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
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
                    icon: Icons.local_fire_department_outlined,
                    iconColor: GameTheme.amberText(isDark),
                    value: '${maxStreak}d',
                    label: 'Streak',
                    tp: tp,
                    ts: ts,
                  ),
                ),
                _buildStatDivider(isDark),
                Expanded(
                  child: _buildStatItem(
                    icon: Icons.bolt_outlined,
                    iconColor: ts,
                    value: '$totalXp',
                    label: 'Total XP',
                    tp: tp,
                    ts: ts,
                  ),
                ),
                _buildStatDivider(isDark),
                Expanded(
                  child: _buildStatItem(
                    icon: Icons.pets_outlined,
                    iconColor: primaryCol,
                    value: 'Lv. ${pet.level}',
                    label: pet.name,
                    tp: tp,
                    ts: ts,
                  ),
                ),
                _buildStatDivider(isDark),
                Expanded(
                  child: _buildStatItem(
                    icon: Icons.task_alt_rounded,
                    iconColor: GameTheme.forestOf(isDark),
                    value: '$completionRate%',
                    label: 'Completed',
                    tp: tp,
                    ts: ts,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required Color iconColor,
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
            Icon(icon, size: 14, color: iconColor),
            const SizedBox(width: 4),
            Text(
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
    return Container(
      height: 24,
      width: 0.8,
      color: GameTheme.borderOf(isDark),
    );
  }
}
