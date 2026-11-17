import 'package:flutter/material.dart';

enum ShopItemCategory { avatar, perk, reward }

class SanctuaryShopItem {
  final String id;
  final String title;
  final String description;
  final ShopItemCategory category;
  final IconData icon;
  final int dewdropCost;
  final bool adLocked;
  final bool isConsumable;
  final String? avatarPresetId;

  const SanctuaryShopItem({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.icon,
    this.dewdropCost = 0,
    this.adLocked = false,
    this.isConsumable = false,
    this.avatarPresetId,
  });
}

class SanctuaryShopCatalog {
  SanctuaryShopCatalog._();

  static const List<SanctuaryShopItem> items = [
    // ── Premium Avatars (Dewdrop-unlocked) ───────────────────────────────
    SanctuaryShopItem(
      id: 'avatar_lotus',
      title: 'Golden Lotus',
      description: 'Serene botanical bloom emblem for your profile.',
      category: ShopItemCategory.avatar,
      icon: Icons.spa_rounded,
      dewdropCost: 60,
      avatarPresetId: 'lotus',
    ),
    SanctuaryShopItem(
      id: 'avatar_starlight',
      title: 'Starlight Crest',
      description: 'Quiet twilight star emblem for night owls.',
      category: ShopItemCategory.avatar,
      icon: Icons.star_rounded,
      dewdropCost: 80,
      avatarPresetId: 'starlight',
    ),
    SanctuaryShopItem(
      id: 'avatar_crown',
      title: 'Forest Crown',
      description: 'Warm sage & honey sanctuary crest.',
      category: ShopItemCategory.avatar,
      icon: Icons.workspace_premium_rounded,
      dewdropCost: 100,
      avatarPresetId: 'crown',
    ),

    // ── Premium Avatars (Ad-locked) ──────────────────────────────────────
    SanctuaryShopItem(
      id: 'avatar_solstice',
      title: 'Winter Solstice',
      description: 'Seasonal frost crystal emblem. Watch a short ad to unlock.',
      category: ShopItemCategory.avatar,
      icon: Icons.ac_unit_rounded,
      adLocked: true,
      avatarPresetId: 'solstice',
    ),
    SanctuaryShopItem(
      id: 'avatar_ember',
      title: 'Festive Ember',
      description: 'Cozy holiday hearth emblem. Watch a short ad to unlock.',
      category: ShopItemCategory.avatar,
      icon: Icons.local_fire_department_rounded,
      adLocked: true,
      avatarPresetId: 'ember',
    ),

    // ── Sanctuary Perks & Dewdrop Pouch (Zero Leaderboard Impact) ────────
    SanctuaryShopItem(
      id: 'perk_streak_shield',
      title: 'Streak Shield',
      description: 'Protects your daily habit streak if you miss a day (max 5).',
      category: ShopItemCategory.perk,
      icon: Icons.shield_rounded,
      dewdropCost: 50,
      isConsumable: true,
    ),
    SanctuaryShopItem(
      id: 'reward_dewdrop_pouch',
      title: 'Dewdrop Pouch (+25)',
      description: 'Collect 25 bonus Dewdrops for cosmetic avatars & shields.',
      category: ShopItemCategory.reward,
      icon: Icons.water_drop_rounded,
      adLocked: true,
      isConsumable: true,
    ),
  ];

  static SanctuaryShopItem? findByAvatarPreset(String presetId) {
    for (final item in items) {
      if (item.avatarPresetId == presetId) return item;
    }
    return null;
  }
}
