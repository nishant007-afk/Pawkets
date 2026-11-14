import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/game_theme.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_provider.dart';
import '../../models/habit.dart';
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
    final habits = ref.watch(habitsProvider).where((h) => !h.isArchived).toList();
    final daily = habits.where((h) => h.frequency == HabitFrequency.daily).toList();
    final doneToday = daily.where((h) => h.isCompletedToday).length;
    final streak = habits.fold<int>(0, (p, h) => h.currentStreak > p ? h.currentStreak : p);
    final storage = ref.watch(storageServiceProvider);
    final themeMode = ref.watch(themeModeProvider);
    final auth = ref.watch(authProvider);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Text('Profile', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.5, color: textPrimary)),
            const SizedBox(height: 12),
            // Hero profile & companion card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: border)),
              child: Column(children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  PetFaceAvatar(species: pet.species, size: 64),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(auth.isGuest ? 'Pathfinder' : (auth.user?.displayName ?? ref.watch(profileProvider).username), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: textPrimary))),
                      OutlinedButton(
                        onPressed: () => Navigator.push(context, AppPageRoute(page: const AccountDetailsScreen())),
                        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), minimumSize: const Size(0, 36)),
                        child: const Text('Edit Profile'),
                      ),
                    ]),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: isDark ? GameTheme.darkSurfaceElevated : GameTheme.lightSurfaceElevated, borderRadius: BorderRadius.circular(12)),
                      child: Text(auth.isGuest ? 'Guest' : 'Signed in', style: TextStyle(fontSize: 11, color: textSecondary, fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(height: 10),
                    Text('${pet.name} · ${pet.species.name} · Level ${pet.level}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: textPrimary)),
                    const SizedBox(height: 2),
                    Text('${pet.petStage.title} companion', style: TextStyle(fontSize: 12, color: textSecondary)),
                  ])),
                ]),
                const SizedBox(height: 12),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text('Progress to next level', style: TextStyle(fontSize: 12, color: textSecondary, fontWeight: FontWeight.w600))),
                    Text('${pet.currentXp} / ${pet.requiredXpForNextLevel} XP', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: accent)),
                  ]),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: pet.progressToNextLevel.clamp(0.0, 1.0),
                      minHeight: 8,
                      backgroundColor: border,
                      color: accent,
                    ),
                  ),
                ]),
              ]),
            ),
            const SizedBox(height: 12),
            // Compact 3-stat pill row
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: border)),
              child: Row(children: [
                _statPill(Icons.checklist_rounded, '${habits.length}', 'Habits', textPrimary, textSecondary),
                _vDivider(border),
                _statPill(Icons.local_fire_department_outlined, '$streak', 'Streak', textPrimary, textSecondary),
                _vDivider(border),
                _statPill(Icons.today_outlined, '$doneToday/${daily.length}', 'Today', textPrimary, textSecondary),
              ]),
            ),
            const SizedBox(height: 14),
            _sectionTitle('Preferences', textSecondary),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: border)),
              child: Column(children: [
                _switchRow(Icons.dark_mode_outlined, 'Dark mode', null, themeMode == ThemeMode.dark, textPrimary, textSecondary, (v){ ref.read(themeModeProvider.notifier).setTheme(v); }),
                Divider(color: border, height: 1),
                _switchRow(
                  Icons.notifications_none,
                  'Daily reminder',
                  'Every day at ${storage.loadDailyReminderTime()}',
                  storage.loadDailyReminders(),
                  textPrimary,
                  textSecondary,
                  (v) async { await storage.saveDailyReminders(v); setState((){}); },
                  onSubtitleTap: _pickReminderTime,
                ),
                Divider(color: border, height: 1),
                _switchRow(Icons.volume_up_outlined, 'Sound and haptics', 'Feedback on habit completion', storage.loadSoundFx() || storage.loadHapticFeedback(), textPrimary, textSecondary, (v) async { await storage.saveSoundFx(v); await storage.saveHapticFeedback(v); setState((){}); }),
              ]),
            ),
            const SizedBox(height: 14),
            _sectionTitle('Account', textSecondary),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: border)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (auth.isGuest) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: isDark ? GameTheme.darkSurfaceElevated : GameTheme.lightSurfaceElevated, borderRadius: BorderRadius.circular(12)),
                    child: Row(children: [
                      Icon(Icons.cloud_off_outlined, color: textSecondary),
                      const SizedBox(width: 10),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Local Guest Account', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: textPrimary)),
                        const SizedBox(height: 2),
                        Text('Progress saved on this device', style: TextStyle(fontSize: 12, color: textSecondary)),
                      ])),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton(
                      onPressed: _openAuth,
                      style: OutlinedButton.styleFrom(foregroundColor: accent, side: BorderSide(color: accent, width: 1.4)),
                      child: const Text('Sign in or Create Account'),
                    ),
                  ),
                ] else ...[
                  Row(children: [
                    Icon(Icons.cloud_done_outlined, color: accent),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Account synced', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: textPrimary)),
                      Text(auth.user?.email ?? 'Signed in', style: TextStyle(fontSize: 12, color: textSecondary)),
                    ])),
                  ]),
                ],
                const SizedBox(height: 12),
                Divider(color: border, height: 1),
                InkWell(
                  onTap: () async {
                    await ref.read(storageServiceProvider).saveHasSelectedStarterPet(false);
                    if (context.mounted) Navigator.push(context, AppPageRoute(page: const OnboardingFlowScreen()));
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Row(children: [
                      Icon(Icons.replay_rounded, color: textPrimary),
                      const SizedBox(width: 12),
                      Expanded(child: Text('Replay onboarding', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textPrimary))),
                    ]),
                  ),
                ),
                Divider(color: border, height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Row(children: [
                    Icon(Icons.info_outline, color: textPrimary),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Version', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textPrimary)),
                      Text('1.0.0', style: TextStyle(fontSize: 12, color: textSecondary)),
                    ])),
                  ]),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String t, Color c) => Text(t, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c));
  Widget _vDivider(Color border) => Container(width: 1, height: 28, color: border);
  Widget _statPill(IconData icon, String value, String label, Color textPrimary, Color textSecondary) => Expanded(
    child: Column(children: [
      Icon(icon, size: 16, color: textSecondary),
      const SizedBox(height: 4),
      Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: textPrimary)),
      Text(label, style: TextStyle(fontSize: 11, color: textSecondary)),
    ]),
  );

  Widget _switchRow(IconData icon, String title, String? subtitle, bool value, Color textPrimary, Color textSecondary, ValueChanged<bool> onChanged, {VoidCallback? onSubtitleTap}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(children:[
      Icon(icon, color: textPrimary),
      const SizedBox(width: 12),
      Expanded(child: InkWell(
        onTap: onSubtitleTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
          Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textPrimary)),
          if (subtitle!=null) Text(subtitle, style: TextStyle(fontSize: 12, color: onSubtitleTap != null ? (Theme.of(context).brightness==Brightness.dark ? GameTheme.primary : GameTheme.lightPrimary) : textSecondary, fontWeight: onSubtitleTap!=null ? FontWeight.w600 : FontWeight.w400)),
        ]),
      )),
      Switch(value: value, onChanged: onChanged),
    ]),
  );
}
