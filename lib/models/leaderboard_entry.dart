import '../core/constants/game_constants.dart';

class LeaderboardEntry {
  final String id;
  final String username;
  final String country;
  final String petName;
  final PetSpecies petSpecies;
  final int petLevel;
  final int weeklyXp;
  final RankTier rankTier;
  final int streakDays;
  final bool isCurrentUser;

  const LeaderboardEntry({
    required this.id,
    required this.username,
    required this.country,
    required this.petName,
    required this.petSpecies,
    required this.petLevel,
    required this.weeklyXp,
    required this.rankTier,
    this.streakDays = 1,
    this.isCurrentUser = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'country': country,
      'petName': petName,
      'petSpecies': petSpecies.name,
      'petLevel': petLevel,
      'weeklyXp': weeklyXp,
      'rankTier': rankTier.name,
      'streakDays': streakDays,
      'isCurrentUser': isCurrentUser,
    };
  }

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    final rawUsername = json['username'] as String? ?? 'Adventurer';
    final fallbackStreak = (rawUsername.hashCode.abs() % 14) + 1;
    return LeaderboardEntry(
      id: json['id'] as String,
      username: rawUsername,
      country: json['country'] as String? ?? 'NP',
      petName: json['petName'] as String? ?? 'Pet',
      petSpecies: PetSpecies.values.firstWhere(
        (s) => s.name == json['petSpecies'],
        orElse: () => PetSpecies.redPanda,
      ),
      petLevel: (json['petLevel'] as num?)?.toInt() ?? 1,
      weeklyXp: (json['weeklyXp'] as num?)?.toInt() ?? 0,
      rankTier: RankTier.values.firstWhere(
        (r) => r.name == json['rankTier'],
        orElse: () => RankTier.bronze,
      ),
      streakDays: (json['streakDays'] as num?)?.toInt() ?? fallbackStreak,
      isCurrentUser: json['isCurrentUser'] as bool? ?? false,
    );
  }

  LeaderboardEntry copyWith({
    String? id,
    String? username,
    String? country,
    String? petName,
    PetSpecies? petSpecies,
    int? petLevel,
    int? weeklyXp,
    RankTier? rankTier,
    int? streakDays,
    bool? isCurrentUser,
  }) {
    return LeaderboardEntry(
      id: id ?? this.id,
      username: username ?? this.username,
      country: country ?? this.country,
      petName: petName ?? this.petName,
      petSpecies: petSpecies ?? this.petSpecies,
      petLevel: petLevel ?? this.petLevel,
      weeklyXp: weeklyXp ?? this.weeklyXp,
      rankTier: rankTier ?? this.rankTier,
      streakDays: streakDays ?? this.streakDays,
      isCurrentUser: isCurrentUser ?? this.isCurrentUser,
    );
  }
}
