import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';
import '../../services/feedback_service.dart';

class TermsOfServicePage extends StatelessWidget {
  const TermsOfServicePage({super.key});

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
          'Terms of Service',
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
                title: '1. Acceptance of Terms',
                content: 'By downloading, accessing, or using Pawkets, you agree to be bound by these Terms of Service. If you do not agree to these terms, do not use the application.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                hairlineColor: hairlineColor,
              ),
              _buildTextSection(
                title: '2. Habit Tracking and Fair Play',
                content: 'Pawkets is engineered to promote healthy personal routines. Any unauthorized tampering with device system time or automated scripts to falsify leaderboard standings is strictly prohibited.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                hairlineColor: hairlineColor,
              ),
              _buildTextSection(
                title: '3. Free Features and Optional Rewards',
                content: 'Pawkets provides its core habit, pet, and companion features without subscriptions or paywalls. Optional rewarded ads may grant clearly labeled in-app rewards. Ads are never required to complete a habit.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                hairlineColor: hairlineColor,
              ),
              _buildTextSection(
                title: '4. Service Availability and Modifications',
                content: 'We continuously refine Pawkets. We reserve the right to modify, update, or improve features with appropriate notification to active users.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                hairlineColor: hairlineColor,
              ),
              _buildTextSection(
                title: '5. Limitation of Liability',
                content: 'Pawkets is provided as a productivity utility and motivational tool. The app does not provide clinical or medical health advice.',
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
