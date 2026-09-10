import '../core/constants/game_constants.dart';

class UserProfile {
  final String id;
  final String username;
  final String countryCode;
  final int totalLifetimeXp;
  final int streakShields;
  final bool isPro;

  const UserProfile({
    required this.id,
    required this.username,
    this.countryCode = 'NP',
    this.totalLifetimeXp = 0,
    this.streakShields = 1,
    this.isPro = false,
  });

  RankTier get rankTier => RankTier.fromXp(totalLifetimeXp);

  UserProfile copyWith({
    String? id,
    String? username,
    String? countryCode,
    int? totalLifetimeXp,
    int? streakShields,
    bool? isPro,
  }) {
    return UserProfile(
      id: id ?? this.id,
      username: username ?? this.username,
      countryCode: countryCode ?? this.countryCode,
      totalLifetimeXp: totalLifetimeXp ?? this.totalLifetimeXp,
      streakShields: streakShields ?? this.streakShields,
      isPro: isPro ?? this.isPro,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'countryCode': countryCode,
      'totalLifetimeXp': totalLifetimeXp,
      'streakShields': streakShields,
      'isPro': isPro,
    };
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      username: json['username'] as String,
      countryCode: json['countryCode'] as String? ?? 'NP',
      totalLifetimeXp: (json['totalLifetimeXp'] as num?)?.toInt() ?? 0,
      streakShields: (json['streakShields'] as num?)?.toInt() ?? 1,
      isPro: json['isPro'] as bool? ?? false,
    );
  }
}
