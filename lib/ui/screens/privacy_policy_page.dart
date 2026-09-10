import 'package:flutter/material.dart';
import '../../core/theme/game_theme.dart';

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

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
                    'Privacy Policy',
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
                title: '1. Overview and Core Philosophy',
                content:
                    'Pawkets is built on the principle of privacy by design. We believe personal habits, daily routines, and self-improvement data belong exclusively to you. Your habit logs are stored locally on your device.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                dividerColor: dividerColor,
              ),
              _buildTextSection(
                title: '2. Information We Store',
                content:
                    'All habit titles, completion timestamps, streaks, and pet progression stats are saved directly inside local device storage using SharedPreferences. This data remains on your physical hardware unless you choose to reset or export it.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                dividerColor: dividerColor,
              ),
              _buildTextSection(
                title: '3. Online Leaderboards and Public Data',
                content:
                    'If you participate in weekly expedition ranks, only non-sensitive public metadata is broadcast: your display username, selected pet species, companion level, and weekly habit XP total. Your specific habit names and private routines are never transmitted.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                dividerColor: dividerColor,
              ),
              _buildTextSection(
                title: '4. In-App Payments and Billing',
                content:
                    'Subscription transactions and lifetime passes are handled via certified payment platforms including Google Play Billing, Apple In-App Purchases, and local gateways (eSewa, Khalti, Fonepay). We do not collect or store financial credentials.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                dividerColor: dividerColor,
              ),
              _buildTextSection(
                title: '5. Contact and Data Management',
                content:
                    'You can wipe your local app data instantly at any time via the Settings menu. For questions or support, contact privacy@pawkets.app.',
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
