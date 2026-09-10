import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/habit.dart';
import '../../models/pet.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_provider.dart';
import '../../core/constants/game_constants.dart';
import '../../core/theme/game_theme.dart';
import '../widgets/rank_badge.dart';
import 'premium_screen.dart';
import 'privacy_policy_page.dart';
import 'terms_of_service_page.dart';
import 'tutorial_page.dart';
import 'account_details_screen.dart';
import 'pet_sanctuary_screen.dart';
import 'contact_page.dart';
import '../../services/feedback_service.dart';
import '../widgets/pawkets_brand_logo.dart';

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
    final storage = ref.read(storageServiceProvider);
    _dailyReminders = storage.loadDailyReminders();
    _reminderTime = storage.loadDailyReminderTime();
    _soundFx = storage.loadSoundFx();
    _hapticFeedback = storage.loadHapticFeedback();
  }

  Future<void> _pickReminderTime() async {
    final parts = _reminderTime.split(':');
    final initialHour = int.tryParse(parts.first) ?? 20;
    final initialMinute = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;

    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initialHour, minute: initialMinute),
    );

    if (picked != null) {
      final formatted = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      setState(() => _reminderTime = formatted);
      ref.read(storageServiceProvider).saveDailyReminderTime(formatted);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('Daily reminder scheduled for $formatted.'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  void _handleImportData() {
    final controller = TextEditingController();
    String? importError;

    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            return AlertDialog(
              backgroundColor: isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Row(
                children: const [
                  Icon(Icons.file_upload_outlined, color: GameTheme.primary, size: 22),
                  SizedBox(width: 8),
                  Text('Import JSON Backup', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (importError != null) ...[
                      Text(importError!, style: const TextStyle(color: GameTheme.accentRuby, fontSize: 12)),
                      const SizedBox(height: 8),
                    ],
                    Text(
                      'Paste your Pawkets JSON export payload below to restore your progress:',
                      style: TextStyle(fontSize: 12.5, color: isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: controller,
                      maxLines: 6,
                      style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
                      decoration: InputDecoration(
                        hintText: '{\n  "pawkets_version": "1.2.0",\n  "quests": [...]\n}',
                        hintStyle: const TextStyle(color: GameTheme.textMuted),
                        filled: true,
                        fillColor: isDark ? GameTheme.darkSurface : GameTheme.lightSurface,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel', style: TextStyle(color: GameTheme.textMuted)),
                ),
                ElevatedButton(
                  onPressed: () {
                    try {
                      final raw = controller.text.trim();
                      if (raw.isEmpty) {
                        setDialogState(() => importError = 'Please paste valid JSON');
                        return;
                      }
                      final data = jsonDecode(raw) as Map<String, dynamic>;
                      final storage = ref.read(storageServiceProvider);

                      if (data.containsKey('quests') && data['quests'] is List) {
                        final rawQuests = data['quests'] as List<dynamic>;
                        final restoredHabits = rawQuests.map((q) => Habit.fromJson(q as Map<String, dynamic>)).toList();
                        storage.saveHabits(restoredHabits);
                        ref.read(habitsProvider.notifier).reload(restoredHabits);
                      }

                      if (data.containsKey('companion') && data['companion'] is Map<String, dynamic>) {
                        final restoredPet = Pet.fromJson(data['companion'] as Map<String, dynamic>);
                        storage.savePet(restoredPet);
                        ref.read(petProvider.notifier).reload(restoredPet);
                      }

                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          behavior: SnackBarBehavior.floating,
                          content: Text('Backup data restored successfully.'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    } catch (e) {
                      setDialogState(() => importError = 'Invalid JSON structure. Please check backup data.');
                    }
                  },
                  child: const Text('Import'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _handleCloudBackup() async {
    final profile = ref.read(profileProvider);
    if (!profile.isPro) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const PremiumScreen()),
      );
      return;
    }

    final pet = ref.read(petProvider);
    final habits = ref.read(habitsProvider);
    final syncService = ref.read(syncServiceProvider);

    FeedbackService.lightTap();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Backing up quest and companion data to secure cloud vault...'),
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            success
                ? 'Cloud backup successful! Your companion and habits are secured.'
                : 'Cloud sync complete (cached locally for next online sync).',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _handleExportData() {
    final profile = ref.read(profileProvider);
    if (!profile.isPro) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const PremiumScreen()),
      );
      return;
    }

    final pet = ref.read(petProvider);
    final habits = ref.read(habitsProvider);
    final exportMap = {
      'pawkets_version': '1.2.0',
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'profile': profile.toJson(),
      'companion': pet.toJson(),
      'quests': habits.map((h) => h.toJson()).toList(),
    };

    FeedbackService.lightTap();
    final jsonStr = const JsonEncoder.withIndent('  ').convert(exportMap);
    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: const [
              Icon(Icons.file_download_outlined, color: GameTheme.accentGold, size: 22),
              SizedBox(width: 8),
              Text(
                'Data Export Ready',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your complete companion stats, level history, and ${habits.length} habits are exported in JSON format.',
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.4,
                  color: isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                height: 140,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isDark ? GameTheme.darkSurface : GameTheme.lightBackground,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isDark ? GameTheme.darkSurfaceBorder : GameTheme.lightSurfaceBorder,
                  ),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    jsonStr,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 10,
                      color: GameTheme.textMuted,
                    ),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Done'),
            ),
          ],
        );
      },
    );
  }

  void _showResetDataDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            'Reset App Data',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: GameTheme.accentRuby,
            ),
          ),
          content: Text(
            'This action clears all local habits, pet levels, and streak progress. This cannot be undone.',
            style: TextStyle(
              color: isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary,
              fontSize: 13,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: GameTheme.textMuted)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: GameTheme.accentRuby),
              onPressed: () async {
                final storage = ref.read(storageServiceProvider);
                await storage.resetAllData();
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                }
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('App data reset to initial defaults.')),
                  );
                }
              },
              child: const Text('Reset'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final pet = ref.watch(petProvider);
    final authState = ref.watch(authProvider);
    final themeMode = ref.watch(themeModeProvider);
    final isDarkMode = themeMode == ThemeMode.dark;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard;
    final dividerColor = isDark ? GameTheme.darkSurfaceBorder : GameTheme.lightSurfaceBorder;
    final textPrimary = isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary;
    final textSecondary = isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary;

    final isGuest = authState.user == null || authState.user!.isGuest;
    final userDisplayEmail = isGuest ? 'Guest Mode (Not Synced)' : authState.user!.email;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // In-Page Large Title Header
              Text(
                'Profile',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 16),

              // Card-Free User Header (Clean, Modern Row)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    // Avatar Circle
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: GameTheme.primary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                        border: Border.all(color: GameTheme.primary, width: 1.5),
                      ),
                      child: Center(
                        child: Text(
                          profile.username.isNotEmpty ? profile.username[0].toUpperCase() : 'P',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: GameTheme.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),

                    // User Info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                profile.username,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: textPrimary,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: dividerColor,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                                child: Text(
                                  profile.countryCode,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            userDisplayEmail,
                            style: TextStyle(
                              fontSize: 13,
                              color: isGuest ? GameTheme.textMuted : textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Companion: ${pet.name} (Lvl ${pet.level})',
                            style: TextStyle(
                              fontSize: 13,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),

                    RankBadge(rank: profile.rankTier, compact: true),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Pro Membership Banner (Kept only where strictly required)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: (profile.isPro ? GameTheme.accentEmerald : GameTheme.accentGold).withValues(alpha: 0.5),
                    width: 1.2,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.workspace_premium_rounded,
                              size: 20,
                              color: profile.isPro
                                  ? GameTheme.accentEmerald
                                  : (isDark ? GameTheme.accentGold : const Color(0xFFB45309)),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              profile.isPro ? 'PAWKETS PRO ACTIVE' : 'UPGRADE TO PRO',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.8,
                                color: profile.isPro
                                    ? GameTheme.accentEmerald
                                    : (isDark ? GameTheme.accentGold : const Color(0xFF92400E)),
                              ),
                            ),
                          ],
                        ),
                        if (!profile.isPro)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: GameTheme.accentGold.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: GameTheme.accentGold.withValues(alpha: 0.5),
                                width: 1.0,
                              ),
                            ),
                            child: const Text(
                              'OPTIONAL',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                                color: GameTheme.accentGold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      profile.isPro
                          ? 'You enjoy unlimited habits, custom categories, cloud vault backup, data export, celestial aura, all 11 companion species, and streak shields.'
                          : 'Unlock unlimited habits, custom categories, cloud vault backup, JSON data export, mythic celestial aura, and 9 legendary species for Rs. ${GameConstants.priceNprMonthly}/mo or Rs. ${GameConstants.priceNprLifetime} lifetime.',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? GameTheme.darkTextSecondary : const Color(0xFF78350F),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: profile.isPro
                              ? surfaceColor
                              : (isDark ? GameTheme.accentGold : const Color(0xFFD97706)),
                          foregroundColor: profile.isPro
                              ? GameTheme.accentEmerald
                              : Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const PremiumScreen()),
                          );
                        },
                        child: Text(
                          profile.isPro ? 'Manage Membership' : 'View Pro Plans',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Account Settings Tile
              const Text(
                'ACCOUNT & SECURITY',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: GameTheme.textMuted,
                ),
              ),
              const SizedBox(height: 4),
              _buildSettingsTile(
                icon: Icons.account_circle_outlined,
                title: 'Account Details',
                subtitle: isGuest ? 'Guest Mode' : authState.user!.displayName,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AccountDetailsScreen()),
                  );
                },
              ),
              const SizedBox(height: 6),
              _buildSettingsTile(
                icon: Icons.pets_outlined,
                title: 'Companion Sanctuary',
                subtitle: 'Preview & adopt from 11 companion species',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const PetSanctuaryScreen()),
                  );
                },
              ),
              const SizedBox(height: 6),
              _buildSettingsTile(
                icon: Icons.cloud_done_outlined,
                title: 'Cloud Vault Backup',
                subtitle: profile.isPro
                    ? 'Encrypted cloud sync active'
                    : 'PRO: Encrypted cloud sync & restore',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                onTap: _handleCloudBackup,
              ),
              const SizedBox(height: 6),
              _buildSettingsTile(
                icon: Icons.file_download_outlined,
                title: 'Export Habit & Companion Data',
                subtitle: profile.isPro
                    ? 'Export JSON backup package'
                    : 'PRO: Export progress & habits to JSON',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                onTap: _handleExportData,
              ),
              const SizedBox(height: 6),
              _buildSettingsTile(
                icon: Icons.file_upload_outlined,
                title: 'Import Habit & Companion Data',
                subtitle: 'Restore quest history and companion state from JSON',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                onTap: _handleImportData,
              ),
              const SizedBox(height: 20),

              const Text(
                'PREFERENCES',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: GameTheme.textMuted,
                ),
              ),
              const SizedBox(height: 4),
              _buildSwitchTile(
                icon: Icons.dark_mode_outlined,
                title: 'Dark Mode',
                value: isDarkMode,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                onChanged: (val) {
                  ref.read(themeModeProvider.notifier).setTheme(val);
                },
              ),
              Divider(color: dividerColor, height: 1, thickness: 0.8),
              _buildSwitchTile(
                icon: Icons.notifications_none_rounded,
                title: 'Daily Habit Reminders',
                value: _dailyReminders,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                onChanged: (val) {
                  if (val) {
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        backgroundColor: isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        title: Row(
                          children: [
                            const Icon(Icons.notifications_active_rounded, color: GameTheme.primary, size: 22),
                            const SizedBox(width: 8),
                            Text(
                              'Enable Reminders',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: textPrimary,
                              ),
                            ),
                          ],
                        ),
                        content: Text(
                          'Pawkets will send friendly daily nudges at $_reminderTime to ensure your companion stays fed and your quest streak remains protected.',
                          style: TextStyle(fontSize: 13, height: 1.4, color: textSecondary),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Not Now', style: TextStyle(color: GameTheme.textMuted)),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: GameTheme.primary,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () {
                              Navigator.pop(ctx);
                              setState(() => _dailyReminders = true);
                              ref.read(storageServiceProvider).saveDailyReminders(true);
                              FeedbackService.lightTap();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  behavior: SnackBarBehavior.floating,
                                  content: Text('Daily habit reminders enabled.'),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            },
                            child: const Text('Allow Reminders'),
                          ),
                        ],
                      ),
                    );
                  } else {
                    setState(() => _dailyReminders = false);
                    ref.read(storageServiceProvider).saveDailyReminders(false);
                    FeedbackService.lightTap();
                  }
                },
              ),
              if (_dailyReminders) ...[
                Divider(color: dividerColor, height: 1, thickness: 0.8),
                _buildSettingsTile(
                  icon: Icons.access_time_rounded,
                  title: 'Reminder Time',
                  subtitle: 'Scheduled daily at $_reminderTime',
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                  onTap: _pickReminderTime,
                ),
              ],
              Divider(color: dividerColor, height: 1, thickness: 0.8),
              _buildSwitchTile(
                icon: Icons.volume_up_outlined,
                title: 'Sound Effects',
                value: _soundFx,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                onChanged: (val) {
                  setState(() => _soundFx = val);
                  ref.read(storageServiceProvider).saveSoundFx(val);
                  FeedbackService.isAudioEnabled = val;
                  if (val) FeedbackService.lightTap();
                },
              ),
              Divider(color: dividerColor, height: 1, thickness: 0.8),
              _buildSwitchTile(
                icon: Icons.vibration_rounded,
                title: 'Haptic Feedback',
                value: _hapticFeedback,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                onChanged: (val) {
                  setState(() => _hapticFeedback = val);
                  ref.read(storageServiceProvider).saveHapticFeedback(val);
                  FeedbackService.isHapticsEnabled = val;
                  if (val) FeedbackService.lightTap();
                },
              ),
              const SizedBox(height: 20),

              const Text(
                'SUPPORT & GUIDES',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: GameTheme.textMuted,
                ),
              ),
              const SizedBox(height: 4),
              _buildSettingsTile(
                icon: Icons.support_agent_rounded,
                title: 'Contact & Support',
                subtitle: 'Send feedback, report bugs, or get help',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ContactPage()),
                  );
                },
              ),
              Divider(color: dividerColor, height: 1, thickness: 0.8),
              _buildSettingsTile(
                icon: Icons.school_outlined,
                title: 'Replay Welcome Tutorial',
                subtitle: 'Overview',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const TutorialPage(isReplay: true)),
                  );
                },
              ),
              Divider(color: dividerColor, height: 1, thickness: 0.8),
              _buildSettingsTile(
                icon: Icons.lock_outline_rounded,
                title: 'Privacy Policy',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const PrivacyPolicyPage()),
                  );
                },
              ),
              Divider(color: dividerColor, height: 1, thickness: 0.8),
              _buildSettingsTile(
                icon: Icons.description_outlined,
                title: 'Terms of Service',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const TermsOfServicePage()),
                  );
                },
              ),
              Divider(color: dividerColor, height: 1, thickness: 0.8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 13),
                child: Row(
                  children: [
                    const PawketsBrandLogo(size: 22, borderRadius: 5, showShadow: false),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Pawkets Version',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            '1.2.0 (Build 24)',
                            style: TextStyle(
                              fontSize: 12,
                              color: GameTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Divider(color: dividerColor, height: 1, thickness: 0.8),
              _buildSettingsTile(
                icon: Icons.delete_forever_outlined,
                title: 'Reset Local Data',
                titleColor: GameTheme.accentRuby,
                iconColor: GameTheme.accentRuby,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                onTap: _showResetDataDialog,
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    String? subtitle,
    Color? titleColor,
    Color? iconColor,
    required Color textPrimary,
    required Color textSecondary,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 13),
        child: Row(
          children: [
            Icon(icon, size: 20, color: iconColor ?? textSecondary),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: titleColor ?? textPrimary,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: GameTheme.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (onTap != null)
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: GameTheme.textMuted,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required String title,
    required bool value,
    required Color textPrimary,
    required Color textSecondary,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: textSecondary),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: textPrimary,
              ),
            ),
          ),
          Switch.adaptive(
            value: value,
            activeTrackColor: GameTheme.primary,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
