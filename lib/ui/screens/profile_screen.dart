import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/game_theme.dart';
import '../../models/habit.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_provider.dart';
import '../widgets/pet_canvas.dart';
import '../widgets/app_page_route.dart';
import 'account_details_screen.dart';
import 'auth_page.dart';
import 'onboarding_flow_screen.dart';
import '../../services/feedback_service.dart';
import 'pet_sanctuary_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});
  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  void _openAuth() {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    Navigator.push(context, AppPageRoute(page: const AuthPage()));
  }

  Future<void> _pickReminderTime() async {
    final storage = ref.read(storageServiceProvider);
    final parts = storage.loadDailyReminderTime().split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 20,
      minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
    );
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked != null) {
      final t =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      await storage.saveDailyReminderTime(t);
      if (mounted) setState(() {});
    }
  }

  Future<void> _replayOnboarding() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Redo setup?'),
        content: const Text(
          'You\'ll pick a companion and starter habits again. What\'s on this device stays as it is.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      Navigator.push(context, AppPageRoute(page: const OnboardingFlowScreen()));
    }
  }

  Future<void> _exportData() async {
    final storage = ref.read(storageServiceProvider);
    final data = {
      'habits': storage.loadHabits().map((h) => h.toJson()).toList(),
      'pet': storage.loadPet().toJson(),
      'profile': storage.loadProfile().toJson(),
    };
    final text = const JsonEncoder.withIndent('  ').convert(data);
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: Duration(milliseconds: 2200),
          content: Text('Copied to clipboard'),
        ),
      );
    }
  }

  Future<void> _resetData() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset this device?'),
        content: const Text(
          'This clears habits, progress, and settings on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Reset',
              style: TextStyle(color: GameTheme.accentRuby),
            ),
          ),
        ],
      ),
    );
    if (ok == true) {
      final storage = ref.read(storageServiceProvider);
      await storage.resetAllData();
      await storage.saveHasSelectedStarterPet(false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        AppPageRoute(page: const OnboardingFlowScreen()),
        (r) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark
        ? GameTheme.darkTextPrimary
        : GameTheme.lightTextPrimary;
    final textSecondary = isDark
        ? GameTheme.darkTextSecondary
        : GameTheme.lightTextSecondary;
    final surface = isDark
        ? GameTheme.darkSurfaceCard
        : GameTheme.lightSurfaceCard;
    final border = isDark
        ? GameTheme.darkSurfaceBorder
        : GameTheme.lightSurfaceBorder;
    final accent = isDark ? GameTheme.primary : GameTheme.lightPrimary;

    final pet = ref.watch(petProvider);
    final habits = ref
        .watch(habitsProvider)
        .where((h) => !h.isArchived)
        .toList();
    final daily = habits
        .where((h) => h.frequency == HabitFrequency.daily)
        .toList();
    final doneToday = daily.where((h) => h.isCompletedToday).length;
    final completionRate = daily.isEmpty
        ? 0
        : ((doneToday / daily.length) * 100).round();
    final streak = habits.fold<int>(
      0,
      (p, h) => h.currentStreak > p ? h.currentStreak : p,
    );

    final storage = ref.watch(storageServiceProvider);
    final themeMode = ref.watch(themeModeProvider);
    final auth = ref.watch(authProvider);
    final profile = ref.watch(profileProvider);

    final name = auth.isGuest
        ? profile.username
        : (auth.user?.displayName ?? profile.username);
    final reminderOn = storage.loadDailyReminders();
    final reminderTime = storage.loadDailyReminderTime();
    final feedbackOn = storage.loadSoundFx() || storage.loadHapticFeedback();
    final startOfWeek = storage.loadStartOfWeek();
    final streakFreeze = storage.loadStreakFreeze();

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Text(
              'Profile',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 12),

            // Hero profile & companion banner
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      PetFaceAvatar(species: pet.species, size: 64),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? GameTheme.darkSurfaceElevated
                                    : GameTheme.lightSurfaceElevated,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                auth.isGuest
                                    ? 'Guest account'
                                    : (auth.user?.email ?? 'Signed in'),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          ScaffoldMessenger.of(context).removeCurrentSnackBar();
                          Navigator.push(
                            context,
                            AppPageRoute(page: const AccountDetailsScreen()),
                          );
                        },
                        child: const Text('Edit'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? GameTheme.darkSurfaceElevated
                          : GameTheme.lightSurfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${pet.name} · Lv ${pet.level} ${pet.petStage.title} · ${pet.currentXp} / ${pet.requiredXpForNextLevel} XP',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: textPrimary,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () {
                                ScaffoldMessenger.of(context)
                                    .removeCurrentSnackBar();
                                Navigator.push(
                                  context,
                                  AppPageRoute(
                                    page: const PetSanctuaryScreen(),
                                  ),
                                );
                              },
                              child: Text(
                                'Sanctuary',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: accent,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: pet.progressToNextLevel.clamp(0.0, 1.0),
                            minHeight: 8,
                            backgroundColor: border,
                            color: accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),
            // 2x2 stats
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.55,
              children: [
                _statCard(
                  'Current streak',
                  '$streak day${streak == 1 ? '' : 's'}',
                  surface,
                  border,
                  textPrimary,
                  textSecondary,
                ),
                _statCard(
                  'Total XP',
                  '${pet.totalXpFed}',
                  surface,
                  border,
                  textPrimary,
                  textSecondary,
                ),
                _statCard(
                  'Active habits',
                  '${habits.length}',
                  surface,
                  border,
                  textPrimary,
                  textSecondary,
                ),
                _statCard(
                  'Done today',
                  '$completionRate%',
                  surface,
                  border,
                  textPrimary,
                  textSecondary,
                ),
              ],
            ),

            const SizedBox(height: 18),
            _section('Settings', textSecondary),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: border),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.brightness_6_outlined,
                              color: textPrimary,
                              size: 22,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Appearance',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SegmentedButton<ThemeMode>(
                          segments: const [
                            ButtonSegment(
                              value: ThemeMode.system,
                              label: Text('System'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.light,
                              label: Text('Light'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              label: Text('Dark'),
                            ),
                          ],
                          selected: {themeMode},
                          onSelectionChanged: (s) => ref
                              .read(themeModeProvider.notifier)
                              .setThemeMode(s.first),
                          showSelectedIcon: false,
                        ),
                      ],
                    ),
                  ),
                  Divider(color: border, height: 1),
                  _tile(
                    icon: Icons.notifications_none_rounded,
                    title: 'Daily reminder',
                    subtitle: reminderOn ? 'Every day at $reminderTime' : 'Off',
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                    onTap: _pickReminderTime,
                    trailing: Switch(
                      value: reminderOn,
                      onChanged: (v) async {
                        await storage.saveDailyReminders(v);
                        setState(() {});
                      },
                    ),
                  ),
                  Divider(color: border, height: 1, indent: 52),
                  _tile(
                    icon: Icons.tune_rounded,
                    title: 'Sound & haptics',
                    subtitle: feedbackOn ? 'On' : 'Off',
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                    trailing: Switch(
                      value: feedbackOn,
                      onChanged: (v) async {
                        await storage.saveSoundFx(v);
                        await storage.saveHapticFeedback(v);
                        FeedbackService.isAudioEnabled = v;
                        FeedbackService.isHapticsEnabled = v;
                        setState(() {});
                      },
                    ),
                  ),
                  Divider(color: border, height: 1, indent: 52),
                  _tile(
                    icon: Icons.calendar_view_week_outlined,
                    title: 'Start of week',
                    subtitle: startOfWeek == DateTime.sunday
                        ? 'Sunday'
                        : 'Monday',
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                    onTap: () async {
                      final v = await showModalBottomSheet<int>(
                        context: context,
                        builder: (ctx) => SafeArea(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ListTile(
                                title: const Text('Monday'),
                                trailing: startOfWeek == DateTime.monday
                                    ? Icon(Icons.check, color: accent)
                                    : null,
                                onTap: () =>
                                    Navigator.pop(ctx, DateTime.monday),
                              ),
                              ListTile(
                                title: const Text('Sunday'),
                                trailing: startOfWeek == DateTime.sunday
                                    ? Icon(Icons.check, color: accent)
                                    : null,
                                onTap: () =>
                                    Navigator.pop(ctx, DateTime.sunday),
                              ),
                            ],
                          ),
                        ),
                      );
                      if (v != null) {
                        await storage.saveStartOfWeek(v);
                        if (mounted) setState(() {});
                      }
                    },
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: textSecondary,
                    ),
                  ),
                  Divider(color: border, height: 1, indent: 52),
                  _tile(
                    icon: Icons.beach_access_outlined,
                    title: 'Vacation mode',
                    subtitle: streakFreeze ? 'On' : 'Off',
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                    trailing: Switch(
                      value: streakFreeze,
                      onChanged: (v) async {
                        await storage.saveStreakFreeze(v);
                        setState(() {});
                      },
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),
            _section('Help & account', textSecondary),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: border),
              ),
              child: Column(
                children: [
                  if (auth.isGuest)
                    _tile(
                      icon: Icons.person_outline_rounded,
                      title: 'Sign in',
                      subtitle: 'Back up and sync across devices',
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                      onTap: _openAuth,
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: textSecondary,
                      ),
                    )
                  else
                    _tile(
                      icon: Icons.cloud_done_outlined,
                      title: 'Account synced',
                      subtitle: auth.user?.email ?? 'Signed in',
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                    ),
                  Divider(color: border, height: 1, indent: 52),
                  _tile(
                    icon: Icons.help_outline_rounded,
                    title: 'Show tutorial again',
                    subtitle: 'Quick tour on Home',
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                    onTap: () async {
                      await storage.saveHomeTutorialSeen(false);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).removeCurrentSnackBar();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          behavior: SnackBarBehavior.floating,
                          duration: Duration(milliseconds: 2200),
                          content: Text('You\'ll see it on Home'),
                        ),
                      );
                      // switch to home by popping to root/main if possible
                      Navigator.of(context).popUntil((r) => r.isFirst);
                    },
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: textSecondary,
                    ),
                  ),
                  Divider(color: border, height: 1, indent: 52),
                  _tile(
                    icon: Icons.replay_rounded,
                    title: 'Redo setup',
                    subtitle: 'Pick your companion again',
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                    onTap: _replayOnboarding,
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: textSecondary,
                    ),
                  ),
                  Divider(color: border, height: 1, indent: 52),
                  _tile(
                    icon: Icons.ios_share_outlined,
                    title: 'Export data',
                    subtitle: 'Copy a snapshot to clipboard',
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                    onTap: _exportData,
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: textSecondary,
                    ),
                  ),
                  Divider(color: border, height: 1, indent: 52),
                  _tile(
                    icon: Icons.delete_outline_rounded,
                    title: 'Reset this device',
                    subtitle: 'Clear habits and progress',
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                    onTap: _resetData,
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),
            Center(
              child: Text(
                'Version 1.0.0',
                style: TextStyle(fontSize: 12, color: textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(String t, Color c) => Text(
    t,
    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c),
  );

  Widget _statCard(
    String title,
    String value,
    Color surface,
    Color border,
    Color textPrimary,
    Color textSecondary,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile({
    required IconData icon,
    required String title,
    String? subtitle,
    required Color textPrimary,
    required Color textSecondary,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: textPrimary, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: textPrimary,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 12, color: textSecondary),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) trailing,
          ],
        ),
      ),
    );
  }
}
