import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/game_theme.dart';
import '../../providers/app_providers.dart';
import '../widgets/screen_preview_mockup.dart';
import 'main_navigation_screen.dart';
import '../widgets/app_page_route.dart';

class TutorialPage extends StatefulWidget {
  final bool isReplay;

  const TutorialPage({
    super.key,
    this.isReplay = false,
  });

  @override
  State<TutorialPage> createState() => _TutorialPageState();
}

class _TutorialPageState extends State<TutorialPage> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<_TutorialSlide> _slides = const [
    _TutorialSlide(
      title: 'Your Companion Arena',
      subtitle:
          'Meet your habit companion. Complete daily quests to earn XP treats, leveling and evolving your partner from an egg into a legendary guardian.',
      badgeText: 'PAGE 1: HOME & COMPANION ARENA',
      previewType: ScreenPreviewType.companionHud,
      accentColor: GameTheme.accentEmerald,
    ),
    _TutorialSlide(
      title: 'Daily, Weekly & Monthly Quests',
      subtitle:
          'Track habit routines with ease. Completed quests play a smooth checkmark animation and shift to the bottom to keep pending tasks clear and organized.',
      badgeText: 'PAGE 2: QUESTS & HABIT TRACKER',
      previewType: ScreenPreviewType.questsPage,
      accentColor: GameTheme.primary,
    ),
    _TutorialSlide(
      title: 'Habit Crafting & Custom Categories',
      subtitle:
          'Personalize your growth journey. Set difficulty XP rewards, select daily or weekly frequencies, and design custom categories tailored to your life.',
      badgeText: 'PAGE 3: HABIT CRAFTING STUDIO',
      previewType: ScreenPreviewType.createHabit,
      accentColor: GameTheme.accentGold,
    ),
    _TutorialSlide(
      title: 'Expedition League & Ranks',
      subtitle:
          'Compete with disciplined habit builders across weekly leagues. Advance through Bronze, Silver, Gold, Platinum, Diamond, and Mythic tiers.',
      badgeText: 'PAGE 4: RANKS & LEADERBOARD',
      previewType: ScreenPreviewType.ranksLeaderboard,
      accentColor: GameTheme.accentGold,
    ),
    _TutorialSlide(
      title: 'Profile, Streak Shields & Settings',
      subtitle:
          'Manage your account preferences in one clean hub. Toggle Light or Dark mode, protect streaks with shields, review policies, and manage Pro features.',
      badgeText: 'PAGE 5: PROFILE & PREFERENCES',
      previewType: ScreenPreviewType.profileSettings,
      accentColor: GameTheme.primary,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _finishTutorial(BuildContext context) {
    final container = ProviderScope.containerOf(context, listen: false);
    container.read(storageServiceProvider).saveHasSeenTutorial(true);

    if (widget.isReplay) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacement(
        context,
        AppPageRoute(page: const MainNavigationScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary;
    final textSecondary = isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary;
    final isLastPage = _currentPage == _slides.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            children: [
              // Top Bar: Skip button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'WELCOME GUIDE',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                      color: textSecondary,
                    ),
                  ),
                  if (!isLastPage)
                    TextButton(
                      onPressed: () => _finishTutorial(context),
                      child: const Text(
                        'Skip',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: GameTheme.primary,
                        ),
                      ),
                    )
                  else
                    const SizedBox(height: 38),
                ],
              ),
              const SizedBox(height: 12),

              // Swipeable Tutorial Slides with Full-Screen Smartphone Screenshots
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  physics: const ClampingScrollPhysics(),
                  itemCount: _slides.length,
                  onPageChanged: (index) {
                    setState(() => _currentPage = index);
                  },
                  itemBuilder: (context, index) {
                    final slide = _slides[index];
                    return Column(
                      children: [
                        // Full Screen Smartphone Device Screenshot
                        Expanded(
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              child: ScreenPreviewMockup(
                                type: slide.previewType,
                                isFullScreen: true,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Screen preview label badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: slide.accentColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            slide.badgeText,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: slide.accentColor,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),

                        // Title
                        Text(
                          slide.title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),

                        // Subtitle
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            slide.subtitle,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.4,
                              color: textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    );
                  },
                ),
              ),

              // Bottom indicators & Navigation
              Column(
                children: [
                  // Dot indicators
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_slides.length, (index) {
                      final isSelected = index == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: isSelected ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? GameTheme.primary
                              : (isDark
                                  ? GameTheme.darkSurfaceBorder
                                  : GameTheme.lightSurfaceBorder),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 20),

                  // Action Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        if (isLastPage) {
                          _finishTutorial(context);
                        } else {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                          );
                        }
                      },
                      child: Text(isLastPage ? 'GET STARTED' : 'CONTINUE'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TutorialSlide {
  final String title;
  final String subtitle;
  final String badgeText;
  final ScreenPreviewType previewType;
  final Color accentColor;

  const _TutorialSlide({
    required this.title,
    required this.subtitle,
    required this.badgeText,
    required this.previewType,
    required this.accentColor,
  });
}
