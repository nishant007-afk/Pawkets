import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/game_theme.dart';
import '../../models/shop_item.dart';
import '../../models/user_profile.dart';
import '../../providers/app_providers.dart';
import '../../services/ad_service.dart';
import '../../services/feedback_service.dart';
import '../widgets/user_avatar_badge.dart';

class SanctuaryShopScreen extends ConsumerWidget {
  const SanctuaryShopScreen({super.key});

  void _showMsg(BuildContext context, String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(msg),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  void _handleAdUnlock(
    BuildContext context,
    WidgetRef ref,
    SanctuaryShopItem item,
  ) {
    FeedbackService.lightTap();
    AdService.showRewardedAd(
      onRewardEarned: (_, __) {
        if (!context.mounted) return;
        ref.read(profileProvider.notifier).unlockWithAd(item.id);
        FeedbackService.levelUp();
        _showMsg(
          context,
          item.id == 'reward_dewdrop_pouch'
              ? '+25 Dewdrops added to your pouch!'
              : '${item.title} unlocked!',
        );
      },
      onAdFailed: (err) {
        if (context.mounted) _showMsg(context, err);
      },
    );
  }

  void _handleDewdropBuy(
    BuildContext context,
    WidgetRef ref,
    UserProfile profile,
    SanctuaryShopItem item,
  ) {
    FeedbackService.lightTap();
    if (item.id == 'perk_streak_shield' && profile.streakShields >= 5) {
      _showMsg(context, 'You already hold the maximum of 5 Streak Shields.');
      return;
    }
    if (profile.dewdrops < item.dewdropCost) {
      _showMsg(
        context,
        'Need ${item.dewdropCost - profile.dewdrops} more Dewdrops. Complete habits or open a Dewdrop Pouch!',
      );
      return;
    }
    final ok = ref.read(profileProvider.notifier).purchaseWithDewdrops(
          item.id,
          item.dewdropCost,
          isConsumable: item.isConsumable,
        );
    if (ok) {
      FeedbackService.levelUp();
      _showMsg(context, '${item.title} unlocked!');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = GameTheme.canvasOf(isDark);
    final tp = GameTheme.textPrimaryOf(isDark);
    final ts = GameTheme.textSecondaryOf(isDark);
    final border = GameTheme.borderOf(isDark);
    final primaryCol = GameTheme.primaryOf(isDark);
    final onPrimaryCol = GameTheme.onPrimaryOf(isDark);

    final avatarItems = SanctuaryShopCatalog.items
        .where((i) => i.category == ShopItemCategory.avatar)
        .toList();
    final perkItems = SanctuaryShopCatalog.items
        .where((i) => i.category != ShopItemCategory.avatar)
        .toList();

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          color: tp,
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Sanctuary Shop',
          style: TextStyle(
            fontFamily: GameTextStyles.displayFamily,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: tp,
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
            decoration: BoxDecoration(
              color: GameTheme.primarySurfaceOf(isDark),
              borderRadius: BorderRadius.circular(GameRadius.pill),
              border: Border.all(
                color: primaryCol.withValues(alpha: 0.35),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.water_drop_rounded, size: 15, color: primaryCol),
                const SizedBox(width: 5),
                Text(
                  '${profile.dewdrops}',
                  style: TextStyle(
                    fontFamily: GameTextStyles.monoFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: primaryCol,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Earn +5 Dewdrops for every daily habit you complete. Shop items are cosmetic or protective and never affect Leaderboard XP.',
                style: TextStyle(
                  fontFamily: GameTextStyles.bodyFamily,
                  fontSize: 12.5,
                  height: 1.45,
                  color: ts,
                ),
              ),
              const SizedBox(height: 20),

              _sectionHeader('PERKS & DEWDROPS', ts),
              const SizedBox(height: 6),
              Divider(height: 1, thickness: 0.6, color: border),
              for (final item in perkItems) ...[
                _buildShopRow(
                  context: context,
                  ref: ref,
                  profile: profile,
                  item: item,
                  isDark: isDark,
                  tp: tp,
                  ts: ts,
                  primaryCol: primaryCol,
                  onPrimaryCol: onPrimaryCol,
                ),
                Divider(height: 1, thickness: 0.6, color: border),
              ],

              const SizedBox(height: 24),

              _sectionHeader('PREMIUM AVATARS', ts),
              const SizedBox(height: 6),
              Divider(height: 1, thickness: 0.6, color: border),
              for (final item in avatarItems) ...[
                _buildShopRow(
                  context: context,
                  ref: ref,
                  profile: profile,
                  item: item,
                  isDark: isDark,
                  tp: tp,
                  ts: ts,
                  primaryCol: primaryCol,
                  onPrimaryCol: onPrimaryCol,
                ),
                Divider(height: 1, thickness: 0.6, color: border),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader(String title, Color ts) {
    return Text(
      title,
      style: TextStyle(
        fontFamily: GameTextStyles.bodyFamily,
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.6,
        color: ts,
      ),
    );
  }

  Widget _buildShopRow({
    required BuildContext context,
    required WidgetRef ref,
    required UserProfile profile,
    required SanctuaryShopItem item,
    required bool isDark,
    required Color tp,
    required Color ts,
    required Color primaryCol,
    required Color onPrimaryCol,
  }) {
    final isUnlocked =
        !item.isConsumable && profile.isShopItemUnlocked(item.id);
    final isEquipped =
        item.avatarPresetId != null && profile.avatarPreset == item.avatarPresetId;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          if (item.avatarPresetId != null)
            UserAvatarBadge(presetId: item.avatarPresetId!, size: 46)
          else
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: GameTheme.primarySurfaceOf(isDark),
                shape: BoxShape.circle,
              ),
              child: Icon(item.icon, color: primaryCol, size: 22),
            ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: tp,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.description,
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 12,
                    color: ts,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (isEquipped)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: GameTheme.completedRowFill(isDark),
                borderRadius: BorderRadius.circular(GameRadius.pill),
              ),
              child: Text(
                'Equipped',
                style: TextStyle(
                  fontFamily: GameTextStyles.bodyFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: GameTheme.forestOf(isDark),
                ),
              ),
            )
          else if (isUnlocked && item.avatarPresetId != null)
            OutlinedButton(
              onPressed: () {
                FeedbackService.lightTap();
                ref.read(profileProvider.notifier).updateProfileDetails(
                      avatarPreset: item.avatarPresetId,
                    );
                _showMsg(context, '${item.title} equipped!');
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: primaryCol,
                side: BorderSide(color: primaryCol),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(GameRadius.pill),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              ),
              child: const Text(
                'Equip',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            )
          else if (item.adLocked)
            ElevatedButton.icon(
              onPressed: () => _handleAdUnlock(context, ref, item),
              icon: const Icon(Icons.play_circle_outline_rounded, size: 15),
              label: const Text(
                'Watch Ad',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: GameTheme.amberText(isDark),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(GameRadius.pill),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            )
          else
            ElevatedButton.icon(
              onPressed: () => _handleDewdropBuy(context, ref, profile, item),
              icon: const Icon(Icons.water_drop_rounded, size: 14),
              label: Text(
                '${item.dewdropCost}',
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryCol,
                foregroundColor: onPrimaryCol,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(GameRadius.pill),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            ),
        ],
      ),
    );
  }
}
