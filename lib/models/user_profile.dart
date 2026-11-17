import '../core/constants/game_constants.dart';
import 'habit.dart';

class UserProfile {
  final String id;
  final String username;
  final String displayName;
  final String handle;
  final String woodlandTitle;
  final String avatarPreset;
  final String? avatarUrl;
  final int dailyRitualGoal;
  final String countryCode;
  final int totalLifetimeXp;
  final int streakShields;
  final DateTime? doubleXpUntil;

  /// XP earned during the week identified by [weekStartKey] (Monday key).
  /// Kept separately so the leaderboard can show an honest weekly figure.
  final int weekXp;
  final String weekStartKey;
  final int dewdrops;
  final List<String> unlockedShopIds;

  const UserProfile({
    required this.id,
    required this.username,
    this.displayName = '',
    this.handle = '@pathfinder',
    this.woodlandTitle = 'Mindful Pathfinder',
    this.avatarPreset = 'leaf',
    this.avatarUrl,
    this.dailyRitualGoal = 5,
    this.countryCode = 'NP',
    this.totalLifetimeXp = 0,
    this.streakShields = 1,
    this.doubleXpUntil,
    this.weekXp = 0,
    this.weekStartKey = '',
    this.dewdrops = 30,
    this.unlockedShopIds = const [],
  });

  String get effectiveDisplayName =>
      displayName.isNotEmpty ? displayName : username;

  String get effectiveHandle =>
      handle.isNotEmpty ? handle : '@${username.toLowerCase()}';

  RankTier get rankTier => RankTier.fromXp(totalLifetimeXp);

  bool isShopItemUnlocked(String itemId) => unlockedShopIds.contains(itemId);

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
    String? displayName,
    String? handle,
    String? woodlandTitle,
    String? avatarPreset,
    String? avatarUrl,
    int? dailyRitualGoal,
    String? countryCode,
    int? totalLifetimeXp,
    int? streakShields,
    DateTime? doubleXpUntil,
    bool clearDoubleXp = false,
    int? weekXp,
    String? weekStartKey,
    int? dewdrops,
    List<String>? unlockedShopIds,
  }) {
    return UserProfile(
      id: id ?? this.id,
      username: username ?? this.username,
      displayName: displayName ?? this.displayName,
      handle: handle ?? this.handle,
      woodlandTitle: woodlandTitle ?? this.woodlandTitle,
      avatarPreset: avatarPreset ?? this.avatarPreset,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      dailyRitualGoal: dailyRitualGoal ?? this.dailyRitualGoal,
      countryCode: countryCode ?? this.countryCode,
      totalLifetimeXp: totalLifetimeXp ?? this.totalLifetimeXp,
      streakShields: streakShields ?? this.streakShields,
      doubleXpUntil: clearDoubleXp
          ? null
          : (doubleXpUntil ?? this.doubleXpUntil),
      weekXp: weekXp ?? this.weekXp,
      weekStartKey: weekStartKey ?? this.weekStartKey,
      dewdrops: dewdrops ?? this.dewdrops,
      unlockedShopIds: unlockedShopIds ?? this.unlockedShopIds,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'displayName': effectiveDisplayName,
      'handle': effectiveHandle,
      'woodlandTitle': woodlandTitle,
      'avatarPreset': avatarPreset,
      'avatarUrl': avatarUrl,
      'dailyRitualGoal': dailyRitualGoal,
      'countryCode': countryCode,
      'totalLifetimeXp': totalLifetimeXp,
      'streakShields': streakShields,
      'doubleXpUntil': doubleXpUntil?.toIso8601String(),
      'weekXp': weekXp,
      'weekStartKey': weekStartKey,
      'dewdrops': dewdrops,
      'unlockedShopIds': unlockedShopIds,
    };
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    DateTime? doubleXpUntil;
    final rawDoubleXp = json['doubleXpUntil'];
    if (rawDoubleXp is String && rawDoubleXp.isNotEmpty) {
      doubleXpUntil = DateTime.tryParse(rawDoubleXp);
    }
    final rawUsername = json['username'] as String? ?? 'Pathfinder';
    return UserProfile(
      id: json['id'] as String? ?? 'user_local_1',
      username: rawUsername,
      displayName: json['displayName'] as String? ?? rawUsername,
      handle: json['handle'] as String? ?? '@${rawUsername.toLowerCase()}',
      woodlandTitle: json['woodlandTitle'] as String? ?? 'Mindful Pathfinder',
      avatarPreset: json['avatarPreset'] as String? ?? 'leaf',
      avatarUrl: json['avatarUrl'] as String?,
      dailyRitualGoal: (json['dailyRitualGoal'] as num?)?.toInt() ?? 5,
      countryCode: json['countryCode'] as String? ?? 'NP',
      totalLifetimeXp: (json['totalLifetimeXp'] as num?)?.toInt() ?? 0,
      streakShields: (json['streakShields'] as num?)?.toInt() ?? 1,
      doubleXpUntil: doubleXpUntil,
      weekXp: (json['weekXp'] as num?)?.toInt() ?? 0,
      weekStartKey: json['weekStartKey'] as String? ?? '',
      dewdrops: (json['dewdrops'] as num?)?.toInt() ?? 30,
      unlockedShopIds: (json['unlockedShopIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }
}
