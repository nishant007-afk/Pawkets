import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/game_theme.dart';
import '../../providers/app_providers.dart';
import '../../services/feedback_service.dart';
import '../../services/notification_service.dart';
import '../dialogs/notification_rationale_dialog.dart';
import '../widgets/pawkets_nav_bar.dart';
import 'dashboard_screen.dart';
import 'habits_screen.dart';
import 'leaderboard_screen.dart';
import 'profile_screen.dart';
import 'sanctuary_shop_screen.dart';

class MainNavigationScreen extends ConsumerStatefulWidget {
  final int initialIndex;

  const MainNavigationScreen({
    super.key,
    this.initialIndex = 0,
  });

  @override
  ConsumerState<MainNavigationScreen> createState() =>
      _MainNavigationScreenState();
}

class _MainNavigationScreenState extends ConsumerState<MainNavigationScreen>
    with WidgetsBindingObserver {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkPostOnboardingNotificationPermission();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      ref.read(habitsProvider.notifier).recheckRollover();
      _syncNotificationStateOnResume();
    }
  }

  Future<void> _checkPostOnboardingNotificationPermission() async {
    final storage = ref.read(storageServiceProvider);
    final hasCompletedOnboarding = storage.loadHasSelectedStarterPet();
    final hasPrompted = storage.loadHasPromptedNotificationPermission();

    // Only prompt when user has finished onboarding and arrives in Home for the first time
    if (!hasCompletedOnboarding || hasPrompted) return;

    // Small calm delay so the Home Sanctuary entrance settles gracefully
    await Future.delayed(const Duration(milliseconds: 750));
    if (!mounted) return;

    // Record that we have prompted to avoid reprompting on every session
    await storage.saveHasPromptedNotificationPermission(true);

    // Prompt native OS for notification permissions
    final bool granted = await NotificationService.requestPermission();

    if (granted) {
      // User pressed Allow: enable daily reminders and schedule
      await storage.saveDailyReminders(true);
      await NotificationService.refreshDailyReminder(
        remindersEnabled: true,
        reminderTime: storage.loadDailyReminderTime(),
        habits: ref.read(habitsProvider),
      );
      if (mounted) FeedbackService.lightTap();
    } else {
      // User pressed Deny:
      // 1. DO NOT SEND NOTIFICATIONS
      await storage.saveDailyReminders(false);
      await NotificationService.cancelAll();
      await NotificationService.refreshDailyReminder(
        remindersEnabled: false,
        reminderTime: storage.loadDailyReminderTime(),
        habits: ref.read(habitsProvider),
      );

      // 2. Give them a reason to press allow (Rationale dialog)
      if (mounted) {
        final pet = ref.read(petProvider);
        showDialog(
          context: context,
          barrierDismissible: true,
          builder: (dialogCtx) => NotificationRationaleDialog(
            petName: pet.name,
            onAllowPressed: () async {
              Navigator.of(dialogCtx).pop();
              final retryGranted =
                  await NotificationService.requestPermission();
              if (retryGranted) {
                await storage.saveDailyReminders(true);
                await NotificationService.refreshDailyReminder(
                  remindersEnabled: true,
                  reminderTime: storage.loadDailyReminderTime(),
                  habits: ref.read(habitsProvider),
                );
                if (mounted) {
                  FeedbackService.lightTap();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      behavior: SnackBarBehavior.floating,
                      content: Text(
                        'Reminders enabled! ${pet.name} will guard your streaks.',
                      ),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                }
              } else {
                // If native OS suppresses second in-app prompt after denial, take user to system settings
                await NotificationService.openNotificationSettings();
              }
            },
            onKeepDisabled: () {
              Navigator.of(dialogCtx).pop();
              FeedbackService.lightTap();
            },
          ),
        );
      }
    }
  }

  Future<void> _syncNotificationStateOnResume() async {
    final storage = ref.read(storageServiceProvider);
    final isOsEnabled = await NotificationService.areNotificationsEnabled();
    final wasAppEnabled = storage.loadDailyReminders();

    if (isOsEnabled && !wasAppEnabled) {
      // User turned on notifications in OS Settings
      await storage.saveDailyReminders(true);
      await NotificationService.refreshDailyReminder(
        remindersEnabled: true,
        reminderTime: storage.loadDailyReminderTime(),
        habits: ref.read(habitsProvider),
      );
    } else if (!isOsEnabled && wasAppEnabled) {
      // User revoked notifications in OS Settings
      await storage.saveDailyReminders(false);
      await NotificationService.cancelAll();
      await NotificationService.refreshDailyReminder(
        remindersEnabled: false,
        reminderTime: storage.loadDailyReminderTime(),
        habits: ref.read(habitsProvider),
      );
    }
  }

  void _markLeaderboardSeen() {
    final profile = ref.read(profileProvider);
    final storage = ref.read(storageServiceProvider);
    storage.prefs.setInt('hp_prev_rank_${profile.id}', profile.rankTier.index);
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      DashboardScreen(
        onNavigateToHabits: () => setState(() => _currentIndex = 1),
      ),
      const HabitsScreen(),
      const SanctuaryShopScreen(isTab: true),
      const LeaderboardScreen(),
      const ProfileScreen(),
    ];

    // Badge: show dot if any habits uncompleted today
    final habits = ref.watch(habitsProvider);
    final hasUncompletedToday = habits.any(
      (h) => !h.isCompletedToday && !h.isArchived,
    );
    final habitsBadge = hasUncompletedToday ? 0 : null;

    final profile = ref.watch(profileProvider);
    final storage = ref.read(storageServiceProvider);
    final prevRankKey = 'hp_prev_rank_${profile.id}';
    final currentRankIndex = profile.rankTier.index;
    final prevRankIndex = storage.prefs.getInt(prevRankKey);
    int? leaderboardBadge;
    if (prevRankIndex != null && prevRankIndex != currentRankIndex) {
      leaderboardBadge = 1;
    }

    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentIndex != 0) {
          setState(() => _currentIndex = 0);
        }
      },
      child: Scaffold(
      body: FadeIndexedStack(index: _currentIndex, children: screens),
      bottomNavigationBar: PawketsNavBar(
        index: _currentIndex,
        items: [
          const PawketsNavItem(
            icon: Icons.home_outlined,
            activeIcon: Icons.home_rounded,
            label: 'Home',
          ),
          PawketsNavItem(
            icon: Icons.calendar_today_outlined,
            activeIcon: Icons.calendar_today_rounded,
            label: 'Routines',
            badge: habitsBadge,
          ),
          const PawketsNavItem(
            icon: Icons.storefront_outlined,
            activeIcon: Icons.storefront_rounded,
            label: 'Shop',
          ),
          PawketsNavItem(
            icon: Icons.leaderboard_outlined,
            activeIcon: Icons.leaderboard_rounded,
            label: 'Leaderboard',
            badge: leaderboardBadge,
          ),
          const PawketsNavItem(
            icon: Icons.person_outline_rounded,
            activeIcon: Icons.person_rounded,
            label: 'Profile',
          ),
        ],
        onTap: (navIndex) {
          if (_currentIndex == navIndex) return;
          FocusScope.of(context).unfocus();
          setState(() {
            _currentIndex = navIndex;
          });
          if (navIndex == 3) _markLeaderboardSeen();
        },
      ),
    ),
    );
  }
}

class FadeIndexedStack extends StatefulWidget {
  final int index;
  final List<Widget> children;
  final Duration duration;

  const FadeIndexedStack({
    super.key,
    required this.index,
    required this.children,
    this.duration = const Duration(milliseconds: 180),
  });

  @override
  State<FadeIndexedStack> createState() => _FadeIndexedStackState();
}

class _FadeIndexedStackState extends State<FadeIndexedStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.index;
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    )..value = 1.0;
  }

  @override
  void didUpdateWidget(covariant FadeIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != _index) {
      setState(() => _index = widget.index);
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (reduceMotion) {
      return IndexedStack(
        index: _index,
        children: widget.children,
      );
    }
    return FadeTransition(
      opacity: Tween<double>(begin: 0.86, end: 1.0).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
      ),
      child: IndexedStack(
        index: _index,
        children: widget.children,
      ),
    );
  }
}
