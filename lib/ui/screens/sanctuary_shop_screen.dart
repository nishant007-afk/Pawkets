import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/game_theme.dart';
import '../../models/shop_item.dart';
import '../../models/user_profile.dart';
import '../../providers/app_providers.dart';
import '../../providers/pet_provider.dart';
import '../../services/ad_service.dart';
import '../../services/feedback_service.dart';
import '../widgets/pawkets_icons.dart';
import '../widgets/user_avatar_badge.dart';

class SanctuaryShopScreen extends ConsumerStatefulWidget {
  final bool isTab;

  const SanctuaryShopScreen({super.key, this.isTab = false});

  @override
  ConsumerState<SanctuaryShopScreen> createState() => _SanctuaryShopScreenState();
}

class _SanctuaryShopScreenState extends ConsumerState<SanctuaryShopScreen> {
  int _selectedFilter = 0; // 0: All, 1: Perks & Supplies, 2: Avatars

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
    FeedbackService.lightTap();
    AdService.showRewardedAd(
      onRewardEarned: (_, __) {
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
      onAdFailed: (err) {
        if (mounted) _showMsg(context, err);
      },
    );
  }

  void _handleDewdropBuy(UserProfile profile, SanctuaryShopItem item) {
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
    final ok = ref.read(profileProvider.notifier).purchaseWithDewdrops(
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
    final pet = ref.watch(petProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = GameTheme.canvasOf(isDark);
    final tp = GameTheme.textPrimaryOf(isDark);
    final ts = GameTheme.textSecondaryOf(isDark);
    final tm = GameTheme.textMutedOf(isDark);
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
                icon: Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: tp),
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
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── WALLET OVERVIEW BANNER ─────────────────────────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? GameTheme.darkSurfaceCard : Colors.white,
                  borderRadius: BorderRadius.circular(GameRadius.lg),
                  border: Border.all(color: border, width: 0.8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: primaryCol.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.water_drop_rounded,
                            color: primaryCol,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${profile.dewdrops} Dewdrops Available',
                                style: TextStyle(
                                  fontFamily: GameTextStyles.displayFamily,
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w700,
                                  color: tp,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Earn +5 for every habit ritual completed',
                                style: TextStyle(
                                  fontFamily: GameTextStyles.bodyFamily,
                                  fontSize: 12,
                                  color: ts,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Divider(height: 1, thickness: 0.6, color: border),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              PawketsIcon(
                                type: PawketsIconType.shield,
                                size: 16,
                                filled: profile.streakShields > 0,
                                color: profile.streakShields > 0
                                    ? GameTheme.primaryOf(isDark)
                                    : tm,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${profile.streakShields}/5 Shields',
                                style: TextStyle(
                                  fontFamily: GameTextStyles.bodyFamily,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: tp,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Row(
                            children: [
                              PawketsIcon(
                                type: PawketsIconType.treats,
                                size: 16,
                                filled: pet.availableFoodXp > 0,
                                color: pet.availableFoodXp > 0
                                    ? GameTheme.accentGold
                                    : tm,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${pet.availableFoodXp} Treats Stored',
                                style: TextStyle(
                                  fontFamily: GameTextStyles.bodyFamily,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: tp,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // ── CATEGORY FILTER CHIPS ──────────────────────────────────
              Row(
                children: [
                  _buildFilterChip('All (${allItems.length})', 0, isDark, primaryCol, onPrimaryCol, border, ts),
                  const SizedBox(width: 8),
                  _buildFilterChip('Perks & Supplies', 1, isDark, primaryCol, onPrimaryCol, border, ts),
                  const SizedBox(width: 8),
                  _buildFilterChip('Avatars', 2, isDark, primaryCol, onPrimaryCol, border, ts),
                ],
              ),

              const SizedBox(height: 18),

              // ── LISTING ITEMS ──────────────────────────────────────────
              for (int i = 0; i < filteredItems.length; i++) ...[
                if (i > 0) Divider(height: 1, thickness: 0.6, color: border),
                _buildShopRow(
                  profile: profile,
                  item: filteredItems[i],
                  isDark: isDark,
                  tp: tp,
                  ts: ts,
                  primaryCol: primaryCol,
                  onPrimaryCol: onPrimaryCol,
                ),
              ],

              const SizedBox(height: 24),

              // ── FAIR PLAY & SANCTUARY PROMISE ──────────────────────────
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: primaryCol.withValues(alpha: isDark ? 0.10 : 0.06),
                  borderRadius: BorderRadius.circular(GameRadius.md),
                  border: Border.all(
                    color: primaryCol.withValues(alpha: 0.2),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline_rounded, size: 18, color: primaryCol),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Sanctuary shop items are cosmetic, motivational, and protective. Leaderboard standing is earned strictly through real habit consistency.',
                        style: TextStyle(
                          fontFamily: GameTextStyles.bodyFamily,
                          fontSize: 11.5,
                          height: 1.4,
                          color: ts,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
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
            color: selected
                ? primaryCol
                : (isDark ? GameTheme.darkSurfaceCard : Colors.white),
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
    final isEquipped =
        item.avatarPresetId != null && profile.avatarPreset == item.avatarPresetId;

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
              onPressed: () => _handleAdUnlock(item),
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
              onPressed: () => _handleDewdropBuy(profile, item),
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
