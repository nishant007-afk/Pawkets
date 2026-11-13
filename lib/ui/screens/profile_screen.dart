import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/game_theme.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_provider.dart';
import '../../models/habit.dart';
import '../widgets/pet_canvas.dart';
import '../widgets/app_page_route.dart';
import 'account_details_screen.dart';
import 'tutorial_page.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});
  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary;
    final textSecondary = isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary;
    final surface = isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard;
    final border = isDark ? GameTheme.darkSurfaceBorder : GameTheme.lightSurfaceBorder;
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
            _card(isDark, surface, border, child: Column(children: [
              Row(children: [
                PetFaceAvatar(species: pet.species, size: 56),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(auth.isGuest ? 'Pathfinder' : auth.user?.displayName ?? ref.watch(profileProvider).username, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: textPrimary)),
                  const SizedBox(height: 4),
                  Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: isDark ? GameTheme.darkSurfaceElevated : GameTheme.lightSurfaceElevated, borderRadius: BorderRadius.circular(12)), child: Text(auth.isGuest ? 'Guest (local only)' : 'Signed in', style: TextStyle(fontSize: 11, color: textSecondary, fontWeight: FontWeight.w600))),
                ])),
                OutlinedButton(onPressed: ()=>Navigator.push(context, AppPageRoute(page: const AccountDetailsScreen())), child: const Text('Edit Profile')),
              ]),
              const SizedBox(height: 12),
              Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: isDark ? GameTheme.darkSurfaceElevated : GameTheme.lightSurfaceElevated, borderRadius: BorderRadius.circular(14)), child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(pet.name, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: textPrimary)), Text('${pet.species.name} · Level ${pet.level}', style: TextStyle(fontSize: 12, color: textSecondary))])),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text('${pet.totalXpFed} XP', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: isDark ? GameTheme.primary : GameTheme.lightPrimary)), Text('Total earned', style: TextStyle(fontSize: 11, color: textSecondary))]),
              ])),
            ])),
            const SizedBox(height: 14),
            _sectionTitle('Your progress', textSecondary),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: _statCard('${habits.length}', 'Habits', 'active routines', isDark, surface, border, textPrimary, textSecondary)),
              const SizedBox(width: 8),
              Expanded(child: _statCard('$streak', 'Streak', 'current days', isDark, surface, border, textPrimary, textSecondary)),
              const SizedBox(width: 8),
              Expanded(child: _statCard('$doneToday', 'Today', 'of ${daily.length} done', isDark, surface, border, textPrimary, textSecondary)),
            ]),
            const SizedBox(height: 14),
            _sectionTitle('Preferences', textSecondary),
            const SizedBox(height: 8),
            _card(isDark, surface, border, child: Column(children: [
              _switchRow(Icons.dark_mode_outlined, 'Dark mode', null, themeMode == ThemeMode.dark, textPrimary, textSecondary, (v){ ref.read(themeModeProvider.notifier).setTheme(v); }),
              Divider(color: border, height: 1),
              _switchRow(Icons.notifications_none, 'Daily reminder', 'Every day at ${storage.loadDailyReminderTime()}', storage.loadDailyReminders(), textPrimary, textSecondary, (v) async { await storage.saveDailyReminders(v); setState((){}); }),
              Divider(color: border, height: 1),
              _switchRow(Icons.volume_up_outlined, 'Sound and haptics', 'Feedback on habit completion', storage.loadSoundFx() || storage.loadHapticFeedback(), textPrimary, textSecondary, (v) async { await storage.saveSoundFx(v); await storage.saveHapticFeedback(v); setState((){}); }),
            ])),
            const SizedBox(height: 14),
            _sectionTitle('Account', textSecondary),
            const SizedBox(height: 8),
            _card(isDark, surface, border, child: Column(children: [
              _actionRow(Icons.cloud_off_outlined, 'Cloud Sync', 'Sign in to back up and sync', textPrimary, textSecondary, (){}),
              Divider(color: border, height: 1),
              _actionRow(Icons.mail_outline, 'Email', auth.isGuest ? 'Not linked · Guest session' : (auth.user?.email ?? 'Linked'), textPrimary, textSecondary, (){}),
              Divider(color: border, height: 1),
              InkWell(onTap: ()=>Navigator.push(context, AppPageRoute(page: const AccountDetailsScreen())), child: Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Row(children:[Icon(Icons.login_rounded, color: isDark ? GameTheme.primary : GameTheme.lightPrimary), const SizedBox(width: 12), Text('Sign in / Create account', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: isDark ? GameTheme.primary : GameTheme.lightPrimary))]))),
            ])),
            const SizedBox(height: 14),
            _sectionTitle('About', textSecondary),
            const SizedBox(height: 8),
            _card(isDark, surface, border, child: Column(children: [
              _actionRow(Icons.info_outline, 'Version', '1.0.0', textPrimary, textSecondary, null),
              Divider(color: border, height: 1),
              InkWell(onTap: () async { await storage.saveHasSeenTutorial(false); await storage.saveHasSelectedStarterPet(false); if (context.mounted) Navigator.push(context, AppPageRoute(page: const TutorialPage(isReplay: true))); }, child: Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Row(children:[Icon(Icons.replay_rounded, color: textPrimary), const SizedBox(width: 12), Expanded(child: Text('Replay onboarding', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textPrimary)))]))),
            ])),
          ],
        ),
      ),
    );
  }

  Widget _card(bool isDark, Color surface, Color border, {required Widget child}) => Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: border)), child: child);
  Widget _sectionTitle(String t, Color c) => Text(t, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c));
  Widget _statCard(String v, String t, String s, bool isDark, Color surface, Color border, Color textPrimary, Color textSecondary) => Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: border)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[Text(v, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: textPrimary)), const SizedBox(height: 2), Text(t, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: textPrimary)), Text(s, style: TextStyle(fontSize: 11, color: textSecondary))]));
  Widget _switchRow(IconData icon, String title, String? subtitle, bool value, Color textPrimary, Color textSecondary, ValueChanged<bool> onChanged) => Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children:[Icon(icon, color: textPrimary), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textPrimary)), if (subtitle!=null) Text(subtitle, style: TextStyle(fontSize: 12, color: textSecondary))])), Switch(value: value, onChanged: onChanged)]));
  Widget _actionRow(IconData icon, String title, String subtitle, Color textPrimary, Color textSecondary, VoidCallback? onTap) => InkWell(onTap: onTap, child: Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Row(children:[Icon(icon, color: textPrimary), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textPrimary)), Text(subtitle, style: TextStyle(fontSize: 12, color: textSecondary))])), if (onTap!=null) Icon(Icons.chevron_right, color: textSecondary)])));
}
