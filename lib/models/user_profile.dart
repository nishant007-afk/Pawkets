import '../core/constants/game_constants.dart';
import 'habit.dart';

class UserProfile {
  final String id;
  final String username;
  final String countryCode;
  final int totalLifetimeXp;
  final int streakShields;
  final DateTime? doubleXpUntil;

  /// XP earned during the week identified by [weekStartKey] (Monday key).
  /// Kept separately so the leaderboard can show an honest weekly figure.
  final int weekXp;
  final String weekStartKey;

  const UserProfile({
    required this.id,
    required this.username,
    this.countryCode = 'NP',
    this.totalLifetimeXp = 0,
    this.streakShields = 1,
    this.doubleXpUntil,
    this.weekXp = 0,
    this.weekStartKey = '',
  });

  RankTier get rankTier => RankTier.fromXp(totalLifetimeXp);

  bool get isDoubleXpActive =>
      doubleXpUntil != null && doubleXpUntil!.isAfter(DateTime.now());

  /// XP for the current calendar week (0 once the week has rolled over).
  int weekXpAsOf(DateTime now) {
    final currentWeek = Habit.formatDate(Habit.weekStart(now));
    return weekStartKey == currentWeek ? weekXp : 0;
  }

  UserProfile copyWith({
    String? id,
    String? username,
    String? countryCode,
    int? totalLifetimeXp,
    int? streakShields,
    DateTime? doubleXpUntil,
    bool clearDoubleXp = false,
    int? weekXp,
    String? weekStartKey,
  }) {
    return UserProfile(
      id: id ?? this.id,
      username: username ?? this.username,
      countryCode: countryCode ?? this.countryCode,
      totalLifetimeXp: totalLifetimeXp ?? this.totalLifetimeXp,
      streakShields: streakShields ?? this.streakShields,
      doubleXpUntil: clearDoubleXp
          ? null
          : (doubleXpUntil ?? this.doubleXpUntil),
      weekXp: weekXp ?? this.weekXp,
      weekStartKey: weekStartKey ?? this.weekStartKey,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'countryCode': countryCode,
      'totalLifetimeXp': totalLifetimeXp,
      'streakShields': streakShields,
      'doubleXpUntil': doubleXpUntil?.toIso8601String(),
      'weekXp': weekXp,
      'weekStartKey': weekStartKey,
    };
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    DateTime? doubleXpUntil;
    final rawDoubleXp = json['doubleXpUntil'];
    if (rawDoubleXp is String && rawDoubleXp.isNotEmpty) {
      doubleXpUntil = DateTime.tryParse(rawDoubleXp);
    }
    return UserProfile(
      id: json['id'] as String,
      username: json['username'] as String,
      countryCode: json['countryCode'] as String? ?? 'NP',
      totalLifetimeXp: (json['totalLifetimeXp'] as num?)?.toInt() ?? 0,
      streakShields: (json['streakShields'] as num?)?.toInt() ?? 1,
      doubleXpUntil: doubleXpUntil,
      weekXp: (json['weekXp'] as num?)?.toInt() ?? 0,
      weekStartKey: json['weekStartKey'] as String? ?? '',
    );
  }
}
