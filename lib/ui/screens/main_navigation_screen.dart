import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/game_theme.dart';
import '../../providers/app_providers.dart';
import '../widgets/pawkets_nav_bar.dart';
import 'dashboard_screen.dart';
import 'habits_screen.dart';
import 'leaderboard_screen.dart';
import 'profile_screen.dart';
import 'create_habit_page.dart';
import '../../services/feedback_service.dart';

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
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      // A10: a session that stays in memory across midnight must still
      // apply the daily rollover when the user comes back.
      ref.read(habitsProvider.notifier).recheckRollover();
    }
  }

  void _navigateToTab(int index) {
    FeedbackService.lightTap();
    if (index == 2) {
      // Center + icon: Open full Create Habit page
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const CreateHabitPage()),
      );
      return;
    }

    setState(() {
      _currentIndex = index;
    });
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

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: screens),
      bottomNavigationBar: PawketsNavBar(
        index: _currentIndex,
        items: [
          const PawketsNavItem(
            icon: Icons.calendar_today_outlined,
            activeIcon: Icons.calendar_today_rounded,
            label: 'Today',
          ),
          PawketsNavItem(
            icon: Icons.check_circle_outline_rounded,
            activeIcon: Icons.check_circle_rounded,
            label: 'Routines',
            badge: habitsBadge,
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
          setState(() {
            _currentIndex = navIndex;
          });
          if (navIndex == 2) _markLeaderboardSeen();
        },
      ),
    );
  }
}

class FadeIndexedStack extends StatelessWidget {
  final int index;
  final List<Widget> children;
  final Duration duration;

  const FadeIndexedStack({
    super.key,
    required this.index,
    required this.children,
    this.duration = const Duration(milliseconds: 200),
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return Stack(
      fit: StackFit.expand,
      children: List.generate(children.length, (i) {
        final isSelected = i == index;
        return IgnorePointer(
          ignoring: !isSelected,
          child: AnimatedOpacity(
            opacity: isSelected ? 1.0 : 0.0,
            duration: reduceMotion ? Duration.zero : duration,
            curve: GameMotion.standard,
            child: children[i],
          ),
        );
      }),
    );
  }
}
