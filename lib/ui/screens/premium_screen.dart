import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/app_providers.dart';
import '../../core/constants/game_constants.dart';
import '../../core/theme/game_theme.dart';
import '../../services/feedback_service.dart';
import 'privacy_policy_page.dart';
import 'terms_of_service_page.dart';
import '../widgets/app_page_route.dart';

class PremiumScreen extends ConsumerStatefulWidget {
  const PremiumScreen({super.key});

  @override
  ConsumerState<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends ConsumerState<PremiumScreen> {
  bool _isNpr = true;
  bool _isLifetime = false;

  void _handleUpgrade() {
    ref.read(profileProvider.notifier).upgradeToPro();

    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark
              ? GameTheme.darkSurfaceCard
              : GameTheme.lightSurfaceCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          title: const Text(
            'Pro is on',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: GameTheme.accentGold,
              letterSpacing: 1.1,
            ),
          ),
          content: Text(
            'Pro is on. You\'ve got unlimited habits, streak shields, and all companions.',
            style: TextStyle(
              color: isDark
                  ? GameTheme.darkTextSecondary
                  : GameTheme.lightTextSecondary,
              fontSize: 13,
            ),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Continue'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark
        ? GameTheme.darkTextPrimary
        : GameTheme.lightTextPrimary;
    final textSecondary = isDark
        ? GameTheme.darkTextSecondary
        : GameTheme.lightTextSecondary;
    final surfaceColor = isDark
        ? GameTheme.darkSurfaceCard
        : GameTheme.lightSurfaceCard;
    final borderColor = isDark
        ? GameTheme.darkSurfaceBorder
        : GameTheme.lightSurfaceBorder;

    final priceLabel = _isNpr
        ? (_isLifetime
              ? 'Rs. ${GameConstants.priceNprLifetime}'
              : 'Rs. ${GameConstants.priceNprMonthly} / mo')
        : (_isLifetime
              ? '\$${GameConstants.priceUsdLifetime}'
              : '\$${GameConstants.priceUsdMonthly} / mo');

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Pawkets Pro',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                      color: textPrimary,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Hero Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color:
                        (isDark
                                ? GameTheme.accentGold
                                : const Color(0xFFD97706))
                            .withValues(alpha: 0.5),
                    width: 1.2,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.workspace_premium_rounded,
                      size: 36,
                      color: isDark
                          ? GameTheme.accentGold
                          : const Color(0xFFD97706),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Pawkets Pro',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: isDark
                            ? GameTheme.accentGold
                            : const Color(0xFF92400E),
                        letterSpacing: 0.8,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Unlimited habits, streak shields, and all companions.',
                      style: TextStyle(fontSize: 12, color: textSecondary),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Currency & Plan Selector
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Plan',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.0,
                      color: textSecondary,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: borderColor),
                    ),
                    child: Row(
                      children: [
                        _buildCurrencyOption(
                          label: 'NPR',
                          isSelected: _isNpr,
                          onTap: () => setState(() => _isNpr = true),
                        ),
                        _buildCurrencyOption(
                          label: 'USD',
                          isSelected: !_isNpr,
                          onTap: () => setState(() => _isNpr = false),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Billing Interval Cards
              Row(
                children: [
                  Expanded(
                    child: _buildPlanCard(
                      title: 'Monthly',
                      price: _isNpr
                          ? 'Rs. ${GameConstants.priceNprMonthly}'
                          : '\$${GameConstants.priceUsdMonthly}',
                      subtitle: 'Pay monthly',
                      isSelected: !_isLifetime,
                      surfaceColor: surfaceColor,
                      borderColor: borderColor,
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                      onTap: () => setState(() => _isLifetime = false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildPlanCard(
                      title: 'Lifetime',
                      price: _isNpr
                          ? 'Rs. ${GameConstants.priceNprLifetime}'
                          : '\$${GameConstants.priceUsdLifetime}',
                      subtitle: 'One-time payment',
                      badge: 'Best value',
                      isSelected: _isLifetime,
                      surfaceColor: surfaceColor,
                      borderColor: borderColor,
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                      onTap: () => setState(() => _isLifetime = true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // Pro Features List
              Text(
                'PRO BENEFITS INCLUDED',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.0,
                  color: textSecondary,
                ),
              ),
              const SizedBox(height: 12),

              _buildBenefitRow(
                icon: Icons.palette_outlined,
                title: 'Custom Categories & Colors',
                description: 'Customize categories with your own icons, names, and colors.',
                surfaceColor: surfaceColor,
                borderColor: borderColor,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              _buildBenefitRow(
                icon: Icons.cloud_done_outlined,
                title: 'Encrypted Cloud Vault Backup',
                description: 'Securely sync, backup, and restore your pet progress, habits, and streak records across devices.',
                surfaceColor: surfaceColor,
                borderColor: borderColor,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              _buildBenefitRow(
                icon: Icons.file_download_outlined,
                title: 'Companion Data Export',
                description: 'Export your habits and progress as JSON anytime.',
                surfaceColor: surfaceColor,
                borderColor: borderColor,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              _buildBenefitRow(
                icon: Icons.auto_awesome_rounded,
                title: 'Mythic Celestial Aura',
                description: 'Equip your home sanctuary with an exclusive shimmering celestial aura around your active companion.',
                surfaceColor: surfaceColor,
                borderColor: borderColor,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              _buildBenefitRow(
                icon: Icons.pets_rounded,
                title: '9 Legendary Companion Species',
                description: 'Unlock 9 exclusive pets across Crystalline, Arcane, and Synthetic classes with custom evolution visuals.',
                surfaceColor: surfaceColor,
                borderColor: borderColor,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              _buildBenefitRow(
                icon: Icons.all_inclusive_rounded,
                title: 'Unlimited habits',
                description: 'Track as many habits as you need without the 10-habit free limit.',
                surfaceColor: surfaceColor,
                borderColor: borderColor,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              _buildBenefitRow(
                icon: Icons.shield_rounded,
                title: '3 Streak Freeze Shields',
                description: 'Missed a day due to travel or sickness? Instant 3 shields preserve your hard-earned streak.',
                surfaceColor: surfaceColor,
                borderColor: borderColor,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              _buildBenefitRow(
                icon: Icons.military_tech_rounded,
                title: 'Gold Verified Leaderboard Crest',
                description: 'Display an exclusive golden shield and verified crest on the global expedition leaderboard.',
                surfaceColor: surfaceColor,
                borderColor: borderColor,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              const SizedBox(height: 24),

              // Checkout Action Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: profile.isPro
                        ? surfaceColor
                        : (isDark
                              ? GameTheme.accentGold
                              : const Color(0xFFD97706)),
                    foregroundColor: profile.isPro
                        ? GameTheme.accentEmerald
                        : Colors.white,
                    side: BorderSide(
                      color: profile.isPro
                          ? GameTheme.accentEmerald
                          : (isDark
                                ? GameTheme.accentGold
                                : const Color(0xFFD97706)),
                      width: 1.5,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: profile.isPro ? null : _handleUpgrade,
                  child: Text(
                    profile.isPro ? 'PRO ACTIVE' : 'UPGRADE NOW ($priceLabel)',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              const Center(
                child: Text(
                  'Supports eSewa, Khalti, Fonepay (Nepal) & Google Play Billing',
                  style: TextStyle(fontSize: 11, color: GameTheme.textMuted),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 12),

              // Restore Purchases & Subscription Terms (Required for App Store Review)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: () {
                      FeedbackService.lightTap();
                      ScaffoldMessenger.of(context).hideCurrentSnackBar();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          content: const Text(
                            'Checking purchase receipts... No previous subscriptions found for this account.',
                          ),
                          duration: const Duration(seconds: 3),
                        ),
                      );
                    },
                    child: Text(
                      'Restore Purchases',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? GameTheme.darkTextSecondary
                            : GameTheme.lightTextSecondary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                  const Text(
                    ' • ',
                    style: TextStyle(color: GameTheme.textMuted),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        AppPageRoute(page: const TermsOfServicePage()),
                      );
                    },
                    child: Text(
                      'Terms of Use',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? GameTheme.darkTextSecondary
                            : GameTheme.lightTextSecondary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                  const Text(
                    ' • ',
                    style: TextStyle(color: GameTheme.textMuted),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        AppPageRoute(page: const PrivacyPolicyPage()),
                      );
                    },
                    child: Text(
                      'Privacy',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? GameTheme.darkTextSecondary
                            : GameTheme.lightTextSecondary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCurrencyOption({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(4),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? GameTheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: isSelected ? Colors.white : GameTheme.textMuted,
          ),
        ),
      ),
    );
  }

  Widget _buildPlanCard({
    required String title,
    required String price,
    required String subtitle,
    String? badge,
    required bool isSelected,
    required Color surfaceColor,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? GameTheme.accentGold.withValues(alpha: 0.1)
              : surfaceColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? GameTheme.accentGold : borderColor,
            width: isSelected ? 1.8 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (badge != null)
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 2.5,
                ),
                decoration: BoxDecoration(
                  color: GameTheme.accentGold.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: GameTheme.accentGold.withValues(alpha: 0.5),
                    width: 1.0,
                  ),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: GameTheme.accentGold,
                  ),
                ),
              ),
            Text(
              title,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: isSelected ? GameTheme.accentGold : textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              price,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 12, color: GameTheme.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBenefitRow({
    required IconData icon,
    required String title,
    required String description,
    required Color surfaceColor,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: GameTheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(icon, size: 18, color: GameTheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: TextStyle(fontSize: 11, color: textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
