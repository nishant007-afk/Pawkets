import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/game_theme.dart';
import '../../providers/app_providers.dart';
import '../../services/widget_service.dart';
import '../widgets/pawkets_icons.dart';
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
  Timer? _dayChangeTimer;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    WidgetsBinding.instance.addObserver(this);
    _dayChangeTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (!mounted) return;
      ref.read(habitsProvider.notifier).recheckRollover();
    });
  }

  @override
  void dispose() {
    _dayChangeTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      ref.read(habitsProvider.notifier).recheckRollover();
      final pet = ref.read(petProvider);
      final habits = ref.read(habitsProvider);
      WidgetService.syncWidgetData(pet: pet, habits: habits).catchError((_) {});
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
      extendBody: true,
      body: FadeIndexedStack(index: _currentIndex, children: screens),
      bottomNavigationBar: PawketsNavBar(
        index: _currentIndex,
        items: [
          const PawketsNavItem(
            customType: PawketsIconType.home,
            label: 'Home',
          ),
          PawketsNavItem(
            customType: PawketsIconType.routines,
            label: 'Routines',
            badge: habitsBadge,
          ),
          const PawketsNavItem(
            customType: PawketsIconType.shop,
            label: 'Shop',
          ),
          PawketsNavItem(
            customType: PawketsIconType.leaderboard,
            label: 'Leaderboard',
            badge: leaderboardBadge,
          ),
          const PawketsNavItem(
            customType: PawketsIconType.profile,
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
        children: widget.children
            .map((c) => RepaintBoundary(child: c))
            .toList(growable: false),
      );
    }
    return FadeTransition(
      opacity: Tween<double>(begin: 0.90, end: 1.0).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
      ),
      child: IndexedStack(
        index: _index,
        children: widget.children
            .map((c) => RepaintBoundary(child: c))
            .toList(growable: false),
      ),
    );
  }
}
