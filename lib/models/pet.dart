import '../core/constants/game_constants.dart';
import '../services/adventure_service.dart';

enum PetStage {
  egg(
    stageNumber: 1,
    title: 'Egg',
    minLevel: 1,
    maxLevel: 1,
    description: 'Patterned species egg resting in a woven twig and green moss nest.',
  ),
  hatchling(
    stageNumber: 2,
    title: 'Hatchling',
    minLevel: 2,
    maxLevel: 5,
    description:
        'Just hatched! Peeking out from its cream and ivory cracked eggshell.',
  ),
  baby(
    stageNumber: 3,
    title: 'Young',
    minLevel: 6,
    maxLevel: 12,
    description:
        'A playful young companion exploring the meadow on steady paws.',
  ),
  adult(
    stageNumber: 4,
    title: 'Adult',
    minLevel: 13,
    maxLevel: 34,
    description: 'Steady full-body woodland guardian wearing a sage scarf and golden medallion.',
  ),
  ascended(
    stageNumber: 5,
    title: 'Radiant',
    minLevel: 35,
    maxLevel: 999,
    description: 'At its peak. A radiant companion shaped by unwavering dedication.',
  );

  const PetStage({
    required this.stageNumber,
    required this.title,
    required this.minLevel,
    required this.maxLevel,
    required this.description,
  });

  final int stageNumber;
  final String title;
  final int minLevel;
  final int maxLevel;
  final String description;

  static PetStage fromLevel(int level) {
    if (level <= 1) return PetStage.egg;
    if (level <= 5) return PetStage.hatchling;
    if (level <= 12) return PetStage.baby;
    if (level <= 34) return PetStage.adult;
    return PetStage.ascended;
  }
}

class LevelUpEvent {
  final int oldLevel;
  final int newLevel;
  final PetStage oldStage;
  final PetStage newStage;
  final Pet resultingPet;

  const LevelUpEvent({
    required this.oldLevel,
    required this.newLevel,
    required this.oldStage,
    required this.newStage,
    required this.resultingPet,
  });

  bool get isStageEvolution => newStage != oldStage;
}

class Pet {
  final String id;
  final String name;
  final PetSpecies species;
  final int level;
  final int currentXp;
  final int availableFoodXp;
  final int totalXpFed;
  final double happiness;
  final int stage;
  final int adventureEnergy;
  final AdventureStatus adventureStatus;
  final AdventureDiscovery? lastDiscovery;
  final DateTime? adventureStartedAt;
  final List<String> ownedCosmetics;

  /// Player-chosen worn accessory (an adventure cosmetic id such as
  /// `moss_hat`), picked during onboarding. Null = none worn.
  final String? equippedAccessoryId;

  /// Player-chosen accessory tint as an ARGB int. Null = the accessory's
  /// natural color. Both fields are additive: saves written before this
  /// feature simply lack the keys and load as null (today's look).
  final int? accentColorValue;

  const Pet({
    required this.id,
    required this.name,
    required this.species,
    this.level = 1,
    this.currentXp = 0,
    this.availableFoodXp = 0,
    this.totalXpFed = 0,
    this.happiness = 1.0,
    this.stage = 1,
    this.adventureEnergy = 0,
    this.adventureStatus = AdventureStatus.idle,
    this.lastDiscovery,
    this.adventureStartedAt,
    this.ownedCosmetics = const [],
    this.equippedAccessoryId,
    this.accentColorValue,
  });

  int get requiredXpForNextLevel => GameConstants.xpForLevel(level);

  double get progressToNextLevel {
    final req = requiredXpForNextLevel;
    if (req <= 0) return 0.0;
    return (currentXp / req).clamp(0.0, 1.0);
  }

  PetStage get petStage => PetStage.fromLevel(level);

  String get stageTitle => petStage.title;

  bool get isExploring => adventureStatus == AdventureStatus.exploring;

  String? get pendingDiscoveryId {
    if (adventureStatus == AdventureStatus.ready && lastDiscovery != null) {
      return lastDiscovery!.id;
    }
    if (adventureStatus == AdventureStatus.exploring &&
        adventureStartedAt != null &&
        DateTime.now().difference(adventureStartedAt!).inHours >=
            AdventureService.explorationDurationHours) {
      return lastDiscovery?.id ?? 'ready';
    }
    return null;
  }

  Pet copyWith({
    String? id,
    String? name,
    PetSpecies? species,
    int? level,
    int? currentXp,
    int? availableFoodXp,
    int? totalXpFed,
    double? happiness,
    int? stage,
    int? adventureEnergy,
    AdventureStatus? adventureStatus,
    AdventureDiscovery? lastDiscovery,
    bool clearDiscovery = false,
    DateTime? adventureStartedAt,
    bool clearAdventureStartedAt = false,
    List<String>? ownedCosmetics,
    String? equippedAccessoryId,
    bool clearEquippedAccessory = false,
    int? accentColorValue,
    bool clearAccentColor = false,
  }) {
    return Pet(
      id: id ?? this.id,
      name: name ?? this.name,
      species: species ?? this.species,
      level: level ?? this.level,
      currentXp: currentXp ?? this.currentXp,
      availableFoodXp: availableFoodXp ?? this.availableFoodXp,
      totalXpFed: totalXpFed ?? this.totalXpFed,
      happiness: happiness ?? this.happiness,
      stage: stage ?? this.stage,
      adventureEnergy: adventureEnergy ?? this.adventureEnergy,
      adventureStatus: adventureStatus ?? this.adventureStatus,
      lastDiscovery: clearDiscovery
          ? null
          : (lastDiscovery ?? this.lastDiscovery),
      adventureStartedAt: clearAdventureStartedAt
          ? null
          : (adventureStartedAt ?? this.adventureStartedAt),
      ownedCosmetics: ownedCosmetics ?? this.ownedCosmetics,
      equippedAccessoryId: clearEquippedAccessory
          ? null
          : (equippedAccessoryId ?? this.equippedAccessoryId),
      accentColorValue: clearAccentColor
          ? null
          : (accentColorValue ?? this.accentColorValue),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'species': species.name,
      'level': level,
      'currentXp': currentXp,
      'availableFoodXp': availableFoodXp,
      'totalXpFed': totalXpFed,
      'happiness': happiness,
      'stage': stage,
      'adventureEnergy': adventureEnergy,
      'adventureStatus': adventureStatus.name,
      'lastDiscovery': lastDiscovery?.id,
      'adventureStartedAt': adventureStartedAt?.toIso8601String(),
      'ownedCosmetics': ownedCosmetics,
      'equippedAccessoryId': equippedAccessoryId,
      'accentColorValue': accentColorValue,
    };
  }

  factory Pet.fromJson(Map<String, dynamic> json) {
    AdventureDiscovery? lastDiscovery;
    final discoveryId = json['lastDiscovery'] as String?;
    if (discoveryId != null) {
      lastDiscovery = AdventureService.getDiscoveryById(discoveryId);
    }

    return Pet(
      id: json['id'] as String,
      name: json['name'] as String,
      species: PetSpecies.values.firstWhere(
        (s) => s.name == json['species'],
        orElse: () => PetSpecies.redPanda,
      ),
      level: (json['level'] as num?)?.toInt() ?? 1,
      currentXp: (json['currentXp'] as num?)?.toInt() ?? 0,
      availableFoodXp: (json['availableFoodXp'] as num?)?.toInt() ?? 0,
      totalXpFed: (json['totalXpFed'] as num?)?.toInt() ?? 0,
      happiness: (json['happiness'] as num?)?.toDouble() ?? 0.85,
      stage: (json['stage'] as num?)?.toInt() ?? 1,
      adventureEnergy: (json['adventureEnergy'] as num?)?.toInt() ?? 0,
      adventureStatus: AdventureStatus.values.firstWhere(
        (s) => s.name == json['adventureStatus'],
        orElse: () => AdventureStatus.idle,
      ),
      lastDiscovery: lastDiscovery,
      adventureStartedAt: json['adventureStartedAt'] != null
          ? DateTime.tryParse(json['adventureStartedAt'] as String)
          : null,
      // toSet() dedupes repeat adventure finds recorded by older saves
      // (first occurrence wins, order preserved).
      ownedCosmetics:
          (json['ownedCosmetics'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toSet()
              .toList() ??
          [],
      equippedAccessoryId: json['equippedAccessoryId'] as String?,
      accentColorValue: (json['accentColorValue'] as num?)?.toInt(),
    );
  }
}
