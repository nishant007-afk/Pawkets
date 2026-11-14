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
                    'By using Pawkets, you agree to these terms. If you don\'t agree, please don\'t use the app.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                dividerColor: dividerColor,
              ),
              _buildTextSection(
                title: '2. Habit Tracking and Fair Play',
                content:
                    'Pawkets is here to help you build routines. Please don\'t tamper with device time or use scripts to fake progress or rankings.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                dividerColor: dividerColor,
              ),
              _buildTextSection(
                title: '3. Pro Subscriptions and Lifetime Passes',
                content:
                    'Free accounts can track up to 10 habits. Pro removes limits and unlocks extra companions and streak shields. Subscriptions renew unless canceled at least 24 hours before renewal.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                dividerColor: dividerColor,
              ),
              _buildTextSection(
                title: '4. Service Availability and Modifications',
                content:
                    'We\'re always improving Pawkets. Features may change over time, and we\'ll let active users know about important changes.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                dividerColor: dividerColor,
              ),
              _buildTextSection(
                title: '5. Limitation of Liability',
                content:
                    'Pawkets is a habit and motivation app, not medical advice.',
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
