import '../core/constants/game_constants.dart';

enum PetStage {
  egg(stageNumber: 1, title: 'Egg', minLevel: 1, maxLevel: 2, description: 'A rune-etched shell. Something stirs within, waiting for its first deed.'),
  hatchling(stageNumber: 2, title: 'Hatchling', minLevel: 3, maxLevel: 6, description: 'Newly emerged and wide-eyed. Strength grows with every completed ritual.'),
  baby(stageNumber: 3, title: 'Baby', minLevel: 7, maxLevel: 14, description: 'Alert and eager. The habits forged now shape what this creature becomes.'),
  adult(stageNumber: 4, title: 'Adult', minLevel: 15, maxLevel: 24, description: 'Battle-hardened. Your discipline is its armor. Its presence commands respect.'),
  ascended(stageNumber: 5, title: 'Ascended', minLevel: 25, maxLevel: 999, description: 'Beyond mortal form. A guardian of unbreakable oaths and ancient disciplines.');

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
    if (level <= 2) return PetStage.egg;
    if (level <= 6) return PetStage.hatchling;
    if (level <= 14) return PetStage.baby;
    if (level <= 24) return PetStage.adult;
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

  const Pet({
    required this.id,
    required this.name,
    required this.species,
    this.level = 1,
    this.currentXp = 0,
    this.availableFoodXp = 0,
    this.totalXpFed = 0,
    this.happiness = 0.85,
    this.stage = 1,
  });

  int get requiredXpForNextLevel => GameConstants.xpForLevel(level);

  double get progressToNextLevel {
    final req = requiredXpForNextLevel;
    if (req <= 0) return 0.0;
    return (currentXp / req).clamp(0.0, 1.0);
  }

  PetStage get petStage => PetStage.fromLevel(level);

  String get stageTitle => petStage.title;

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
    };
  }

  factory Pet.fromJson(Map<String, dynamic> json) {
    final raw = (json['species'] as String? ?? 'redPanda').toLowerCase();
    PetSpecies species = PetSpecies.redPanda;
    if (raw.contains('fox')) {
      species = PetSpecies.forestFox;
    } else if (raw.contains('leopard') || raw.contains('snow')) {
      species = PetSpecies.snowLeopard;
    } else if (raw.contains('bear') || raw.contains('iron')) {
      species = PetSpecies.ironBear;
    } else if (raw.contains('panda') || raw.contains('red')) {
      species = PetSpecies.redPanda;
    } else {
      for (final s in PetSpecies.values) {
        if (s.name.toLowerCase() == raw || s.id == raw) {
          species = s;
          break;
        }
      }
    }
    return Pet(
      id: json['id'] as String? ?? 'pet',
      name: json['name'] as String? ?? 'Companion',
      species: species,
      level: (json['level'] as num?)?.toInt() ?? 1,
      currentXp: (json['currentXp'] as num?)?.toInt() ?? 0,
      availableFoodXp: (json['availableFoodXp'] as num?)?.toInt() ?? 0,
      totalXpFed: (json['totalXpFed'] as num?)?.toInt() ?? 0,
      happiness: (json['happiness'] as num?)?.toDouble() ?? 0.85,
      stage: (json['stage'] as num?)?.toInt() ?? 1,
    );
  }
}
