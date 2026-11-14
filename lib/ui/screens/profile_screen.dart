import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/game_theme.dart';
import '../../models/pet.dart';
import '../../models/user_profile.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_provider.dart';
import '../../services/backup_codec.dart';
import '../../services/feedback_service.dart';
import '../../services/notification_service.dart';
import '../widgets/pet_face_avatar.dart';
import '../widgets/rank_badge.dart';
import 'account_details_screen.dart';
import 'auth_page.dart';
import 'contact_page.dart';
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

  void _handleImportData() {
    final controller = TextEditingController();
    String? errorMsg;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final cardBg = isDark ? GameTheme.darkSurfaceCard : GameTheme.surface;
        final textPri = isDark
            ? GameTheme.darkTextPrimary
            : GameTheme.lightTextPrimary;
        final textSec = isDark
            ? GameTheme.darkTextSecondary
            : GameTheme.lightTextSecondary;

        return StatefulBuilder(
          builder: (dCtx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(GameRadius.xxl),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: textSec.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Restore Backup',
                      style: TextStyle(
                        fontFamily: GameTextStyles.displayFamily,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: textPri,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Paste your previously exported backup data below to restore your habits and companion progress.',
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 13,
                        color: textSec,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (errorMsg != null) ...[
                      Text(
                        errorMsg!,
                        style: const TextStyle(
                          color: GameTheme.accentRuby,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    TextField(
                      controller: controller,
                      maxLines: 5,
                      style: const TextStyle(
                        fontSize: 12,
                        fontFamily: GameTextStyles.monoFamily,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Paste backup JSON here...',
                        filled: true,
                        fillColor: isDark
                            ? GameTheme.darkSurfaceElevated
                            : GameTheme.surfaceRaised,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(GameRadius.lg),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: GameTheme.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  GameRadius.lg,
                                ),
                              ),
                              elevation: 0,
                            ),
                            onPressed: () {
                              final result = BackupCodec.parse(controller.text);
                              if (!result.isValid) {
                                setModalState(() => errorMsg = result.error);
                                return;
                              }

                              final storage = ref.read(storageServiceProvider);
                              if (result.habits != null) {
                                storage.saveHabits(result.habits!);
                                ref
                                    .read(habitsProvider.notifier)
                                    .reload(result.habits!);
                              }
                              if (result.pet != null) {
                                storage.savePet(result.pet!);
                                ref
                                    .read(petProvider.notifier)
                                    .reload(result.pet!);
                              }
                              if (result.profile != null) {
                                storage.saveProfile(result.profile!);
                                ref
                                    .read(profileProvider.notifier)
                                    .reload(result.profile!);
                              }

                              Navigator.pop(ctx);
                              FeedbackService.levelUp();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  behavior: SnackBarBehavior.floating,
                                  content: Text(
                                    'Backup restored successfully!',
                                  ),
                                ),
                              );
                            },
                            child: const Text(
                              'Restore Progress',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _handleSignOut() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? GameTheme.darkSurfaceCard : GameTheme.surface,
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
                  MaterialPageRoute(
                    builder: (_) => const AuthPage(isInitialAuth: true),
                  ),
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

    final tp = isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary;
    final ts = isDark
        ? GameTheme.darkTextSecondary
        : GameTheme.lightTextSecondary;
    final tm = isDark ? GameTheme.darkTextMuted : GameTheme.lightTextMuted;
    final isGuest = authState.user == null || authState.user!.isGuest;

    final maxStreak = habits.fold<int>(
      0,
      (prev, h) => h.currentStreak > prev ? h.currentStreak : prev,
    );

    return Scaffold(
      backgroundColor: isDark ? GameTheme.darkBackground : GameTheme.canvas,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header Title ──────────────────────────────────────────
              Text(
                'Settings & Profile',
                style: TextStyle(
                  fontFamily: GameTextStyles.displayFamily,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                  color: tp,
                ),
              ),

              const SizedBox(height: 20),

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

              const SizedBox(height: 28),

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
                      activeTrackColor: GameTheme.primary,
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
                      activeTrackColor: GameTheme.primary,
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
                      activeTrackColor: GameTheme.primary,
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

              // ── 2. ACCOUNT ─────────────────────────────────────────────
              _buildSectionHeader('ACCOUNT', tm),
              const SizedBox(height: 8),
              _buildInsetContainer(
                isDark: isDark,
                children: [
                  _buildCleanTile(
                    title: 'Email',
                    subtitle: isGuest ? 'Guest (Local Only)' : (authState.user?.email ?? 'Connected'),
                    tp: tp,
                    ts: ts,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AccountDetailsScreen(),
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 20, color: Color(0xFF9CA3AF)),
                  ),
                  _buildHairlineDivider(isDark),
                  _buildCleanTile(
                    title: 'Plan Tier',
                    subtitle: 'Supporter Edition',
                    tp: tp,
                    ts: ts,
                  ),
                  _buildHairlineDivider(isDark),
                  _buildCleanTile(
                    title: 'Manage Security',
                    subtitle: 'Password, backups and session',
                    tp: tp,
                    ts: ts,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AccountDetailsScreen(),
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 20, color: Color(0xFF9CA3AF)),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // ── 3. DATA & PRIVACY ──────────────────────────────────────
              _buildSectionHeader('DATA & PRIVACY', tm),
              const SizedBox(height: 8),
              _buildInsetContainer(
                isDark: isDark,
                children: [
                  _buildCleanTile(
                    title: 'Export Backup',
                    subtitle: 'Download your habit archive (JSON)',
                    tp: tp,
                    ts: ts,
                    onTap: _handleExportData,
                    trailing: const Icon(Icons.chevron_right_rounded, size: 20, color: Color(0xFF9CA3AF)),
                  ),
                  _buildHairlineDivider(isDark),
                  _buildCleanTile(
                    title: 'Cloud Sync',
                    subtitle: isGuest ? 'Sign in to sync' : 'Sync latest routine logs',
                    tp: tp,
                    ts: ts,
                    onTap: isGuest
                        ? () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const AuthPage(isInitialAuth: false),
                              ),
                            )
                        : _handleCloudBackup,
                    trailing: const Icon(Icons.chevron_right_rounded, size: 20, color: Color(0xFF9CA3AF)),
                  ),
                  _buildHairlineDivider(isDark),
                  _buildCleanTile(
                    title: 'Privacy Policy',
                    tp: tp,
                    ts: ts,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const PrivacyPolicyPage(),
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 20, color: Color(0xFF9CA3AF)),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // ── 4. ABOUT ───────────────────────────────────────────────
              _buildSectionHeader('ABOUT', tm),
              const SizedBox(height: 8),
              _buildInsetContainer(
                isDark: isDark,
                children: [
                  _buildCleanTile(
                    title: 'Terms of Service',
                    tp: tp,
                    ts: ts,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const TermsOfServicePage(),
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 20, color: Color(0xFF9CA3AF)),
                  ),
                  _buildHairlineDivider(isDark),
                  _buildCleanTile(
                    title: 'Contact & Support',
                    tp: tp,
                    ts: ts,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ContactPage(),
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 20, color: Color(0xFF9CA3AF)),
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
                const SizedBox(height: 32),
                Center(
                  child: TextButton(
                    onPressed: _handleSignOut,
                    child: const Text(
                      'Sign Out',
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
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
          fontSize: 13,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.04,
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: isDark ? GameTheme.darkSurfaceCard : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? GameTheme.darkSurfaceBorder : GameTheme.surfaceBorder,
          width: 0.8,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: GameTheme.primary.withValues(alpha: 0.15),
            child: Text(
              profile.username.isNotEmpty ? profile.username[0].toUpperCase() : 'P',
              style: TextStyle(
                fontFamily: GameTextStyles.displayFamily,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: isDark ? GameTheme.primaryLight : GameTheme.primaryDark,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.username,
                  style: TextStyle(
                    fontFamily: GameTextStyles.displayFamily,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: tp,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Joined Sept 2026 · $maxStreak Days Active',
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 13,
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

  Widget _buildInsetContainer({
    required bool isDark,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? GameTheme.darkSurfaceCard : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? GameTheme.darkSurfaceBorder : GameTheme.surfaceBorder,
          width: 0.8,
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
      color: isDark ? GameTheme.darkSurfaceBorder : GameTheme.surfaceBorder,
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
                        fontWeight: FontWeight.w500,
                        color: tp,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontFamily: GameTextStyles.bodyFamily,
                          fontSize: 13,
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
