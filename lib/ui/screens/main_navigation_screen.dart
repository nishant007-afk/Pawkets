import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

  const MainNavigationScreen({super.key, this.initialIndex = 0});

  @override
  ConsumerState<MainNavigationScreen> createState() =>
      _MainNavigationScreenState();
}

class _MainNavigationScreenState extends ConsumerState<MainNavigationScreen>
    with WidgetsBindingObserver {
  late int _currentIndex;
  Timer? _dayChangeTimer;

  /// Lazily-built tab widgets, cached once built. Previously every tab was
  /// constructed on the first frame (including a leaderboard fetch and the
  /// shop catalog) and a fresh widget list was recreated on every rebuild,
  /// so hidden tabs kept rebuilding - and their animations kept ticking -
  /// whenever habits/profile changed.
  late final List<Widget> _tabWidgets;
  final Set<int> _builtTabs = {};

  Widget _buildTab(int index) {
    return switch (index) {
      0 => DashboardScreen(onNavigateToHabits: () => _selectTab(1)),
      1 => const HabitsScreen(),
      2 => const SanctuaryShopScreen(isTab: true),
      3 => const LeaderboardScreen(),
      _ => const ProfileScreen(),
    };
  }

  void _selectTab(int navIndex) {
    if (navIndex != _currentIndex && !_builtTabs.contains(navIndex)) {
      _builtTabs.add(navIndex);
      _tabWidgets[navIndex] = _buildTab(navIndex);
    }
    setState(() => _currentIndex = navIndex);
  }

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _builtTabs.add(_currentIndex);
    _tabWidgets = List<Widget>.generate(
      5,
      (i) => i == _currentIndex ? _buildTab(i) : const SizedBox.shrink(),
    );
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
    // Badge: show dot if any habits uncompleted today. select() so this
    // shell only rebuilds when a badge actually flips, not on every
    // habit/profile mutation.
    final hasUncompletedToday = ref.watch(
      habitsProvider.select(
        (habits) => habits.any((h) => !h.isCompletedToday && !h.isArchived),
      ),
    );
    final habitsBadge = hasUncompletedToday ? 0 : null;

    final (profileId, currentRankIndex) = ref.watch(
      profileProvider.select((p) => (p.id, p.rankTier.index)),
    );
    final storage = ref.read(storageServiceProvider);
    final prevRankKey = 'hp_prev_rank_$profileId';
    final prevRankIndex = storage.prefs.getInt(prevRankKey);
    int? leaderboardBadge;
    if (prevRankIndex != null && prevRankIndex != currentRankIndex) {
      leaderboardBadge = 1;
    }

    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentIndex != 0) {
          _selectTab(0);
        }
      },
      child: Scaffold(
        extendBody: true,
        body: FadeIndexedStack(index: _currentIndex, children: _tabWidgets),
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
            _selectTab(navIndex);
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
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..value = 1.0;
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
    // Hidden tabs get a muted TickerMode so their animation controllers
    // (pet breathing, mascots, shimmer) stop ticking off-screen.
    final children = [
      for (var i = 0; i < widget.children.length; i++)
        TickerMode(
          enabled: i == _index,
          child: RepaintBoundary(child: widget.children[i]),
        ),
    ];
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (reduceMotion) {
      return IndexedStack(index: _index, children: children);
    }
    return FadeTransition(
      opacity: Tween<double>(begin: 0.90, end: 1.0).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
      ),
      child: IndexedStack(index: _index, children: children),
    );
  }
}
