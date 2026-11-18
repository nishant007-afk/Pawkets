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
    SanctuaryShopItem(
      id: 'avatar_aurora',
      title: 'Northern Lights',
      description: 'Shimmering celestial aurora crest for deep focus.',
      category: ShopItemCategory.avatar,
      icon: Icons.flare_rounded,
      dewdropCost: 120,
      avatarPresetId: 'aurora',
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
    SanctuaryShopItem(
      id: 'avatar_zen',
      title: 'Zen Bonsai',
      description: 'Peaceful evergreen sanctuary spirit. Watch a short ad to unlock.',
      category: ShopItemCategory.avatar,
      icon: Icons.forest_rounded,
      adLocked: true,
      avatarPresetId: 'zen',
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
      id: 'reward_treat_box',
      title: 'Companion Treat Basket (+60)',
      description: 'Instant +60 food treats to feed and level up your companion.',
      category: ShopItemCategory.reward,
      icon: Icons.bakery_dining_rounded,
      dewdropCost: 40,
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
    SanctuaryShopItem(
      id: 'perk_sunstone',
      title: 'Sunstone Habit Charm',
      description: 'Golden sanctuary blessing to inspire your daily rituals.',
      category: ShopItemCategory.perk,
      icon: Icons.wb_sunny_rounded,
      dewdropCost: 75,
    ),
  ];

  static SanctuaryShopItem? findByAvatarPreset(String presetId) {
    for (final item in items) {
      if (item.avatarPresetId == presetId) return item;
    }
    return null;
  }
}
