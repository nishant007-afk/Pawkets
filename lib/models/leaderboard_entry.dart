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
      'isCurrentUser': isCurrentUser,
    };
  }

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntry(
      id: json['id'] as String,
      username: json['username'] as String,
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
      isCurrentUser: json['isCurrentUser'] as bool? ?? false,
    );
  }
}
