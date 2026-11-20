import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/game_constants.dart';
import '../../core/theme/game_theme.dart';
import '../../models/user_profile.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_provider.dart';
import '../../services/feedback_service.dart';
import '../../services/notification_service.dart';
import '../../services/streak_experiment_service.dart';
import 'account_details_screen.dart';
import 'auth_page.dart';
import 'contact_page.dart';
import 'privacy_policy_page.dart';
import 'terms_of_service_page.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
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
    await ref.read(storageServiceProvider).saveDailyReminderTime(fmt);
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
    final authState = ref.watch(authProvider);
    final themeMode = ref.watch(themeModeProvider);
    final isDarkMode = themeMode == ThemeMode.dark;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final tp = GameTheme.textPrimaryOf(isDark);
    final ts = GameTheme.textSecondaryOf(isDark);
    final tm = GameTheme.textMutedOf(isDark);
    final primaryCol = GameTheme.primaryOf(isDark);
    final isGuest = authState.user == null || authState.user!.isGuest;

    return Scaffold(
      backgroundColor: GameTheme.canvasOf(isDark),
      appBar: AppBar(
        backgroundColor: GameTheme.canvasOf(isDark),
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: tp),
          tooltip: 'Back',
          onPressed: () {
            FeedbackService.lightTap();
            Navigator.pop(context);
          },
        ),
        title: Text(
          'Settings',
          style: TextStyle(
            fontFamily: GameTextStyles.displayFamily,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: tp,
          ),
        ),
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── 1. Preferences ─────────────────────────────────────────
            _buildSectionHeader('Preferences', tm),
            const SizedBox(height: 8),
            _buildGroupedCard(
              isDark: isDark,
              children: [
                _buildCleanTile(
                  icon: Icons.dark_mode_outlined,
                  title: 'Dark mode',
                  subtitle: isDarkMode
                      ? 'Obsidian night theme'
                      : 'Botanical daylight theme',
                  tp: tp,
                  ts: ts,
                  trailing: Switch.adaptive(
                    value: isDarkMode,
                    activeTrackColor: primaryCol,
                    onChanged: (v) =>
                        ref.read(themeModeProvider.notifier).setTheme(v),
                  ),
                ),
                _buildHairlineDivider(isDark),
                _buildCleanTile(
                  icon: Icons.alarm_outlined,
                  title: 'Daily reminder',
                  subtitle: _dailyReminders ? _reminderTime : 'Off',
                  tp: tp,
                  ts: ts,
                  onTap: _dailyReminders ? _pickReminderTime : null,
                  trailing: Switch.adaptive(
                    value: _dailyReminders,
                    activeTrackColor: primaryCol,
                    onChanged: (v) async {
                      setState(() => _dailyReminders = v);
                      final st = ref.read(storageServiceProvider);
                      await st.saveDailyReminders(v);
                      StreakExperimentService.recordNotificationsOptedOut(
                        st.prefs,
                        !v,
                      );
                      if (v) await NotificationService.requestPermission();
                      _refreshReminder();
                      FeedbackService.lightTap();
                    },
                  ),
                ),
                _buildHairlineDivider(isDark),
                _buildCleanTile(
                  icon: Icons.notifications_none_rounded,
                  title: 'Test notification',
                  subtitle: 'Send an immediate test alert to this device',
                  tp: tp,
                  ts: ts,
                  onTap: () async {
                    FeedbackService.lightTap();
                    final sent = await NotificationService.showPushNotification(
                      id: 999001,
                      title: 'Pawkets Daily Reminder',
                      body: 'Your companions are ready! Rituals are waiting.',
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          behavior: SnackBarBehavior.floating,
                          content: Text(
                            sent
                                ? 'Test alert sent! Check your notification bar.'
                                : 'Notification permission blocked! Please allow Notifications in Settings.',
                          ),
                          duration: const Duration(seconds: 3),
                        ),
                      );
                    }
                  },
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: tm,
                  ),
                ),
                _buildHairlineDivider(isDark),
                _buildCleanTile(
                  icon: Icons.volume_up_outlined,
                  title: 'Sound & haptics',
                  subtitle: _hapticFeedback
                      ? 'Audio and tactile vibrations enabled'
                      : 'Quiet mode',
                  tp: tp,
                  ts: ts,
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

            // ── 2. Account & Data ──────────────────────────────────────
            _buildSectionHeader('Account & data', tm),
            const SizedBox(height: 8),
            _buildGroupedCard(
              isDark: isDark,
              children: [
                _buildCleanTile(
                  icon: Icons.shield_outlined,
                  title: 'Account & security',
                  subtitle: isGuest
                      ? 'Sign in or sync your account credentials'
                      : 'Password, security verification & credentials',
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
                  icon: Icons.file_download_outlined,
                  title: 'Export backup',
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
              ],
            ),

            const SizedBox(height: 24),

            // ── 3. Support & Legal ─────────────────────────────────────
            _buildSectionHeader('Support & legal', tm),
            const SizedBox(height: 8),
            _buildGroupedCard(
              isDark: isDark,
              children: [
                _buildCleanTile(
                  icon: Icons.mail_outline_rounded,
                  title: 'Contact & support',
                  subtitle: 'Feedback, bug reports, and assistance',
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
                  icon: Icons.privacy_tip_outlined,
                  title: 'Privacy policy',
                  subtitle: 'How your data is handled and protected',
                  tp: tp,
                  ts: ts,
                  onTap: () {
                    FeedbackService.lightTap();
                    Navigator.push(
                      context,
                      GameTheme.smoothRoute(const PrivacyPolicyPage()),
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
                  icon: Icons.description_outlined,
                  title: 'Terms of service',
                  subtitle: 'Rules, guidelines, and terms of use',
                  tp: tp,
                  ts: ts,
                  onTap: () {
                    FeedbackService.lightTap();
                    Navigator.push(
                      context,
                      GameTheme.smoothRoute(const TermsOfServicePage()),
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
                  icon: Icons.info_outline_rounded,
                  title: 'App version',
                  subtitle: '1.2.0 (Build 61)',
                  tp: tp,
                  ts: ts,
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: primaryCol.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(GameRadius.xs),
                    ),
                    child: Text(
                      'Latest',
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: primaryCol,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            if (!isGuest) ...[
              const SizedBox(height: 28),
              Center(
                child: OutlinedButton.icon(
                  onPressed: _handleSignOut,
                  icon: const Icon(
                    Icons.logout_rounded,
                    size: 16,
                    color: GameTheme.accentRuby,
                  ),
                  label: const Text(
                    'Sign out',
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: GameTheme.accentRuby,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                      color: GameTheme.accentRuby.withValues(alpha: 0.3),
                      width: 0.8,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(GameRadius.md),
                    ),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 32),
          ],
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
          color: tm,
        ),
      ),
    );
  }

  Widget _buildGroupedCard({
    required bool isDark,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: GameTheme.surfaceOf(isDark),
        borderRadius: BorderRadius.circular(GameRadius.lg),
        border: Border.all(color: GameTheme.borderOf(isDark), width: 0.8),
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
      indent: 50,
      endIndent: 0,
    );
  }

  Widget _buildCleanTile({
    required IconData icon,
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
              Icon(icon, size: 20, color: ts ?? tp.withValues(alpha: 0.6)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 14.5,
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
                          fontSize: 12,
                          color: ts,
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
