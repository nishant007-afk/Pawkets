import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/habit.dart';

/// One small objective for today, generated from the user's own habits.
@immutable
class DailyQuest {
  const DailyQuest({
    required this.id,
    required this.label,
    required this.icon,
    required this.progress,
    required this.target,
    required this.reward,
    required this.claimed,
  });

  final String id;
  final String label;
  final IconData icon;
  final int progress;
  final int target;
  final int reward;
  final bool claimed;

  bool get isComplete => progress >= target;

  /// Claimable only once, and only when the objective is met.
  bool get canClaim => isComplete && !claimed;

  DailyQuest copyWith({int? progress, bool? claimed}) => DailyQuest(
    id: id,
    label: label,
    icon: icon,
    progress: progress ?? this.progress,
    target: target,
    reward: reward,
    claimed: claimed ?? this.claimed,
  );
}

/// Builds and persists the daily quest set.
///
/// Quests reset every calendar day: the date is part of the preference key,
/// so yesterday's claims simply stop matching. Rewards are dewdrops granted
/// through [ProfileNotifier.addDewdrops] by the caller when claiming.
class DailyQuestService {
  DailyQuestService._();

  static String _dayKey(DateTime now) => Habit.formatDate(now);

  static String _claimedKey(DateTime now) => 'hp_quests_claimed_${_dayKey(now)}';

  static String _fedKey(DateTime now) => 'hp_fed_${_dayKey(now)}';

  static Set<String> claimed(
    SharedPreferences prefs, {
    DateTime? now,
  }) {
    final raw = prefs.getString(_claimedKey(now ?? DateTime.now())) ?? '';
    if (raw.isEmpty) return <String>{};
    return raw.split(',').where((e) => e.isNotEmpty).toSet();
  }

  static Future<void> markClaimed(
    SharedPreferences prefs,
    String questId, {
    DateTime? now,
  }) {
    final set = claimed(prefs, now: now)..add(questId);
    return prefs.setString(
      _claimedKey(now ?? DateTime.now()),
      set.join(','),
    );
  }

  static bool wasFedToday(SharedPreferences prefs, {DateTime? now}) {
    return prefs.getBool(_fedKey(now ?? DateTime.now())) ?? false;
  }

  static Future<void> markFed(SharedPreferences prefs, {DateTime? now}) {
    return prefs.setBool(_fedKey(now ?? DateTime.now()), true);
  }

  /// Three calm objectives: one easy win, one stretch, one caring action.
  /// Returns nothing when there are no habits to work with.
  static List<DailyQuest> build({
    required List<Habit> habits,
    required int completedToday,
    required bool fedToday,
    required Set<String> claimed,
    int feedReward = 5,
  }) {
    final active = habits.where((h) => !h.isArchived).toList();
    if (active.isEmpty) return const [];

    final tripleTarget = active.length < 3 ? active.length : 3;
    return [
      DailyQuest(
        id: 'first',
        label: 'Complete a ritual',
        icon: Icons.check_circle_outline_rounded,
        progress: completedToday.clamp(0, 1),
        target: 1,
        reward: 5,
        claimed: claimed.contains('first'),
      ),
      DailyQuest(
        id: 'triple',
        label: tripleTarget == 1
            ? 'Complete your ritual'
            : 'Complete $tripleTarget rituals',
        icon: Icons.bolt_rounded,
        progress: completedToday.clamp(0, tripleTarget),
        target: tripleTarget,
        reward: 10,
        claimed: claimed.contains('triple'),
      ),
      DailyQuest(
        id: 'feed',
        label: 'Feed your companion',
        icon: Icons.eco_rounded,
        progress: fedToday ? 1 : 0,
        target: 1,
        reward: feedReward,
        claimed: claimed.contains('feed'),
      ),
    ];
  }
}
