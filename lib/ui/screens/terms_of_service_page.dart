import 'package:flutter/material.dart';
import '../../core/theme/game_theme.dart';

class TermsOfServicePage extends StatelessWidget {
  const TermsOfServicePage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary;
    final textSecondary = isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary;
    final dividerColor = isDark ? GameTheme.darkSurfaceBorder : GameTheme.lightSurfaceBorder;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Terms of Service',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                      color: textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Effective Date: September 2026',
                style: TextStyle(fontSize: 12, color: GameTheme.textMuted),
              ),
              const SizedBox(height: 24),
              _buildTextSection(
                title: '1. Acceptance of Terms',
                content:
                    'By downloading, accessing, or using Pawkets, you agree to be bound by these Terms of Service. If you do not agree to these terms, do not use the application.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                dividerColor: dividerColor,
              ),
              _buildTextSection(
                title: '2. Habit Tracking and Fair Play',
                content:
                    'Pawkets is engineered to promote healthy personal routines. Any unauthorized tampering with device system time or automated scripts to falsify leaderboard standings is strictly prohibited.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                dividerColor: dividerColor,
              ),
              _buildTextSection(
                title: '3. Pro Subscriptions and Lifetime Passes',
                content:
                    'The free tier permits tracking up to 10 active habits. Pro access removes habit limits, unlocks exclusive pet species, and provides streak shields. Subscriptions renew automatically unless canceled at least 24 hours before the end of the billing period.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                dividerColor: dividerColor,
              ),
              _buildTextSection(
                title: '4. Service Availability and Modifications',
                content:
                    'We continuously refine Pawkets. We reserve the right to modify, update, or discontinue features with appropriate notification to active users.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                dividerColor: dividerColor,
              ),
              _buildTextSection(
                title: '5. Limitation of Liability',
                content:
                    'Pawkets is provided as a productivity utility and motivational tool. The app does not provide clinical or medical health advice.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                dividerColor: dividerColor,
                isLast: true,
              ),
              const SizedBox(height: 32),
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
    required Color dividerColor,
    bool isLast = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: TextStyle(
              fontSize: 13,
              height: 1.6,
              color: textSecondary,
            ),
          ),
          if (!isLast) ...[
            const SizedBox(height: 20),
            Divider(color: dividerColor, height: 1, thickness: 1),
          ],
        ],
      ),
    );
  }
}
