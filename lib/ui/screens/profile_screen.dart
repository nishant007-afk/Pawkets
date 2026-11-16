import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/game_constants.dart';
import '../../core/theme/game_theme.dart';
import '../../models/habit.dart';
import '../../models/pet.dart';
import '../../models/user_profile.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_provider.dart';
import '../../services/feedback_service.dart';
import '../../services/notification_service.dart';
import '../widgets/pet_face_avatar.dart';
import 'account_details_screen.dart';
import 'auth_page.dart';
import 'contact_page.dart';
import 'edit_profile_screen.dart';
import 'pet_garden_screen.dart';
import 'privacy_policy_page.dart';
import 'terms_of_service_page.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _dailyReminders = true;
  String _reminderTime = '20:00';
  bool _soundFx = true;
  bool _hapticFeedback = true;

  @override
  void initState() {
    super.initState();
    final s = ref.read(storageServiceProvider);
    _dailyReminders = s.loadDailyReminders();
    _reminderTime = s.loadDailyReminderTime();
    _soundFx = s.loadSoundFx();
    _hapticFeedback = s.loadHapticFeedback();
  }

  Future<void> _pickReminderTime() async {
    final parts = _reminderTime.split(':');
    final h = int.tryParse(parts.first) ?? 20;
    final m = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: h, minute: m),
    );
    if (!mounted || picked == null) return;
    final fmt =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(() => _reminderTime = fmt);
    ref.read(storageServiceProvider).saveDailyReminderTime(fmt);
    _refreshReminder();
    if (mounted) {
      FeedbackService.lightTap();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Daily reminder scheduled for $fmt.'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _refreshReminder() {
    final s = ref.read(storageServiceProvider);
    NotificationService.refreshDailyReminder(
      remindersEnabled: s.loadDailyReminders(),
      reminderTime: s.loadDailyReminderTime(),
      habits: ref.read(habitsProvider),
    ).catchError((e) => debugPrint('Reminder refresh error: $e'));
  }

  void _handleCloudBackup() async {
    final profile = ref.read(profileProvider);
    final pet = ref.read(petProvider);
    final habits = ref.read(habitsProvider);
    final syncService = ref.read(syncServiceProvider);
    FeedbackService.lightTap();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Syncing data to cloud...'),
        duration: Duration(seconds: 2),
      ),
    );

    final success = await syncService.backupUserData(
      profile: profile,
      pet: pet,
      habits: habits,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      FeedbackService.lightTap();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            success
                ? 'Cloud backup successful! Everything is synced.'
                : 'Data saved locally. Will sync when back online.',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _handleExportData() {
    final profile = ref.read(profileProvider);
    final pet = ref.read(petProvider);
    final habits = ref.read(habitsProvider);
    final exportMap = {
      'pawkets_version': '1.2.0',
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'profile': profile.toJson(),
      'pet': pet.toJson(),
      'habits': habits.map((h) => h.toJson()).toList(),
    };
    FeedbackService.lightTap();
    final jsonStr = const JsonEncoder.withIndent('  ').convert(exportMap);
    Clipboard.setData(ClipboardData(text: jsonStr));

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
          'Backup data copied to clipboard! Save it in a safe place.',
        ),
        duration: Duration(seconds: 3),
      ),
    );
  }

  void _handleResetData() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: GameTheme.surfaceOf(isDark),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(GameRadius.xl),
        ),
        title: const Text(
          'Reset all progress and restore default habits?',
          style: TextStyle(
            fontFamily: GameTextStyles.displayFamily,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        content: const Text(
          'This will reset habits, streaks, and companion progress back to the clean starter state.',
          style: TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 13.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: GameTheme.accentRuby,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(GameRadius.md),
              ),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              final storage = ref.read(storageServiceProvider);
              final now = DateTime.now();

              final starterHabits = [
                Habit(
                  id: 'seed_water',
                  title: 'Drink 500ml water',
                  description: 'Morning hydration before caffeine',
                  category: CategoryItem(
                    id: 'health',
                    name: 'Health',
                    color: GameTheme.primaryOf(isDark),
                  ),
                  frequency: HabitFrequency.daily,
                  timeOfDay: HabitTimeOfDay.morning,
                  xpReward: 15,
                  currentStreak: 0,
                  bestStreak: 0,
                  completedDates: const [],
                  createdAt: now,
                ),
                Habit(
                  id: 'seed_walk',
                  title: '15-minute nature walk',
                  description: 'Brisk walk around the neighborhood',
                  category: const CategoryItem(
                    id: 'fitness',
                    name: 'Fitness',
                    color: Color(0xFFEF4444),
                  ),
                  frequency: HabitFrequency.daily,
                  timeOfDay: HabitTimeOfDay.afternoon,
                  xpReward: 20,
                  currentStreak: 0,
                  bestStreak: 0,
                  completedDates: const [],
                  createdAt: now,
                ),
                Habit(
                  id: 'seed_read',
                  title: 'Read 10 pages of a book',
                  description: 'Mindful reading session',
                  category: const CategoryItem(
                    id: 'focus',
                    name: 'Focus',
                    color: Color(0xFF6366F1),
                  ),
                  frequency: HabitFrequency.daily,
                  timeOfDay: HabitTimeOfDay.evening,
                  xpReward: 25,
                  currentStreak: 0,
                  bestStreak: 0,
                  completedDates: const [],
                  createdAt: now,
                ),
                Habit(
                  id: 'seed_meditate',
                  title: '5 minutes mindful breathing',
                  description: 'Clear mind and center thoughts',
                  category: const CategoryItem(
                    id: 'mind',
                    name: 'Mind',
                    color: Color(0xFF8B5CF6),
                  ),
                  frequency: HabitFrequency.daily,
                  timeOfDay: HabitTimeOfDay.morning,
                  xpReward: 15,
                  currentStreak: 0,
                  bestStreak: 0,
                  completedDates: const [],
                  createdAt: now,
                ),
              ];
              await storage.saveHabits(starterHabits);
              ref.read(habitsProvider.notifier).reload(starterHabits);

              final resetPet = Pet(
                id: 'pet_starter',
                name: 'Luna',
                species: PetSpecies.redPanda,
                level: 1,
                currentXp: 0,
                availableFoodXp: 0,
                happiness: 1.0,
                stage: 1,
              );
              await storage.savePet(resetPet);
              ref.read(petProvider.notifier).reload(resetPet);

              final resetProfile = UserProfile(
                id: 'user_local_1',
                username: 'Pathfinder',
                displayName: 'Pathfinder',
                handle: '@pathfinder',
                woodlandTitle: 'Mindful Pathfinder',
                avatarPreset: 'panda',
                dailyRitualGoal: 5,
                countryCode: 'NP',
                totalLifetimeXp: 0,
                weekXp: 0,
                weekStartKey: Habit.formatDate(Habit.weekStart(now)),
              );
              await storage.saveProfile(resetProfile);
              ref.read(profileProvider.notifier).reload(resetProfile);
              ref.invalidate(liveLeaderboardProvider);

              FeedbackService.levelUp();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    behavior: SnackBarBehavior.floating,
                    content: Text(
                      'All progress reset to starter data successfully!',
                    ),
                    duration: Duration(seconds: 2),
                  ),
                );
              }
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileAvatar(
    UserProfile profile,
    bool isDark, {
    double size = 48,
  }) {
    final preset = profile.avatarPreset;
    switch (preset) {
      case 'fox':
        return PetFaceAvatar(species: PetSpecies.forestFox, size: size);
      case 'panda':
        return PetFaceAvatar(species: PetSpecies.redPanda, size: size);
      case 'snow':
      case 'leopard':
        return PetFaceAvatar(species: PetSpecies.snowLeopard, size: size);
      case 'bear':
        return PetFaceAvatar(species: PetSpecies.ironBear, size: size);
      case 'amber':
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: GameTheme.amberFill(isDark),
            shape: BoxShape.circle,
            border: Border.all(
              color: GameTheme.amberBorder(isDark),
              width: 1.5,
            ),
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.local_fire_department_rounded,
            color: GameTheme.amberText(isDark),
            size: size * 0.55,
          ),
        );
      case 'emerald':
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: GameTheme.completedRowFill(isDark),
            shape: BoxShape.circle,
            border: Border.all(
              color: GameTheme.forestOf(isDark),
              width: 1.5,
            ),
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.park_rounded,
            color: GameTheme.forestOf(isDark),
            size: size * 0.55,
          ),
        );
      case 'violet':
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: const Color(0xFFEDE9FE),
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF8B5CF6), width: 1.5),
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.auto_awesome_rounded,
            color: const Color(0xFF7C3AED),
            size: size * 0.55,
          ),
        );
      case 'ocean':
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: const Color(0xFFE0F2FE),
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF0EA5E9), width: 1.5),
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.water_drop_rounded,
            color: const Color(0xFF0284C7),
            size: size * 0.55,
          ),
        );
      default:
        final letter = (profile.displayName.isNotEmpty
            ? profile.displayName
            : profile.username);
        return CircleAvatar(
          radius: size / 2,
          backgroundColor: GameTheme.primarySurfaceOf(isDark),
          child: Text(
            letter.isNotEmpty ? letter[0].toUpperCase() : 'P',
            style: TextStyle(
              fontFamily: GameTextStyles.displayFamily,
              fontSize: size * 0.42,
              fontWeight: FontWeight.w700,
              color: GameTheme.primaryOf(isDark),
            ),
          ),
        );
    }
  }

  void _navigateToEditProfile() {
    FeedbackService.lightTap();
    Navigator.push(
      context,
      GameTheme.smoothRoute(const EditProfileScreen()),
    );
  }

  void _showEditProfileSheet(UserProfile profile, Pet pet) {
    _navigateToEditProfile();
  }

  void _handleSignOut() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: GameTheme.surfaceOf(isDark),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(GameRadius.xl),
        ),
        title: const Text(
          'Sign Out',
          style: TextStyle(
            fontFamily: GameTextStyles.displayFamily,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: const Text(
          'Are you sure you want to sign out? Your saved data remains safe.',
          style: TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 13.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: GameTheme.accentRuby,
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            onPressed: () async {
              await ref.read(authProvider.notifier).signOut();
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  GameTheme.smoothRoute(const AuthPage(isInitialAuth: true)),
                  (_) => false,
                );
              }
            },
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final pet = ref.watch(petProvider);
    final habits = ref.watch(habitsProvider);
    final authState = ref.watch(authProvider);
    final themeMode = ref.watch(themeModeProvider);
    final isDarkMode = themeMode == ThemeMode.dark;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final tp = GameTheme.textPrimaryOf(isDark);
    final ts = GameTheme.textSecondaryOf(isDark);
    final tm = GameTheme.textMutedOf(isDark);
    final primaryCol = GameTheme.primaryOf(isDark);
    final onPrimaryCol = GameTheme.onPrimaryOf(isDark);
    final isGuest = authState.user == null || authState.user!.isGuest;

    final maxStreak = habits.fold<int>(
      0,
      (prev, h) => h.currentStreak > prev ? h.currentStreak : prev,
    );

    final today = DateTime.now();
    final activeHabits = habits.where((h) => !h.isArchived).toList();
    final completedCount =
        activeHabits.where((h) => h.isCompletedOnDate(today)).length;
    final completionRate = activeHabits.isNotEmpty
        ? ((completedCount / activeHabits.length) * 100).round()
        : 0;

    return Scaffold(
      backgroundColor: GameTheme.canvasOf(isDark),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header Title ──────────────────────────────────────────
              Text(
                'Profile',
                style: TextStyle(
                  fontFamily: GameTextStyles.displayFamily,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                  color: tp,
                ),
              ),

              const SizedBox(height: 18),

              // ── Compact Profile Header ─────────────────────────────────
              _buildCompactProfileHeader(
                profile: profile,
                pet: pet,
                maxStreak: maxStreak,
                isGuest: isGuest,
                email: authState.user?.email,
                tp: tp,
                ts: ts,
                tm: tm,
                isDark: isDark,
              ),

              const SizedBox(height: 12),

              // ── 4-Stat Summary Tactile Row ─────────────────────────────
              _buildStatSummaryRow(
                maxStreak: maxStreak,
                totalXp: profile.totalLifetimeXp,
                petLevel: pet.level,
                petName: pet.name,
                completionRate: completionRate,
                isDark: isDark,
                tp: tp,
                ts: ts,
              ),

              if (isGuest) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: GameTheme.primarySurfaceOf(isDark),
                    borderRadius: BorderRadius.circular(GameRadius.lg),
                    border: Border.all(
                      color: primaryCol.withValues(alpha: 0.35),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: primaryCol.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.cloud_upload_outlined,
                          color: primaryCol,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Guest Account',
                              style: TextStyle(
                                fontFamily: GameTextStyles.displayFamily,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: tp,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Sign in to sync your habits, pets, and streaks.',
                              style: TextStyle(
                                fontFamily: GameTextStyles.bodyFamily,
                                fontSize: 11.5,
                                color: ts,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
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
                            borderRadius: BorderRadius.circular(GameRadius.md),
                          ),
                        ),
                        child: const Text(
                          'Sign In',
                          style: TextStyle(
                            fontFamily: GameTextStyles.bodyFamily,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // ── 1. PREFERENCES ─────────────────────────────────────────
              _buildSectionHeader('PREFERENCES', tm),
              const SizedBox(height: 8),
              _buildInsetContainer(
                isDark: isDark,
                children: [
                  _buildCleanTile(
                    title: 'Dark Mode',
                    tp: tp,
                    trailing: Switch.adaptive(
                      value: isDarkMode,
                      activeTrackColor: primaryCol,
                      onChanged: (v) =>
                          ref.read(themeModeProvider.notifier).setTheme(v),
                    ),
                  ),
                  _buildHairlineDivider(isDark),
                  _buildCleanTile(
                    title: 'Daily Reminder',
                    subtitle: _dailyReminders ? _reminderTime : 'Off',
                    tp: tp,
                    ts: ts,
                    onTap: _dailyReminders ? _pickReminderTime : null,
                    trailing: Switch.adaptive(
                      value: _dailyReminders,
                      activeTrackColor: primaryCol,
                      onChanged: (v) {
                        setState(() => _dailyReminders = v);
                        ref.read(storageServiceProvider).saveDailyReminders(v);
                        if (v) NotificationService.requestPermission();
                        _refreshReminder();
                        FeedbackService.lightTap();
                      },
                    ),
                  ),
                  _buildHairlineDivider(isDark),
                  _buildCleanTile(
                    title: 'Sound & Haptics',
                    tp: tp,
                    trailing: Switch.adaptive(
                      value: _hapticFeedback,
                      activeTrackColor: primaryCol,
                      onChanged: (v) {
                        setState(() {
                          _hapticFeedback = v;
                          _soundFx = v;
                        });
                        ref.read(storageServiceProvider).saveHapticFeedback(v);
                        ref.read(storageServiceProvider).saveSoundFx(v);
                        FeedbackService.isHapticsEnabled = v;
                        FeedbackService.isAudioEnabled = v;
                        if (v) FeedbackService.lightTap();
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // ── 2. COMPANION ───────────────────────────────────────────
              _buildSectionHeader('COMPANION', tm),
              const SizedBox(height: 8),
              _buildInsetContainer(
                isDark: isDark,
                children: [
                  _buildCleanTile(
                    title: 'Companion Sanctuary',
                    subtitle:
                        '${pet.name} (${pet.stageTitle}, Level ${pet.level})',
                    tp: tp,
                    ts: ts,
                    onTap: () {
                      FeedbackService.lightTap();
                      Navigator.push(
                        context,
                        GameTheme.smoothRoute(const PetGardenScreen()),
                      );
                    },
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: tm,
                    ),
                  ),
                  _buildHairlineDivider(isDark),
                  _buildCleanTile(
                    title: 'App Sanctuary Guide',
                    subtitle: 'Learn how rituals grow your companion',
                    tp: tp,
                    ts: ts,
                    onTap: () {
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
                                    color:
                                        isDark ? Colors.white24 : Colors.black12,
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
                                      borderRadius: BorderRadius.circular(
                                        GameRadius.pill,
                                      ),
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
                    },
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: tm,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // ── 3. ACCOUNT & DATA ──────────────────────────────────────
              _buildSectionHeader('ACCOUNT & DATA', tm),
              const SizedBox(height: 8),
              _buildInsetContainer(
                isDark: isDark,
                children: [
                  _buildCleanTile(
                    title: 'Account & Security',
                    subtitle: isGuest
                        ? 'Manage profile, sign in, or import backup'
                        : 'Password, security verification & account settings',
                    tp: tp,
                    ts: ts,
                    onTap: () {
                      FeedbackService.lightTap();
                      Navigator.push(
                        context,
                        GameTheme.smoothRoute(const AccountDetailsScreen()),
                      );
                    },
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: tm,
                    ),
                  ),
                  _buildHairlineDivider(isDark),
                  _buildCleanTile(
                    title: 'Export Backup',
                    subtitle: 'Copy your habit archive (JSON) to clipboard',
                    tp: tp,
                    ts: ts,
                    onTap: _handleExportData,
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: tm,
                    ),
                  ),
                  _buildHairlineDivider(isDark),
                  _buildCleanTile(
                    title: 'Cloud Sync',
                    subtitle:
                        isGuest ? 'Sign in to sync' : 'Sync latest routine logs',
                    tp: tp,
                    ts: ts,
                    onTap: isGuest
                        ? () => Navigator.push(
                              context,
                              GameTheme.smoothRoute(
                                const AuthPage(isInitialAuth: false),
                              ),
                            )
                        : _handleCloudBackup,
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: tm,
                    ),
                  ),
                  _buildHairlineDivider(isDark),
                  _buildCleanTile(
                    title: 'Reset Local Data',
                    subtitle: 'Restore default sample habits & companion',
                    tp: tp,
                    ts: ts,
                    onTap: _handleResetData,
                    trailing: Icon(
                      Icons.refresh_rounded,
                      size: 20,
                      color: tm,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // ── 4. SUPPORT & LEGAL ─────────────────────────────────────
              _buildSectionHeader('SUPPORT & LEGAL', tm),
              const SizedBox(height: 8),
              _buildInsetContainer(
                isDark: isDark,
                children: [
                  _buildCleanTile(
                    title: 'Contact & Support',
                    subtitle: 'Report an issue or share feedback',
                    tp: tp,
                    ts: ts,
                    onTap: () {
                      FeedbackService.lightTap();
                      Navigator.push(
                        context,
                        GameTheme.smoothRoute(const ContactPage()),
                      );
                    },
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: tm,
                    ),
                  ),
                  _buildHairlineDivider(isDark),
                  _buildCleanTile(
                    title: 'Privacy Policy',
                    subtitle: 'How your data is protected',
                    tp: tp,
                    ts: ts,
                    onTap: () => Navigator.push(
                      context,
                      GameTheme.smoothRoute(const PrivacyPolicyPage()),
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: tm,
                    ),
                  ),
                  _buildHairlineDivider(isDark),
                  _buildCleanTile(
                    title: 'Terms of Service',
                    subtitle: 'Sanctuary guidelines and terms',
                    tp: tp,
                    ts: ts,
                    onTap: () => Navigator.push(
                      context,
                      GameTheme.smoothRoute(const TermsOfServicePage()),
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: tm,
                    ),
                  ),
                  _buildHairlineDivider(isDark),
                  _buildCleanTile(
                    title: 'Version',
                    subtitle: '1.2.0 (Build 24)',
                    tp: tp,
                    ts: ts,
                  ),
                ],
              ),

              if (!isGuest) ...[
                const SizedBox(height: 28),
                Center(
                  child: TextButton(
                    onPressed: _handleSignOut,
                    child: const Text(
                      'Sign Out',
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: GameTheme.accentRuby,
                      ),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 40),
            ],
          ),
        ),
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
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: tm,
        ),
      ),
    );
  }

  Widget _buildCompactProfileHeader({
    required UserProfile profile,
    required Pet pet,
    required int maxStreak,
    required bool isGuest,
    required String? email,
    required Color tp,
    required Color ts,
    required Color tm,
    required bool isDark,
  }) {
    final primaryCol = GameTheme.primaryOf(isDark);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: GameTheme.surfaceElevatedOf(isDark),
        borderRadius: BorderRadius.circular(GameRadius.lg),
        border: Border.all(
          color: GameTheme.borderOf(isDark),
          width: 1.0,
        ),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => _showEditProfileSheet(profile, pet),
            behavior: HitTestBehavior.opaque,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                _buildProfileAvatar(profile, isDark, size: 52),
                Positioned(
                  bottom: -2,
                  right: -2,
                  child: Container(
                    padding: const EdgeInsets.all(3.5),
                    decoration: BoxDecoration(
                      color: primaryCol,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: GameTheme.surfaceOf(isDark),
                        width: 1.5,
                      ),
                    ),
                    child: Icon(
                      Icons.edit_rounded,
                      size: 9.5,
                      color: GameTheme.onPrimaryOf(isDark),
                    ),
                  ),
                ),
              ],
            ),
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
                        profile.effectiveDisplayName,
                        style: TextStyle(
                          fontFamily: GameTextStyles.displayFamily,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: tp,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 24,
                        minHeight: 24,
                      ),
                      color: ts,
                      tooltip: 'Edit Profile',
                      onPressed: () => _showEditProfileSheet(profile, pet),
                    ),
                  ],
                ),
                Text(
                  '${profile.effectiveHandle} · ${profile.woodlandTitle}',
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: ts,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                if (!isGuest && email != null) ...[
                  Row(
                    children: [
                      Icon(
                        Icons.verified_rounded,
                        size: 13,
                        color: primaryCol,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          email,
                          style: TextStyle(
                            fontFamily: GameTextStyles.monoFamily,
                            fontSize: 12,
                            color: ts,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                ],
                Text(
                  '$maxStreak Days Streak · Level ${pet.level} ${pet.name}',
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
    );
  }

  Widget _buildStatSummaryRow({
    required int maxStreak,
    required int totalXp,
    required int petLevel,
    required String petName,
    required int completionRate,
    required bool isDark,
    required Color tp,
    required Color ts,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: GameTheme.surfaceElevatedOf(isDark),
        borderRadius: BorderRadius.circular(GameRadius.lg),
        border: Border.all(
          color: GameTheme.borderOf(isDark),
          width: 1.0,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildStatItem(
              icon: Icons.local_fire_department_rounded,
              iconColor: GameTheme.amberText(isDark),
              value: '${maxStreak}d',
              label: 'Streak',
              badgeBg: GameTheme.amberFill(isDark),
              badgeBorder: GameTheme.amberBorder(isDark),
              tp: tp,
              ts: ts,
            ),
          ),
          _buildStatDivider(isDark),
          Expanded(
            child: _buildStatItem(
              icon: Icons.bolt_rounded,
              iconColor: GameTheme.amberText(isDark),
              value: '$totalXp',
              label: 'Total XP',
              badgeBg: GameTheme.amberFill(isDark),
              badgeBorder: GameTheme.amberBorder(isDark),
              tp: tp,
              ts: ts,
            ),
          ),
          _buildStatDivider(isDark),
          Expanded(
            child: _buildStatItem(
              icon: Icons.pets_rounded,
              iconColor: GameTheme.primaryOf(isDark),
              value: 'Lv. $petLevel',
              label: petName,
              badgeBg: GameTheme.selectedCardFill(isDark),
              badgeBorder: GameTheme.selectedCardBorder(isDark),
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
              label: 'Done',
              badgeBg: GameTheme.completedRowFill(isDark),
              badgeBorder: GameTheme.completedRowBorder(isDark),
              tp: tp,
              ts: ts,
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
    required Color badgeBg,
    required Color badgeBorder,
    required Color tp,
    required Color ts,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: badgeBg,
            borderRadius: BorderRadius.circular(GameRadius.sm),
            border: Border.all(
              color: badgeBorder.withValues(alpha: 0.6),
              width: 1,
            ),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 19,
            color: iconColor,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: TextStyle(
            fontFamily: GameTextStyles.displayFamily,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: tp,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 1),
        Text(
          label,
          style: TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 10.5,
            fontWeight: FontWeight.w500,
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
      height: 36,
      width: 1,
      color: GameTheme.borderOf(isDark),
      margin: const EdgeInsets.symmetric(horizontal: 2),
    );
  }

  Widget _buildInsetContainer({
    required bool isDark,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: GameTheme.surfaceElevatedOf(isDark),
        borderRadius: BorderRadius.circular(GameRadius.lg),
        border: Border.all(
          color: GameTheme.borderOf(isDark),
          width: 1.0,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _buildHairlineDivider(bool isDark) {
    return Divider(
      height: 1,
      thickness: 0.5,
      color: GameTheme.borderOf(isDark),
      indent: 16,
      endIndent: 0,
    );
  }

  Widget _buildCleanTile({
    required String title,
    String? subtitle,
    required Color tp,
    Color? ts,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: tp,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontFamily: GameTextStyles.bodyFamily,
                          fontSize: 12.5,
                          color: ts ?? const Color(0xFF666B67),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
        ),
      ),
    );
  }
}
