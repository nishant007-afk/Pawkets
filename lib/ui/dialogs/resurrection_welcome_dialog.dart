import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/game_theme.dart';
import '../../providers/app_providers.dart';
import '../../services/feedback_service.dart';
import '../widgets/pawkets_mascot.dart';
import '../widgets/tactile_widgets.dart';

/// Lapsed User Resurrection Dialog (PDF Page 2 & 4)
/// "Quit for months, and the code renames you... You're lapsed.
///  Come back, and you're resurrected, with a welcome back."
///
/// Welcomes users who return after 7+ or 30+ days of inactivity
/// with zero guilt, a free Streak Shield, and 20 Dewdrops for an easy first win.
class ResurrectionWelcomeDialog extends ConsumerWidget {
  final int daysAway;

  const ResurrectionWelcomeDialog({
    super.key,
    required this.daysAway,
  });

  static Future<void> show(BuildContext context, {required int daysAway}) {
    FeedbackService.levelUp();
    return GameTheme.showSmoothDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => ResurrectionWelcomeDialog(daysAway: daysAway),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = GameTheme.textPrimaryOf(isDark);
    final textSecondary = GameTheme.textSecondaryOf(isDark);
    final surface = GameTheme.surfaceOf(isDark);
    final border = GameTheme.borderOf(isDark);
    final primaryCol = GameTheme.primaryOf(isDark);

    final compact = MediaQuery.of(context).size.width < 360;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Container(
        padding: EdgeInsets.all(compact ? 16 : 24),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(GameRadius.xxl),
          border: Border.all(color: primaryCol.withValues(alpha: 0.5), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.18),
              blurRadius: 32,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        // Max-height + scroll so the dialog fits landscape/split-screen
        // instead of overflowing its non-scrollable Column.
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          child: SingleChildScrollView(
            child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Cheering Mascot
            const PawketsMascot(size: 72, mood: MascotMood.cheering),
            const SizedBox(height: 16),

            // Welcome Back Title
            Text(
              'Welcome Back, Pathfinder!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: GameTextStyles.displayFamily,
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 8),

            // Warm Forgiveness Subtitle
            Text(
              'In the sanctuary grove, every return is celebrated without guilt. Life gets busy, but your companion is thrilled to see you again.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: GameTextStyles.bodyFamily,
                fontSize: 13.5,
                height: 1.45,
                color: textSecondary,
              ),
            ),
            const SizedBox(height: 18),

            // Gift Box Container
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: GameTheme.surfaceElevatedOf(isDark),
                borderRadius: BorderRadius.circular(GameRadius.lg),
                border: Border.all(color: border, width: 0.8),
              ),
              child: Column(
                children: [
                  Text(
                    'RESURRECTION GIFT',
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: primaryCol,
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Wrap (not a spaceAround Row): the two gift items total
                  // ~285dp intrinsic width and overflowed at 320-360dp.
                  Wrap(
                    spacing: 16,
                    runSpacing: 10,
                    alignment: WrapAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: const Color(0xFF60A5FA).withValues(alpha: 0.16),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.shield_rounded,
                              size: 18,
                              color: Color(0xFF60A5FA),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '+1 Streak Shield',
                            style: TextStyle(
                              fontFamily: GameTextStyles.bodyFamily,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: const Color(0xFF38BDF8).withValues(alpha: 0.16),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.water_drop_rounded,
                              size: 18,
                              color: Color(0xFF38BDF8),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '+20 Dewdrops',
                            style: TextStyle(
                              fontFamily: GameTextStyles.bodyFamily,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Claim & Start Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: TactileButton(
                text: 'Claim & Start Fresh',
                icon: const Icon(Icons.arrow_forward_rounded, size: 16, color: Colors.white),
                onPressed: () {
                  ref.read(profileProvider.notifier).addStreakShield(1);
                  ref.read(profileProvider.notifier).addDewdrops(20);
                  FeedbackService.levelUp();
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      behavior: SnackBarBehavior.floating,
                      content: Text('Welcome-Back Gift added to your sanctuary pouch!'),
                      duration: Duration(seconds: 3),
                    ),
                  );
                },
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
