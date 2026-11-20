import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';
import '../../services/feedback_service.dart';

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark
        ? GameTheme.darkTextPrimary
        : GameTheme.lightTextPrimary;
    final textSecondary = isDark
        ? GameTheme.darkTextSecondary
        : GameTheme.lightTextSecondary;
    final hairlineColor = isDark
        ? GameTheme.darkSurfaceBorder
        : GameTheme.surfaceBorder;
    final textMuted = isDark
        ? GameTheme.darkTextMuted
        : GameTheme.lightTextMuted;

    return Scaffold(
      backgroundColor: isDark ? GameTheme.darkBackground : GameTheme.canvas,
      appBar: AppBar(
        backgroundColor: isDark ? GameTheme.darkBackground : GameTheme.canvas,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: textPrimary),
          tooltip: 'Back',
          onPressed: () {
            FeedbackService.lightTap();
            Navigator.pop(context);
          },
        ),
        title: Text(
          'Privacy Policy',
          style: TextStyle(
            fontFamily: GameTextStyles.displayFamily,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Effective Date: September 2026',
                style: TextStyle(
                  fontFamily: GameTextStyles.bodyFamily,
                  fontSize: 13,
                  color: textMuted,
                ),
              ),
              const SizedBox(height: 24),
              _buildTextSection(
                title: '1. Overview and Core Philosophy',
                content: 'Pawkets is built on privacy by design. Your habit logs and pet progress are stored locally first. If you use Cloud Vault or the leaderboard, the app sends only the minimal data needed for those features to Supabase.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                hairlineColor: hairlineColor,
              ),
              _buildTextSection(
                title: '2. Information We Store',
                content: 'Habit titles, completion timestamps, streaks, and pet progression stats are saved on your device using local storage. A Cloud Vault backup contains the profile, pet, and habit data you choose to back up. You can export or delete your local data at any time from Settings.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                hairlineColor: hairlineColor,
              ),
              _buildTextSection(
                title: '3. Online Leaderboards and Public Data',
                content: 'If you participate in weekly rankings, the app sends your display username, selected pet species, pet level, country code, and weekly XP total. Habit names and private routine details are never shared with or visible to the community.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                hairlineColor: hairlineColor,
              ),
              _buildTextSection(
                title: '4. In-App Payments and Billing',
                content: 'Pawkets currently has no subscriptions, in-app purchases, or paid paywalls. Optional rewarded ads may grant in-app rewards. We never collect or store financial credentials.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                hairlineColor: hairlineColor,
              ),
              _buildTextSection(
                title: '5. Contact and Data Management',
                content: 'You can export, restore, or delete your data from Settings. Optional diagnostics are sent only when the app is configured to use the project telemetry endpoint. For questions or support, contact help@pawkets.app.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                hairlineColor: hairlineColor,
                isLast: true,
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextSection({
    required String title,
    required String content,
    required Color textPrimary,
    required Color textSecondary,
    required Color hairlineColor,
    bool isLast = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontFamily: GameTextStyles.displayFamily,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              fontSize: 14,
              height: 1.6,
              color: textSecondary,
            ),
          ),
          if (!isLast) ...[
            const SizedBox(height: 24),
            Divider(color: hairlineColor, height: 1, thickness: 0.5),
          ],
        ],
      ),
    );
  }
}
