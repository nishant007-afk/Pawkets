import 'package:flutter/material.dart';

/// Visual classification that drives species-specific egg shapes and patterns.
enum EggType {
  /// Rounded oval with natural banding - grounded, nature-origin creatures.
  organic,

  /// Wide faceted shell with geometric marks - ice, gem, and storm creatures.
  crystalline,

  /// Tall teardrop with rune engravings - magical and mystical creatures.
  arcane,

  /// Hexagonal capsule with circuit grooves - tech and void creatures.
  synthetic,
}

enum RankTier {
  bronze(
    displayName: 'Bronze',
    minXp: 0,
    accentColor: Color(0xFFCD7F32),
  ),
  silver(
    displayName: 'Silver',
    minXp: 250,
    accentColor: Color(0xFF94A3B8),
  ),
  gold(
    displayName: 'Gold',
    minXp: 700,
    accentColor: Color(0xFFF59E0B),
  ),
  platinum(
    displayName: 'Platinum',
    minXp: 1500,
    accentColor: Color(0xFF06B6D4),
  ),
  diamond(
    displayName: 'Diamond',
    minXp: 3000,
    accentColor: Color(0xFF8B5CF6),
  ),
  mythic(
    displayName: 'Mythic',
    minXp: 6000,
    accentColor: Color(0xFFEC4899),
  );

  const RankTier({
    required this.displayName,
    required this.minXp,
    required this.accentColor,
  });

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
  // -- Free tier --
  redPanda(
    id: 'red_panda',
    name: 'Red Panda',
    origin: 'Himalayan Ridge',
    baseColor: Color(0xFFE05A2B),
    secondaryColor: Color(0xFF6B3A1F),
    eggType: EggType.organic,
    isPremium: false,
  ),
  forestFox(
    id: 'forest_fox',
    name: 'Forest Fox',
    origin: 'Silverwood Vale',
    baseColor: Color(0xFF22C55E),
    secondaryColor: Color(0xFF78350F),
    eggType: EggType.organic,
    isPremium: false,
  ),

  // -- Premium: Crystalline group --
  snowLeopard(
    id: 'snow_leopard',
    name: 'Snow Leopard',
    origin: 'Mount Makalu',
    baseColor: Color(0xFFCBD5E1),
    secondaryColor: Color(0xFF334155),
    eggType: EggType.crystalline,
    isPremium: true,
  ),
  stormEagle(
    id: 'storm_eagle',
    name: 'Storm Eagle',
    origin: 'Tempest Summit',
    baseColor: Color(0xFF1E3A8A),
    secondaryColor: Color(0xFFFDE047),
    eggType: EggType.crystalline,
    isPremium: false,
  ),
  crystalGolem(
    id: 'crystal_golem',
    name: 'Crystal Golem',
    origin: 'Glacial Forge',
    baseColor: Color(0xFF7DD3FC),
    secondaryColor: Color(0xFF1E40AF),
    eggType: EggType.crystalline,
    isPremium: true,
  ),

  // -- Premium: Arcane group --
  emberWolf(
    id: 'ember_wolf',
    name: 'Ember Wolf',
    origin: 'Ashcroft Peaks',
    baseColor: Color(0xFF3B2F2F),
    secondaryColor: Color(0xFFFF5722),
    eggType: EggType.arcane,
    isPremium: true,
  ),
  phantomCat(
    id: 'phantom_cat',
    name: 'Phantom Cat',
    origin: 'Shadowmere Ruins',
    baseColor: Color(0xFF7C3AED),
    secondaryColor: Color(0xFFDDD6FE),
    eggType: EggType.arcane,
    isPremium: true,
  ),
  tideSerpent(
    id: 'tide_serpent',
    name: 'Tide Serpent',
    origin: 'Deepcoral Bay',
    baseColor: Color(0xFF0D9488),
    secondaryColor: Color(0xFF38BDF8),
    eggType: EggType.arcane,
    isPremium: true,
  ),

  // -- Free: Heavy Organic Guardian --
  ironBear(
    id: 'iron_bear',
    name: 'Iron Bear',
    origin: 'Stonehollow Cliffs',
    baseColor: Color(0xFF64748B),
    secondaryColor: Color(0xFFF59E0B),
    eggType: EggType.organic,
    isPremium: false,
  ),

  // -- Premium: Synthetic group --
  voidDrake(
    id: 'void_drake',
    name: 'Void Drake',
    origin: 'The Null Expanse',
    baseColor: Color(0xFF2E1065),
    secondaryColor: Color(0xFFF43F5E),
    eggType: EggType.synthetic,
    isPremium: true,
  ),
  cyberLynx(
    id: 'cyber_lynx',
    name: 'Cyber Lynx',
    origin: 'Neon Outpost',
    baseColor: Color(0xFF4F46E5),
    secondaryColor: Color(0xFF06B6D4),
    eggType: EggType.synthetic,
    isPremium: true,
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

  static const int maxFreeHabits = 10;

  static const String currencyNpr = 'NPR';
  static const String currencyUsd = 'USD';

  static const int priceNprMonthly = 199;
  static const int priceNprLifetime = 999;

  static const double priceUsdMonthly = 2.99;
  static const double priceUsdLifetime = 24.99;

  /// Anti-cheat daily cap: maximum habit completions that can award XP per calendar day.
  /// Habits can still be checked off beyond this, but excess completions award 0 XP,
  /// preventing spam creation and instant completion manipulation on the leaderboard.
  static const int maxDailyCompletionsCap = 15;

  /// Inactivity timeout: auto logout session if user hasn't logged in for 30 days.
  static const int sessionInactivityDaysLimit = 30;

  /// Official support and contact inquiries email.
  static const String supportEmail = 'support@pawkets.app';

  /// XP required to complete a given level and advance to the next.
  /// Significantly steeper than the initial curve - late levels require
  /// thousands of XP, making the journey feel genuinely earned.
  ///
  /// Level 1:  200 XP
  /// Level 2:  285 XP
  /// Level 3:  420 XP
  /// Level 5:  840 XP
  /// Level 10: 2765 XP
  /// Level 15: 6290 XP
  /// Level 25: 16040 XP
  static int xpForLevel(int level) {
    if (level <= 1) return 200;
    final step = level - 1;
    return 200 + (step * 60) + (step * step * 25);
  }
}
