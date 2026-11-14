import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/game_theme.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_provider.dart';
import '../widgets/pet_canvas.dart';
import '../widgets/app_page_route.dart';
import 'account_details_screen.dart';
import 'auth_page.dart';
import 'onboarding_flow_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});
  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  void _openAuth() => Navigator.push(context, AppPageRoute(page: const AuthPage()));

  Future<void> _pickReminderTime() async {
    final storage = ref.read(storageServiceProvider);
    final parts = storage.loadDailyReminderTime().split(':');
    final initial = TimeOfDay(hour: int.tryParse(parts[0]) ?? 20, minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0);
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (ctx, child) => MediaQuery(data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (picked != null) {
      final t = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      await storage.saveDailyReminderTime(t);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary;
    final textSecondary = isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary;
    final surface = isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard;
    final border = isDark ? GameTheme.darkSurfaceBorder : GameTheme.lightSurfaceBorder;
    final accent = isDark ? GameTheme.primary : GameTheme.lightPrimary;

    final pet = ref.watch(petProvider);
    final storage = ref.watch(storageServiceProvider);
    final themeMode = ref.watch(themeModeProvider);
    final auth = ref.watch(authProvider);
    final profile = ref.watch(profileProvider);

    final name = auth.isGuest ? profile.username : (auth.user?.displayName ?? profile.username);
    final reminderOn = storage.loadDailyReminders();
    final reminderTime = storage.loadDailyReminderTime();
    final feedbackOn = storage.loadSoundFx() || storage.loadHapticFeedback();

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Text('Profile', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.5, color: textPrimary)),
            const SizedBox(height: 12),

            // Compact identity card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: border)),
              child: Row(
                children: [
                  PetFaceAvatar(species: pet.species, size: 56),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(name, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: textPrimary)),
                      const SizedBox(height: 2),
                      Text('${pet.name} · Lv ${pet.level} ${pet.petStage.title}', style: TextStyle(fontSize: 13, color: textSecondary)),
                      const SizedBox(height: 2),
                      Text(auth.isGuest ? 'Guest account' : (auth.user?.email ?? 'Signed in'), style: TextStyle(fontSize: 12, color: textSecondary)),
                    ]),
                  ),
                  IconButton(
                    onPressed: () => Navigator.push(context, AppPageRoute(page: const AccountDetailsScreen())),
                    icon: Icon(Icons.chevron_right_rounded, color: textSecondary),
                    tooltip: 'Account details',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),
            Text('Preferences', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textSecondary)),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: border)),
              child: Column(children: [
                _tile(
                  icon: Icons.dark_mode_outlined,
                  title: 'Dark mode',
                  subtitle: themeMode == ThemeMode.dark ? 'On' : 'Off',
                  textPrimary: textPrimary, textSecondary: textSecondary, accent: accent,
                  trailing: Switch(value: themeMode == ThemeMode.dark, onChanged: (v) => ref.read(themeModeProvider.notifier).setTheme(v)),
                ),
                Divider(color: border, height: 1, indent: 52),
                _tile(
                  icon: Icons.notifications_none_rounded,
                  title: 'Daily reminder',
                  subtitle: reminderOn ? 'Every day at $reminderTime' : 'Off',
                  textPrimary: textPrimary, textSecondary: textSecondary, accent: accent,
                  onTap: _pickReminderTime,
                  trailing: Switch(value: reminderOn, onChanged: (v) async { await storage.saveDailyReminders(v); setState(() {}); }),
                ),
                Divider(color: border, height: 1, indent: 52),
                _tile(
                  icon: Icons.tune_rounded,
                  title: 'Sound and haptics',
                  subtitle: feedbackOn ? 'On' : 'Off',
                  textPrimary: textPrimary, textSecondary: textSecondary, accent: accent,
                  trailing: Switch(value: feedbackOn, onChanged: (v) async { await storage.saveSoundFx(v); await storage.saveHapticFeedback(v); setState(() {}); }),
                ),
              ]),
            ),

            const SizedBox(height: 18),
            Text('Account', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textSecondary)),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: border)),
              child: Column(children: [
                if (auth.isGuest)
                  _tile(
                    icon: Icons.person_outline_rounded,
                    title: 'Sign in or create account',
                    subtitle: 'Sync progress across devices',
                    textPrimary: textPrimary, textSecondary: textSecondary, accent: accent,
                    onTap: _openAuth,
                    trailing: Icon(Icons.chevron_right_rounded, color: textSecondary),
                  )
                else
                  _tile(
                    icon: Icons.cloud_done_outlined,
                    title: 'Account synced',
                    subtitle: auth.user?.email ?? 'Signed in',
                    textPrimary: textPrimary, textSecondary: textSecondary, accent: accent,
                  ),
                Divider(color: border, height: 1, indent: 52),
                _tile(
                  icon: Icons.replay_rounded,
                  title: 'Replay onboarding',
                  subtitle: 'Choose companion and starter habits again',
                  textPrimary: textPrimary, textSecondary: textSecondary, accent: accent,
                  onTap: () async {
                    await ref.read(storageServiceProvider).saveHasSelectedStarterPet(false);
                    if (context.mounted) Navigator.push(context, AppPageRoute(page: const OnboardingFlowScreen()));
                  },
                  trailing: Icon(Icons.chevron_right_rounded, color: textSecondary),
                ),
              ]),
            ),

            const SizedBox(height: 18),
            Center(child: Text('Version 1.0.0', style: TextStyle(fontSize: 12, color: textSecondary))),
          ],
        ),
      ),
    );
  }

  Widget _tile({
    required IconData icon,
    required String title,
    String? subtitle,
    required Color textPrimary,
    required Color textSecondary,
    required Color accent,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          Icon(icon, color: textPrimary, size: 22),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textPrimary)),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(subtitle, style: TextStyle(fontSize: 12, color: onTap != null && trailing is Icon ? textSecondary : textSecondary)),
            ],
          ])),
          if (trailing != null) trailing,
        ]),
      ),
    );
  }
}
