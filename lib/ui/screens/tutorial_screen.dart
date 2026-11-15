import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/game_theme.dart';
import '../../providers/app_providers.dart';
import '../../services/feedback_service.dart';
import '../widgets/duo_progress_bar.dart';
import 'main_navigation_screen.dart';

class TutorialScreen extends ConsumerStatefulWidget {
  const TutorialScreen({super.key});

  @override
  ConsumerState<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends ConsumerState<TutorialScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const _slides = [
    _TutorialSlideData(
      icon: Icons.check_circle_rounded,
      iconColor: GameTheme.primary,
      badge: 'STEP 1',
      title: 'Build Daily Rituals',
      description:
          'Track mindful daily habits like drinking water, reading, or meditating. Check them off each day to build your streak and earn tasty treats.',
      previewType: _PreviewType.habit,
    ),
    _TutorialSlideData(
      icon: Icons.bakery_dining_rounded,
      iconColor: GameTheme.accentGold,
      badge: 'STEP 2',
      title: 'Feed & Evolve Your Pet',
      description:
          'Your habits generate food XP. Tap "Feed" on your dashboard to care for your companion and watch them evolve through 4 exciting stages!',
      previewType: _PreviewType.pet,
    ),
    _TutorialSlideData(
      icon: Icons.calendar_month_rounded,
      iconColor: GameTheme.accentRuby,
      badge: 'STEP 3',
      title: 'Full Calendar & Streaks',
      description:
          'Browse your full routine calendar to review past days, maintain streaks, and climb the Leaderboard alongside other mindful companions.',
      previewType: _PreviewType.calendar,
    ),
  ];

  void _finishTutorial() {
    FeedbackService.lightTap();
    final storage = ref.read(storageServiceProvider);
    storage.saveHasSeenTutorial(true);

    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 300),
          pageBuilder: (_, animation, _) => FadeTransition(
            opacity: animation,
            child: const MainNavigationScreen(),
          ),
        ),
      );
    }
  }

  void _nextPage() {
    FeedbackService.lightTap();
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finishTutorial();
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? GameTheme.darkBackground : GameTheme.canvas;
    final textPrimary = isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary;
    final textSecondary = isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar: Duolingo-style Progress Bar & Skip escape
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: DuoProgressBar(
                      value: (_currentPage + 1) / _slides.length,
                      height: 10,
                    ),
                  ),
                  const SizedBox(width: 14),
                  TextButton(
                    onPressed: _finishTutorial,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      foregroundColor: textSecondary,
                    ),
                    child: const Text(
                      'Skip',
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Page View
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (idx) => setState(() => _currentPage = idx),
                itemBuilder: (context, index) {
                  final slide = _slides[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Visual mock card
                        _buildSlideVisual(slide, isDark, textPrimary, textSecondary),
                        const SizedBox(height: 36),

                        // Badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: slide.iconColor.withValues(alpha: isDark ? 0.2 : 0.12),
                            borderRadius: BorderRadius.circular(GameRadius.pill),
                          ),
                          child: Text(
                            slide.badge,
                            style: TextStyle(
                              fontFamily: GameTextStyles.bodyFamily,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: slide.iconColor,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Title
                        Text(
                          slide.title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: GameTextStyles.displayFamily,
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Description
                        Text(
                          slide.description,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: GameTextStyles.bodyFamily,
                            fontSize: 14.5,
                            height: 1.45,
                            color: textSecondary,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Bottom Navigation: Indicator Dots & CTA
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Row(
                children: [
                  // Progress Dots
                  Row(
                    children: List.generate(_slides.length, (idx) {
                      final isActive = idx == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(right: 6),
                        width: isActive ? 22 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: isActive
                              ? GameTheme.primary
                              : (isDark ? Colors.white24 : const Color(0xFFCBD5E1)),
                          borderRadius: BorderRadius.circular(GameRadius.pill),
                        ),
                      );
                    }),
                  ),

                  const Spacer(),

                  // Next / Get Started Button
                  Container(
                    height: 50,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(GameRadius.pill),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0xFF047857),
                          offset: Offset(0, 3.5),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: _nextPage,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: GameTheme.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(GameRadius.pill),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _currentPage == _slides.length - 1
                                ? "LET'S BEGIN"
                                : 'CONTINUE',
                            style: const TextStyle(
                              fontFamily: GameTextStyles.bodyFamily,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward_rounded, size: 16),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSlideVisual(
    _TutorialSlideData slide,
    bool isDark,
    Color textPrimary,
    Color textSecondary,
  ) {
    final cardBg = isDark ? GameTheme.darkSurfaceCard : Colors.white;
    final cardBorder = isDark ? GameTheme.darkSurfaceBorder : GameTheme.surfaceBorder;

    return Container(
      width: 260,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(GameRadius.xxl),
        border: Border.all(color: cardBorder, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: slide.iconColor.withValues(alpha: isDark ? 0.2 : 0.12),
            child: Icon(slide.icon, color: slide.iconColor, size: 32),
          ),
          const SizedBox(height: 16),

          if (slide.previewType == _PreviewType.habit) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isDark ? GameTheme.darkSurfaceElevated : GameTheme.surfaceRaised,
                borderRadius: BorderRadius.circular(GameRadius.md),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_rounded, color: GameTheme.primary, size: 18),
                  const SizedBox(width: 8),
                  Text('Morning Meditation', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: textPrimary)),
                  const Spacer(),
                  Text('+15 XP', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: GameTheme.primary)),
                ],
              ),
            ),
          ] else if (slide.previewType == _PreviewType.pet) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isDark ? GameTheme.darkSurfaceElevated : GameTheme.surfaceRaised,
                borderRadius: BorderRadius.circular(GameRadius.md),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.restaurant_rounded, color: GameTheme.accentGold, size: 16),
                  const SizedBox(width: 6),
                  Text('Feed (+30 XP)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: isDark ? Colors.white : const Color(0xFF1E293B))),
                ],
              ),
            ),
          ] else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildMiniDay('M', true, isDark),
                _buildMiniDay('T', true, isDark),
                _buildMiniDay('W', true, isDark),
                _buildMiniDay('T', true, isDark),
                _buildMiniDay('F', false, isDark),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMiniDay(String day, bool done, bool isDark) {
    return Column(
      children: [
        Text(day, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF94A3B8))),
        const SizedBox(height: 4),
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? GameTheme.primary : (isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
          ),
          child: done ? const Icon(Icons.check_rounded, size: 13, color: Colors.white) : null,
        ),
      ],
    );
  }
}

enum _PreviewType { habit, pet, calendar }

class _TutorialSlideData {
  const _TutorialSlideData({
    required this.icon,
    required this.iconColor,
    required this.badge,
    required this.title,
    required this.description,
    required this.previewType,
  });

  final IconData icon;
  final Color iconColor;
  final String badge;
  final String title;
  final String description;
  final _PreviewType previewType;
}
