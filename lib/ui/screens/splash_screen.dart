import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/game_theme.dart';
import '../../providers/app_providers.dart';
import 'auth_page.dart';
import 'main_navigation_screen.dart';
import 'tutorial_page.dart';
import 'onboarding_flow_screen.dart';
import '../widgets/app_page_route.dart';
import '../widgets/pawkets_brand_logo.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();
    _scheduleNavigation();
  }

  void _scheduleNavigation() {
    _navigationTimer = Timer(const Duration(milliseconds: 600), () {
      if (!mounted) return;

      final storage = ref.read(storageServiceProvider);
      final hasCompletedAuthGate = storage.loadHasCompletedAuthGate();
      final hasSelectedStarterPet = storage.loadHasSelectedStarterPet();
      final hasSeenTutorial = storage.loadHasSeenTutorial();

      Widget destination;
      if (!hasCompletedAuthGate) {
        destination = const AuthPage(isInitialAuth: true);
      } else if (!hasSelectedStarterPet) {
        destination = const OnboardingFlowScreen();
      } else if (!hasSeenTutorial) {
        destination = const TutorialPage(isReplay: false);
      } else {
        destination = const MainNavigationScreen();
      }

      Navigator.of(context).pushReplacement(
        AppPageRoute(page: destination),
      );
    });
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDark ? GameTheme.darkBackground : GameTheme.lightBackground;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: const Center(
        child: PawketsBrandLogo(
          size: 96,
          showShadow: false,
        ),
      ),
    );
  }
}
