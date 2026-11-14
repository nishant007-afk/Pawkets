import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/game_theme.dart';
import '../../providers/app_providers.dart';
import 'main_navigation_screen.dart';
import 'onboarding_flow.dart';
import 'tutorial_screen.dart';
import '../widgets/pawkets_brand_logo.dart';

class SplashScreen extends ConsumerStatefulWidget {
  final bool autoNavigate;
  const SplashScreen({super.key, this.autoNavigate = true});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> with SingleTickerProviderStateMixin {
  Timer? _navigationTimer;
  late final AnimationController _animCtl;
  late final Animation<double> _fadeAnim;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _animCtl = AnimationController(
      duration: const Duration(milliseconds: 550),
      vsync: this,
    );

    _fadeAnim = CurvedAnimation(parent: _animCtl, curve: Curves.easeOut);

    _scaleAnim = Tween<double>(
      begin: 0.88,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _animCtl, curve: GameMotion.standard));

    _animCtl.forward();
    _scheduleNavigation();
  }

  void _scheduleNavigation() {
    if (!widget.autoNavigate) return;
    _navigationTimer = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;

      final storage = ref.read(storageServiceProvider);
      final hasCompletedOnboarding = storage.loadHasSelectedStarterPet();
      final hasSeenTutorial = storage.loadHasSeenTutorial();

      Widget destination;
      if (!hasCompletedOnboarding) {
        destination = const OnboardingFlow();
      } else if (!hasSeenTutorial) {
        destination = const TutorialScreen();
      } else {
        destination = const MainNavigationScreen();
      }

      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 300),
          pageBuilder: (context, animation, secondaryAnimation) => destination,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      );
    });
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _animCtl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDark
        ? GameTheme.darkBackground
        : GameTheme.canvas;
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: Center(
        child: FadeTransition(
          opacity: reduceMotion
              ? const AlwaysStoppedAnimation<double>(1)
              : _fadeAnim,
          child: ScaleTransition(
            scale: reduceMotion
                ? const AlwaysStoppedAnimation<double>(1)
                : _scaleAnim,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const PawketsBrandLogo(size: 88, showShadow: false),
                const SizedBox(height: 18),
                Text(
                  'Pawkets',
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    color: isDark ? GameTheme.darkTextPrimary : GameTheme.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
