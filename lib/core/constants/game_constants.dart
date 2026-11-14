import 'package:flutter/material.dart';

enum EggType {
  organic,
  crystalline,
  arcane,
  synthetic,
}

enum RankTier {
  bronze(displayName: 'Bronze', minXp: 0, accentColor: Color(0xFFCD7F32)),
  silver(displayName: 'Silver', minXp: 250, accentColor: Color(0xFF94A3B8)),
  gold(displayName: 'Gold', minXp: 700, accentColor: Color(0xFFF59E0B)),
  platinum(displayName: 'Platinum', minXp: 1500, accentColor: Color(0xFF06B6D4)),
  diamond(displayName: 'Diamond', minXp: 3000, accentColor: Color(0xFF8B5CF6)),
  mythic(displayName: 'Mythic', minXp: 6000, accentColor: Color(0xFFEC4899));

  const RankTier({required this.displayName, required this.minXp, required this.accentColor});
  final String displayName;
  final int minXp;
  final Color accentColor;

  static RankTier fromXp(int xp) {
    if (xp >= mythic.minXp) return mythic;
    if (xp >= diamond.minXp) return diamond;
    if (xp >= platinum.minXp) return platinum;
    if (xp >= gold.minXp) return gold;
    if (xp >= silver.minXp) return silver;
    return bronze;
  }
}

enum PetSpecies {
  redPanda(
    id: 'red_panda',
    name: 'Red Panda',
    origin: 'Himalayan Ridge',
    baseColor: Color(0xFFC86446),
    secondaryColor: Color(0xFFF4EAE1),
    eggType: EggType.organic,
    isPremium: false,
  ),
  forestFox(
    id: 'forest_fox',
    name: 'Forest Fox',
    origin: 'Silverwood Vale',
    baseColor: Color(0xFFD97F38),
    secondaryColor: Color(0xFFF5EDE3),
    eggType: EggType.organic,
    isPremium: false,
  ),
  snowLeopard(
    id: 'snow_leopard',
    name: 'Snow Leopard',
    origin: 'Frostpeak Range',
    baseColor: Color(0xFF90A4AE),
    secondaryColor: Color(0xFFF2F7FA),
    eggType: EggType.crystalline,
    isPremium: false,
  ),
  ironBear(
    id: 'iron_bear',
    name: 'Iron Bear',
    origin: 'Stonehollow Cliffs',
    baseColor: Color(0xFF606C76),
    secondaryColor: Color(0xFF9AA5AE),
    eggType: EggType.organic,
    isPremium: false,
  );

  const PetSpecies({
    required this.id,
    required this.name,
    required this.origin,
    required this.baseColor,
    required this.secondaryColor,
    required this.eggType,
    required this.isPremium,
  });

  final String id;
  final String name;
  final String origin;
  final Color baseColor;
  final Color secondaryColor;
  final EggType eggType;
  final bool isPremium;
}

class GameConstants {
  GameConstants._();

  static const int xpEasy = 15;
  static const int xpMedium = 30;
  static const int xpHard = 50;

  static const int maxFreeHabits = 999;

  static const String currencyNpr = 'NPR';
  static const String currencyUsd = 'USD';
  static const int priceNprMonthly = 199;
  static const int priceNprLifetime = 999;
  static const double priceUsdMonthly = 2.99;
  static const double priceUsdLifetime = 24.99;

  static const int maxDailyCompletionsCap = 15;
  static const int sessionInactivityDaysLimit = 30;
  static const String supportEmail = 'support@pawkets.app';

  /// XP required to complete each level and advance to the next.
  /// L1: 0-99 (needs 100) egg, L2: 100-249 (needs 150) hatchling,
  /// L3: 250-399 (needs 150) juvenile, L4: 400-599 (needs 200) juvenile, L5+: 600+ awakened.
  static int xpForLevel(int level) {
    switch (level) {
      case 1:
        return 100;
      case 2:
        return 150;
      case 3:
        return 150;
      case 4:
        return 200;
      default:
        return 200 + ((level - 5).clamp(0, 999) * 50);
    }
  }
}
