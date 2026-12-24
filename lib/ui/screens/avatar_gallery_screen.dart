import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/game_theme.dart';
import '../../models/shop_item.dart';
import '../../providers/app_providers.dart';
import '../../services/ad_service.dart';
import '../../services/feedback_service.dart';
import '../widgets/user_avatar_badge.dart';

class AvatarGalleryScreen extends ConsumerWidget {
  final String selectedPresetId;

  const AvatarGalleryScreen({super.key, required this.selectedPresetId});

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

  void _handleLockedTap(
    BuildContext context,
    WidgetRef ref,
    SanctuaryShopItem item,
  ) {
    final profile = ref.read(profileProvider);
    if (item.adLocked) {
      AdService.showRewardedAd(
        onRewardEarned: (_, _) {
          if (!context.mounted) return;
          ref.read(profileProvider.notifier).unlockWithAd(item.id);
          FeedbackService.levelUp();
          _showMsg(context, '${item.title} unlocked!');
          Navigator.pop(context, item.avatarPresetId);
        },
        onAdFailed: (err) {
          if (context.mounted) _showMsg(context, err);
        },
      );
      return;
    }

    if (profile.dewdrops < item.dewdropCost) {
      _showMsg(
        context,
        'Need ${item.dewdropCost - profile.dewdrops} more Dewdrops to unlock ${item.title}.',
      );
      return;
    }

    final ok = ref
        .read(profileProvider.notifier)
        .purchaseWithDewdrops(item.id, item.dewdropCost);
    if (ok) {
      FeedbackService.levelUp();
      _showMsg(context, '${item.title} unlocked!');
      Navigator.pop(context, item.avatarPresetId);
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

    Widget buildGrid(List<AvatarPresetOption> items) {
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 14,
          crossAxisSpacing: 12,
          childAspectRatio: 0.74,
        ),
        itemBuilder: (context, idx) {
          final preset = items[idx];
          final shopItem = SanctuaryShopCatalog.findByAvatarPreset(preset.id);
          final isLocked =
              shopItem != null && !profile.isShopItemUnlocked(shopItem.id);
          final isSelected = selectedPresetId == preset.id;

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              FeedbackService.lightTap();
              if (isLocked) {
                _handleLockedTap(context, ref, shopItem);
              } else {
                Navigator.pop(context, preset.id);
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? GameTheme.selectedCardFill(isDark)
                    : GameTheme.surfaceElevatedOf(isDark),
                borderRadius: BorderRadius.circular(GameRadius.lg),
                border: Border.all(
                  color: isSelected ? primaryCol : border,
                  width: isSelected ? 1.6 : 0.9,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Opacity(
                        opacity: isLocked ? 0.55 : 1.0,
                        child: UserAvatarBadge(presetId: preset.id, size: 48),
                      ),
                      if (isLocked)
                        Positioned(
                          right: -4,
                          bottom: -2,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: shopItem.adLocked
                                  ? GameTheme.amberText(isDark)
                                  : primaryCol,
                              borderRadius: BorderRadius.circular(
                                GameRadius.pill,
                              ),
                            ),
                            child: Text(
                              shopItem.adLocked
                                  ? 'Ad'
                                  : '${shopItem.dewdropCost}',
                              style: const TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    preset.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 11.5,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isSelected ? primaryCol : tp,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    }

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: tp),
          tooltip: 'Back',
          onPressed: () {
            FeedbackService.lightTap();
            Navigator.pop(context);
          },
        ),
        title: Text(
          'Choose Avatar',
          style: TextStyle(
            fontFamily: GameTextStyles.displayFamily,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: tp,
          ),
        ),
        centerTitle: false,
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
                'STARTER EMBLEMS',
                style: TextStyle(
                  fontFamily: GameTextStyles.monoFamily,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: ts,
                ),
              ),
              const SizedBox(height: 12),
              buildGrid(UserAvatarBadge.presets),
              const SizedBox(height: 24),
              Text(
                'PREMIUM & SEASONAL',
                style: TextStyle(
                  fontFamily: GameTextStyles.monoFamily,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: ts,
                ),
              ),
              const SizedBox(height: 12),
              buildGrid(UserAvatarBadge.premiumPresets),
            ],
          ),
        ),
      ),
    );
  }
}
