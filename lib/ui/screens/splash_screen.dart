import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/game_theme.dart';
import '../../providers/app_providers.dart';
import 'main_navigation_screen.dart';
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
    _navigationTimer = Timer(const Duration(milliseconds: 650), () {
      if (!mounted) return;

      final storage = ref.read(storageServiceProvider);
      final hasSelectedStarterPet = storage.loadHasSelectedStarterPet();

      final Widget destination = hasSelectedStarterPet
          ? const MainNavigationScreen()
          : const OnboardingFlowScreen();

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
    return const Scaffold(
      backgroundColor: Color(0xFF0F291E),
      body: Center(
        child: PawketsBrandLogo(
          size: 120,
          borderRadius: 30,
          backgroundColor: Color(0xFF163022),
          pawColor: Color(0xFFF4EFE6),
          leafColor: Color(0xFF74C69D),
          showShadow: false,
        ),
      ),
    );
  }
}
