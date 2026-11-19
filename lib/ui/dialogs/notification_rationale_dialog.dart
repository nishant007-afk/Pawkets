import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';
import '../../services/feedback_service.dart';

/// Modal dialog explaining why notification permissions are valuable when the user denies them.
/// Respects the user's decision while clearly highlighting streak rescue and quiet digest benefits.
class NotificationRationaleDialog extends StatelessWidget {
  final String petName;
  final VoidCallback onAllowPressed;
  final VoidCallback onKeepDisabled;

  const NotificationRationaleDialog({
    super.key,
    required this.petName,
    required this.onAllowPressed,
    required this.onKeepDisabled,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = GameTheme.surfaceOf(isDark);
    final textPri = GameTheme.textPrimaryOf(isDark);
    final textSec = GameTheme.textSecondaryOf(isDark);
    final border = GameTheme.borderOf(isDark);
    final primary = GameTheme.primaryOf(isDark);
    final primaryContainer = isDark
        ? GameTheme.darkPrimaryContainer
        : GameTheme.primaryContainer;

    final displayName = petName.trim().isNotEmpty ? petName.trim() : 'Luna';

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 390),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: border, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.12),
              blurRadius: 28,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Bell Header Badge
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: primaryContainer,
                shape: BoxShape.circle,
                border: Border.all(
                  color: primary.withValues(alpha: 0.35),
                  width: 1.5,
                ),
              ),
              child: Center(
                child: Icon(
                  Icons.notifications_active_rounded,
                  color: primary,
                  size: 28,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Dialog Title
            Text(
              'Keep $displayName\'s Streak Safe',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: GameTextStyles.displayFamily,
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: textPri,
              ),
            ),
            const SizedBox(height: 8),

            // Subtitle
            Text(
              'Without notifications, your companion cannot remind you when daily habits are still open or when your streak is at risk.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: GameTextStyles.bodyFamily,
                fontSize: 13.5,
                height: 1.5,
                color: textSec,
              ),
            ),
            const SizedBox(height: 20),

            // Benefit Row 1: Streak Rescue
            _buildBenefitRow(
              icon: Icons.shield_outlined,
              iconColor: GameTheme.accentAmber,
              title: 'Streak Rescue Alert',
              description:
                  'A single alert before midnight only if habits are unfinished.',
              textPri: textPri,
              textSec: textSec,
              isDark: isDark,
            ),
            const SizedBox(height: 12),

            // Benefit Row 2: One Quiet Summary
            _buildBenefitRow(
              icon: Icons.wb_twilight_rounded,
              iconColor: primary,
              title: 'Quiet Daily Digest',
              description:
                  'Exactly one peaceful evening reminder. Zero spam, zero noise.',
              textPri: textPri,
              textSec: textSec,
              isDark: isDark,
            ),
            const SizedBox(height: 24),

            // Primary Action: Allow / Settings
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  FeedbackService.lightTap();
                  onAllowPressed();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Allow Notifications',
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Secondary Action: Keep Off
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () {
                  FeedbackService.lightTap();
                  onKeepDisabled();
                },
                style: TextButton.styleFrom(
                  foregroundColor: textSec,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text(
                  'Keep Disabled',
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBenefitRow({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String description,
    required Color textPri,
    required Color textSec,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1F2521) : const Color(0xFFF2F5F0),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: textPri,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 12,
                    height: 1.4,
                    color: textSec,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
