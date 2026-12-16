import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/game_theme.dart';
import '../../models/shop_item.dart';
import '../../models/user_profile.dart';
import '../../providers/app_providers.dart';
import '../../services/ad_service.dart';
import '../../services/feedback_service.dart';
import '../widgets/user_avatar_badge.dart';

class SanctuaryShopScreen extends ConsumerStatefulWidget {
  final bool isTab;

  const SanctuaryShopScreen({super.key, this.isTab = false});

  @override
  ConsumerState<SanctuaryShopScreen> createState() =>
      _SanctuaryShopScreenState();
}

class _SanctuaryShopScreenState extends ConsumerState<SanctuaryShopScreen> {
  int _selectedFilter = 0; // 0: All, 1: Perks & Supplies, 2: Avatars
  bool _isProcessingAction = false;

  void _showMsg(BuildContext context, String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(GameRadius.sm),
          ),
          content: Text(msg),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  void _handleAdUnlock(SanctuaryShopItem item) {
    if (_isProcessingAction) return;
    _isProcessingAction = true;
    FeedbackService.lightTap();
    AdService.showRewardedAd(
      onRewardEarned: (_, _) {
        _isProcessingAction = false;
        if (!mounted) return;
        if (item.id == 'reward_treat_box') {
          ref.read(petProvider.notifier).earnTreats(60);
          _showMsg(context, '+60 Food Treats added to your pet\'s food bowl!');
        } else if (item.id == 'reward_dewdrop_pouch') {
          ref.read(profileProvider.notifier).unlockWithAd(item.id);
          _showMsg(context, '+25 Dewdrops added to your pouch!');
        } else {
          ref.read(profileProvider.notifier).unlockWithAd(item.id);
          _showMsg(context, '${item.title} unlocked!');
        }
        FeedbackService.levelUp();
      },
      onAdClosed: () {
        _isProcessingAction = false;
      },
      onAdFailed: (err) {
        _isProcessingAction = false;
        if (mounted) _showMsg(context, err);
      },
    );
  }

  /// Review-before-buy sheet (checkout pattern): item, cost, and the
  /// balance afterwards, with the confirm disabled when unaffordable.
  void _handleDewdropBuy(UserProfile profile, SanctuaryShopItem item) {
    if (_isProcessingAction) return;
    FeedbackService.lightTap();
    final insufficient = profile.dewdrops < item.dewdropCost;
    final balanceAfter = profile.dewdrops - item.dewdropCost;
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        final sheetIsDark =
            Theme.of(sheetContext).brightness == Brightness.dark;
        Widget summaryRow(String label, String value, {Color? valueColor}) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 13,
                    color: GameTheme.textSecondaryOf(sheetIsDark),
                  ),
                ),
                Text(
                  value,
                  style: TextStyle(
                    fontFamily: GameTextStyles.monoFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: valueColor ?? GameTheme.textPrimaryOf(sheetIsDark),
                  ),
                ),
              ],
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: Theme.of(sheetContext).dividerColor,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Confirm purchase',
                style: TextStyle(
                  fontFamily: GameTextStyles.displayFamily,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: GameTheme.textPrimaryOf(sheetIsDark),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                item.title,
                style: TextStyle(
                  fontFamily: GameTextStyles.bodyFamily,
                  fontSize: 13.5,
                  color: GameTheme.textSecondaryOf(sheetIsDark),
                ),
              ),
              const SizedBox(height: 12),
              summaryRow('Cost', '${item.dewdropCost} Dewdrops'),
              summaryRow(
                'Balance after',
                '$balanceAfter Dewdrops',
                valueColor: insufficient
                    ? GameTheme.accentRuby
                    : null,
              ),
              if (insufficient) ...[
                const SizedBox(height: 8),
                Text(
                  'Need ${item.dewdropCost - profile.dewdrops} more Dewdrops. Complete daily habits or claim a Dewdrop Pouch!',
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: GameTheme.accentRuby,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: insufficient
                    ? null
                    : () {
                        Navigator.pop(sheetContext);
                        _executePurchase(profile, item);
                      },
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(GameRadius.lg),
                  ),
                ),
                child: const Text('Confirm purchase'),
              ),
            ],
          ),
        );
      },
    );
  }

  void _executePurchase(UserProfile profile, SanctuaryShopItem item) {
    if (_isProcessingAction) return;
    _isProcessingAction = true;
    Future.delayed(const Duration(milliseconds: 350), () {
      _isProcessingAction = false;
    });
    FeedbackService.lightTap();
    if (item.id == 'perk_streak_shield' && profile.streakShields >= 5) {
      _showMsg(context, 'You already hold the maximum of 5 Streak Shields.');
      return;
    }
    if (profile.dewdrops < item.dewdropCost) {
      _showMsg(
        context,
        'Need ${item.dewdropCost - profile.dewdrops} more Dewdrops. Complete daily habits or claim a Dewdrop Pouch!',
      );
      return;
    }
    final ok = ref
        .read(profileProvider.notifier)
        .purchaseWithDewdrops(
          item.id,
          item.dewdropCost,
          isConsumable: item.isConsumable,
        );
    if (ok) {
      if (item.id == 'reward_treat_box') {
        ref.read(petProvider.notifier).earnTreats(60);
        _showMsg(context, '+60 Food Treats added to your pet\'s bowl!');
      } else {
        _showMsg(context, '${item.title} unlocked!');
      }
      FeedbackService.levelUp();
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = GameTheme.canvasOf(isDark);
    final tp = GameTheme.textPrimaryOf(isDark);
    final ts = GameTheme.textSecondaryOf(isDark);
    final border = GameTheme.borderOf(isDark);
    final primaryCol = GameTheme.primaryOf(isDark);
    final onPrimaryCol = GameTheme.onPrimaryOf(isDark);

    final allItems = SanctuaryShopCatalog.items;
    final perkItems = allItems
        .where((i) => i.category != ShopItemCategory.avatar)
        .toList();
    final avatarItems = allItems
        .where((i) => i.category == ShopItemCategory.avatar)
        .toList();

    final filteredItems = switch (_selectedFilter) {
      1 => perkItems,
      2 => avatarItems,
      _ => allItems,
    };

    final canPop = !widget.isTab && Navigator.canPop(context);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        leading: canPop
            ? IconButton(
                icon: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 20,
                  color: tp,
                ),
                tooltip: 'Back',
                onPressed: () {
                  FeedbackService.lightTap();
                  Navigator.pop(context);
                },
              )
            : null,
        title: Text(
          'Sanctuary Shop',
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
        bottom: false,
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            GameTheme.navBarClearance(context),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 6),

              // ── CATEGORY FILTER CHIPS ──────────────────────────────────
              Row(
                children: [
                  _buildFilterChip(
                    'All (${allItems.length})',
                    0,
                    isDark,
                    primaryCol,
                    onPrimaryCol,
                    border,
                    ts,
                  ),
                  const SizedBox(width: 8),
                  _buildFilterChip(
                    'Perks & Supplies',
                    1,
                    isDark,
                    primaryCol,
                    onPrimaryCol,
                    border,
                    ts,
                  ),
                  const SizedBox(width: 8),
                  _buildFilterChip(
                    'Avatars',
                    2,
                    isDark,
                    primaryCol,
                    onPrimaryCol,
                    border,
                    ts,
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // ── PRODUCT CARDS ──────────────────────────────────────────
              for (int i = 0; i < filteredItems.length; i++) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: GameTheme.surfaceOf(isDark),
                    borderRadius: BorderRadius.circular(GameRadius.lg),
                    border: Border.all(color: border, width: 0.8),
                  ),
                  child: _buildShopRow(
                    profile: profile,
                    item: filteredItems[i],
                    isDark: isDark,
                    tp: tp,
                    ts: ts,
                    primaryCol: primaryCol,
                    onPrimaryCol: onPrimaryCol,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(
    String label,
    int index,
    bool isDark,
    Color primaryCol,
    Color onPrimaryCol,
    Color border,
    Color ts,
  ) {
    final selected = _selectedFilter == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          FeedbackService.lightTap();
          setState(() => _selectedFilter = index);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? primaryCol : (GameTheme.surfaceOf(isDark)),
            borderRadius: BorderRadius.circular(GameRadius.pill),
            border: Border.all(
              color: selected ? primaryCol : border,
              width: 0.8,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: selected ? onPrimaryCol : ts,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShopRow({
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
    // Shorten the ad button label at large text scales so the row's
    // minimum width stays within narrow screens (icon keeps it clear).
    final shortAdLabel =
        MediaQuery.textScalerOf(context).scale(16) / 16 >= 1.4;
    final isEquipped =
        item.avatarPresetId != null &&
        profile.avatarPreset == item.avatarPresetId;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          if (item.avatarPresetId != null)
            UserAvatarBadge(presetId: item.avatarPresetId!, size: 48)
          else
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: GameTheme.primarySurfaceOf(isDark),
                shape: BoxShape.circle,
              ),
              child: Icon(item.icon, color: primaryCol, size: 24),
            ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
                ref
                    .read(profileProvider.notifier)
                    .updateProfileDetails(avatarPreset: item.avatarPresetId);
                _showMsg(context, '${item.title} equipped!');
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: primaryCol,
                side: BorderSide(color: primaryCol),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(GameRadius.pill),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
              ),
              child: const Text(
                'Equip',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            )
          else if (item.adLocked)
            TextButton.icon(
              onPressed: () => _handleAdUnlock(item),
              icon: Icon(
                Icons.play_circle_outline_rounded,
                size: 15,
                color: GameTheme.amberText(isDark),
              ),
              label: Text(
                shortAdLabel ? 'Ad' : 'Watch Ad',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: GameTheme.amberText(isDark),
                ),
              ),
              style: TextButton.styleFrom(
                backgroundColor: GameTheme.amberFill(isDark),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(GameRadius.pill),
                  side: BorderSide(
                    color: GameTheme.amberBorder(isDark)
                        .withValues(alpha: 0.45),
                  ),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
              ),
            )
          else
            TextButton.icon(
              onPressed: () => _handleDewdropBuy(profile, item),
              icon: Icon(
                Icons.water_drop_rounded,
                size: 14,
                color: profile.dewdrops >= item.dewdropCost ? primaryCol : ts,
              ),
              label: Text(
                '${item.dewdropCost}',
                style: TextStyle(
                  fontFamily: GameTextStyles.monoFamily,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: profile.dewdrops >= item.dewdropCost ? primaryCol : ts,
                ),
              ),
              style: TextButton.styleFrom(
                backgroundColor: profile.dewdrops >= item.dewdropCost
                    ? GameTheme.primarySurfaceOf(isDark)
                    : GameTheme.surfaceElevatedOf(isDark),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(GameRadius.pill),
                  side: BorderSide(
                    color: profile.dewdrops >= item.dewdropCost
                        ? primaryCol.withValues(alpha: 0.35)
                        : GameTheme.borderOf(isDark),
                  ),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
