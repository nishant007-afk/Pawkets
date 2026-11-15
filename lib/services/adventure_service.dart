import 'dart:math';

import 'package:flutter/material.dart';

import '../models/pet.dart';

/// Adventure states for the pet.
enum AdventureStatus {
  idle, // Pet is at home, not exploring
  exploring, // Pet is on an adventure
  ready, // Adventure complete, discovery available
}

/// A discovery item found during an adventure.
class AdventureDiscovery {
  final String id;
  final String name;
  final String description;
  final AdventureDiscoveryType type;
  final int xpBonus;
  final IconData? icon;

  const AdventureDiscovery({
    required this.id,
    required this.name,
    required this.description,
    required this.type,
    this.xpBonus = 0,
    this.icon,
  });
}

enum AdventureDiscoveryType {
  treat, // Bonus XP
  cosmetic, // Visual accessory for pet
  memory, // A story/moment
  rare, // Rare find
}

/// Manages the pet adventure loop:
/// Complete habits → fill energy → pet explores → returns with discovery
class AdventureService {
  static const int energyPerHabit = 15;
  static const int maxEnergy = 100;
  static const int explorationDurationHours = 6;

  /// Adventure discovery pool — weighted by rarity
  static final List<AdventureDiscovery> _discoveries = [
    // Common treats (40%)
    AdventureDiscovery(
      id: 'shiny_pebble',
      name: 'Shiny Pebble',
      description: 'A smooth, glistening stone. Your pet loves it!',
      type: AdventureDiscoveryType.treat,
      xpBonus: 20,
      icon: Icons.landscape_rounded,
    ),
    AdventureDiscovery(
      id: 'sweet_berry',
      name: 'Sweet Berry',
      description: 'A juicy berry found in a sunny meadow.',
      type: AdventureDiscoveryType.treat,
      xpBonus: 25,
      icon: Icons.grass_rounded,
    ),
    AdventureDiscovery(
      id: 'golden_leaf',
      name: 'Golden Leaf',
      description: 'A leaf that glows softly in the light.',
      type: AdventureDiscoveryType.treat,
      xpBonus: 30,
      icon: Icons.eco_rounded,
    ),
    AdventureDiscovery(
      id: 'warm_stone',
      name: 'Warm Stone',
      description: 'A stone warmed by the sun. Comforting.',
      type: AdventureDiscoveryType.treat,
      xpBonus: 15,
      icon: Icons.wb_sunny_rounded,
    ),

    // Cosmetic (30%)
    AdventureDiscovery(
      id: 'flower_crown',
      name: 'Flower Crown',
      description: 'A delicate crown of wildflowers.',
      type: AdventureDiscoveryType.cosmetic,
      icon: Icons.filter_vintage_rounded,
    ),
    AdventureDiscovery(
      id: 'starry_scarf',
      name: 'Starry Scarf',
      description: 'A scarf that sparkles like the night sky.',
      type: AdventureDiscoveryType.cosmetic,
      icon: Icons.style_rounded,
    ),
    AdventureDiscovery(
      id: 'moss_hat',
      name: 'Moss Hat',
      description: 'A tiny hat made of soft green moss.',
      type: AdventureDiscoveryType.cosmetic,
      icon: Icons.park_rounded,
    ),
    AdventureDiscovery(
      id: 'feather_badge',
      name: 'Feather Badge',
      description: 'A badge carved from a found feather.',
      type: AdventureDiscoveryType.cosmetic,
      icon: Icons.military_tech_rounded,
    ),

    // Memory (20%)
    AdventureDiscovery(
      id: 'sunset_moment',
      name: 'Sunset Moment',
      description: 'Your pet watched a beautiful sunset and felt peaceful.',
      type: AdventureDiscoveryType.memory,
      icon: Icons.wb_twilight_rounded,
    ),
    AdventureDiscovery(
      id: 'rainy_day',
      name: 'Rainy Day',
      description: 'Your pet danced in the rain and felt alive.',
      type: AdventureDiscoveryType.memory,
      icon: Icons.water_drop_rounded,
    ),
    AdventureDiscovery(
      id: 'new_friend',
      name: 'New Friend',
      description: 'Your pet met another creature and played together.',
      type: AdventureDiscoveryType.memory,
      icon: Icons.pets_rounded,
    ),

    // Rare (10%)
    AdventureDiscovery(
      id: 'crystal_gem',
      name: 'Crystal Gem',
      description: 'A rare, shimmering gem from deep underground.',
      type: AdventureDiscoveryType.rare,
      xpBonus: 100,
      icon: Icons.diamond_rounded,
    ),
    AdventureDiscovery(
      id: 'ancient_coin',
      name: 'Ancient Coin',
      description: 'A mysterious coin from a forgotten time.',
      type: AdventureDiscoveryType.rare,
      xpBonus: 75,
      icon: Icons.monetization_on_rounded,
    ),
  ];

  /// Calculate energy from completed habits today.
  static int calculateEnergy(List<bool> habitCompletions) {
    int energy = 0;
    for (final completed in habitCompletions) {
      if (completed) energy += energyPerHabit;
    }
    return energy.clamp(0, maxEnergy);
  }

  /// Determine if pet should go on adventure (energy >= 75%).
  static bool shouldExplore(int energy) {
    return energy >= (maxEnergy * 0.75).toInt();
  }

  /// Get a random discovery based on weighted rarity.
  static AdventureDiscovery getDiscovery() {
    final rng = Random();
    final roll = rng.nextDouble() * 100;

    List<AdventureDiscovery> pool;
    if (roll < 10) {
      // Rare: 10%
      pool = _discoveries
          .where((d) => d.type == AdventureDiscoveryType.rare)
          .toList();
    } else if (roll < 30) {
      // Cosmetic: 20%
      pool = _discoveries
          .where((d) => d.type == AdventureDiscoveryType.cosmetic)
          .toList();
    } else if (roll < 50) {
      // Memory: 20%
      pool = _discoveries
          .where((d) => d.type == AdventureDiscoveryType.memory)
          .toList();
    } else {
      // Treat: 50%
      pool = _discoveries
          .where((d) => d.type == AdventureDiscoveryType.treat)
          .toList();
    }

    return pool[rng.nextInt(pool.length)];
  }

  /// Get a discovery by its ID.
  static AdventureDiscovery? getDiscoveryById(String id) {
    try {
      return _discoveries.firstWhere((d) => d.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Get adventure flavor text based on pet species and stage.
  static String getAdventureFlavorText(Pet pet) {
    final stage = pet.petStage;
    final texts = switch (stage) {
      PetStage.egg => [
        'The egg wobbles with excitement!',
        'Something stirs inside the egg...',
        'The egg glows softly, full of anticipation.',
      ],
      PetStage.hatchling => [
        '${pet.name} takes its first brave steps outside!',
        'A whole new world awaits ${pet.name}!',
        '${pet.name} is curious about everything!',
      ],
      PetStage.baby => [
        '${pet.name} explores with boundless energy!',
        'Every corner holds a new surprise for ${pet.name}!',
        '${pet.name} is getting braver with each adventure!',
      ],
      PetStage.adult => [
        '${pet.name} surveys the landscape with confidence.',
        'A seasoned explorer, ${pet.name} knows these paths well.',
        '${pet.name} moves through the world with purpose.',
      ],
      PetStage.ascended => [
        '${pet.name} glides through the air, majestic and free.',
        'The world seems brighter when ${pet.name} is around.',
        '${pet.name} has become one with nature.',
      ],
    };

    return texts[Random().nextInt(texts.length)];
  }
}
