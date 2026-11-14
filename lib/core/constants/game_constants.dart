import 'package:flutter/material.dart';

/// Visual classification that drives species-specific egg shapes and patterns.
enum EggType {
  /// Rounded oval with natural banding - grounded, nature-origin creatures.
  organic,

  /// Wide faceted shell with geometric marks - ice, gem, and storm creatures.
  crystalline,

  /// Tall teardrop with rune engravings - magical and special creatures.
  arcane,

  /// Hexagonal capsule with circuit grooves - tech and void creatures.
  synthetic,
}

enum RankTier {
  bronze(displayName: 'Bronze', minXp: 0, accentColor: Color(0xFFCD7F32)),
  silver(displayName: 'Silver', minXp: 250, accentColor: Color(0xFF94A3B8)),
  gold(displayName: 'Gold', minXp: 700, accentColor: Color(0xFFF59E0B)),
  platinum(
    displayName: 'Platinum',
    minXp: 1500,
    accentColor: Color(0xFF06B6D4),
  ),
  diamond(displayName: 'Diamond', minXp: 3000, accentColor: Color(0xFF8B5CF6)),
  mythic(displayName: 'Mythic', minXp: 6000, accentColor: Color(0xFFEC4899));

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
    baseColor: Color(0xFFEA580C),
    secondaryColor: Color(0xFF78350F),
    eggType: EggType.organic,
  ),
  forestFox(
    id: 'forest_fox',
    name: 'Forest Fox',
    origin: 'Silverwood Vale',
    baseColor: Color(0xFFF97316),
    secondaryColor: Color(0xFF431407),
    eggType: EggType.organic,
  ),

  // -- Crystalline group (all species free) --
  snowLeopard(
    id: 'snow_leopard',
    name: 'Snow Leopard',
    origin: 'Mount Makalu',
    baseColor: Color(0xFFE2E8F0),
    secondaryColor: Color(0xFF2563EB),
    eggType: EggType.crystalline,
  ),
  stormEagle(
    id: 'storm_eagle',
    name: 'Storm Eagle',
    origin: 'Tempest Summit',
    baseColor: Color(0xFF1E3A8A),
    secondaryColor: Color(0xFFFACC15),
    eggType: EggType.crystalline,
  ),
  crystalGolem(
    id: 'crystal_golem',
    name: 'Crystal Golem',
    origin: 'Glacial Works',
    baseColor: Color(0xFF38BDF8),
    secondaryColor: Color(0xFF1D4ED8),
    eggType: EggType.crystalline,
  ),

  // -- Arcane group (all species free) --
  emberWolf(
    id: 'ember_wolf',
    name: 'Ember Wolf',
    origin: 'Ashcroft Peaks',
    baseColor: Color(0xFF1E293B),
    secondaryColor: Color(0xFFF97316),
    eggType: EggType.arcane,
  ),
  phantomCat(
    id: 'phantom_cat',
    name: 'Phantom Cat',
    origin: 'Shadowmere Ruins',
    baseColor: Color(0xFF6D28D9),
    secondaryColor: Color(0xFFC084FC),
    eggType: EggType.arcane,
  ),
  tideSerpent(
    id: 'tide_serpent',
    name: 'Tide Serpent',
    origin: 'Deepcoral Bay',
    baseColor: Color(0xFF0F766E),
    secondaryColor: Color(0xFF38BDF8),
    eggType: EggType.arcane,
  ),

  // -- Free: Heavy Organic Guardian --
  ironBear(
    id: 'iron_bear',
    name: 'Iron Bear',
    origin: 'Stonehollow Cliffs',
    baseColor: Color(0xFF334155),
    secondaryColor: Color(0xFFD97706),
    eggType: EggType.organic,
  ),

  // -- Synthetic group (all species free) --
  voidDrake(
    id: 'void_drake',
    name: 'Void Drake',
    origin: 'The Null Expanse',
    baseColor: Color(0xFF311042),
    secondaryColor: Color(0xFFF43F5E),
    eggType: EggType.synthetic,
  ),
  cyberLynx(
    id: 'cyber_lynx',
    name: 'Cyber Lynx',
    origin: 'Neon Outpost',
    baseColor: Color(0xFF1E1B4B),
    secondaryColor: Color(0xFF06B6D4),
    eggType: EggType.synthetic,
  );

  const PetSpecies({
    required this.id,
    required this.name,
    required this.origin,
    required this.baseColor,
    required this.secondaryColor,
    required this.eggType,
  });

  final String id;
  final String name;
  final String origin;
  final Color baseColor;
  final Color secondaryColor;
  final EggType eggType;

  String get temperament {
    switch (this) {
      case PetSpecies.redPanda:
        return 'Gentle · observant';
      case PetSpecies.forestFox:
        return 'Curious · quick';
      case PetSpecies.snowLeopard:
        return 'Quiet · steady';
      case PetSpecies.stormEagle:
        return 'Bold · focused';
      case PetSpecies.crystalGolem:
        return 'Patient · strong';
      case PetSpecies.emberWolf:
        return 'Loyal · spirited';
      case PetSpecies.phantomCat:
        return 'Calm · elusive';
      case PetSpecies.tideSerpent:
        return 'Calm · adaptable';
      case PetSpecies.ironBear:
        return 'Protective · grounded';
      case PetSpecies.voidDrake:
        return 'Independent · brave';
      case PetSpecies.cyberLynx:
        return 'Alert · inventive';
    }
  }
}

class GameConstants {
  GameConstants._();

  static const int xpEasy = 15;
  static const int xpMedium = 30;
  static const int xpHard = 50;

  /// Minimum and maximum XP reward per habit to prevent exploitation.
  static const int xpRewardMin = 10;
  static const int xpRewardMax = 100;

  /// Clamps an XP reward to the allowed range.
  static int clampXpReward(int xp) => xp.clamp(xpRewardMin, xpRewardMax);

  /// Anti-cheat daily cap: maximum habit completions that can award XP per calendar day.
  /// Habits can still be checked off beyond this, but excess completions award 0 XP,
  /// preventing spam creation and instant completion manipulation on the leaderboard.
  static const int maxDailyCompletionsCap = 15;

  /// Maximum number of active (non-archived) habits a user can have.
  /// Forces prioritization — research shows 12-15 habits have higher adherence.
  static const int maxHabits = 20;

  /// Inactivity timeout: auto logout session if user hasn't logged in for 30 days.
  static const int sessionInactivityDaysLimit = 30;

  /// How long completed/shielded date history is retained. Cuts never reach
  /// into the active streak run - see `Habit.withOldDatesTrimmed`.
  static const int completedDateRetentionDays = 730;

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
