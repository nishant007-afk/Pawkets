import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

import '../models/habit.dart';

/// Implements the 4 streak & retention rules from STREAK.pdf (pages 1-4):
/// 1. One small action counts as showing up (any 1 completed or shielded habit).
/// 2. Forgiveness first (Streak Shield recovery + tracking saved vs lost).
/// 3. At-risk notification only when today isn't done & <3h left, 7 rotating messages.
/// 4. 50/50 cohort flag + Day-7 retention, streaks saved/lost, & opt-out tracking.
class StreakExperimentService {
  StreakExperimentService._();

  static const _kCohort = 'hp_streak_exp_cohort';
  static const _kFirstOpen = 'hp_streak_exp_first_open';
  static const _kDay7Retained = 'hp_streak_exp_day7_retained';
  static const _kStreaksSaved = 'hp_streak_exp_saved_count';
  static const _kStreaksLost = 'hp_streak_exp_lost_count';
  static const _kLastLostDay = 'hp_streak_exp_last_lost_day';
  static const _kNotifOptOut = 'hp_streak_exp_notif_opt_out';

  /// Rule 1: One small habit completed or shielded on a day counts as showing up.
  static int computeSanctuaryStreak(List<Habit> habits, DateTime now) {
    // Build the union of covered days once: previously every day walked
    // backwards linearly scanned every habit's full history.
    final coveredDays = <String>{};
    for (final h in habits) {
      if (h.isArchived) continue;
      coveredDays.addAll(h.completedDates);
      coveredDays.addAll(h.shieldedDates);
    }
    if (coveredDays.isEmpty) return 0;

    var cursor = DateTime(now.year, now.month, now.day);
    if (!coveredDays.contains(Habit.formatDate(cursor))) {
      // If today isn't done yet, streak stays alive from yesterday until midnight.
      cursor = cursor.subtract(const Duration(days: 1));
      if (!coveredDays.contains(Habit.formatDate(cursor))) return 0;
    }

    var streak = 0;
    while (coveredDays.contains(Habit.formatDate(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
      if (streak > 3650) break;
    }
    return streak;
  }

  /// Initializes the 50/50 experiment cohort & checks Day-7 retention.
  static void initSession(SharedPreferences prefs) {
    if (!prefs.containsKey(_kCohort)) {
      final cohort = math.Random().nextBool() ? 'treatment' : 'control';
      prefs.setString(_kCohort, cohort);
    }
    final now = DateTime.now();
    final todayKey = Habit.formatDate(now);
    final firstOpenStr = prefs.getString(_kFirstOpen);
    if (firstOpenStr == null) {
      prefs.setString(_kFirstOpen, todayKey);
    } else {
      final firstDate = DateTime.tryParse(firstOpenStr);
      if (firstDate != null && now.difference(firstDate).inDays >= 7) {
        prefs.setBool(_kDay7Retained, true);
      }
    }
  }

  static void recordStreakSaved(SharedPreferences prefs) {
    final cur = prefs.getInt(_kStreaksSaved) ?? 0;
    prefs.setInt(_kStreaksSaved, cur + 1);
  }

  static void recordStreakLost(SharedPreferences prefs, String dateKey) {
    if (prefs.getString(_kLastLostDay) == dateKey) return;
    prefs.setString(_kLastLostDay, dateKey);
    final cur = prefs.getInt(_kStreaksLost) ?? 0;
    prefs.setInt(_kStreaksLost, cur + 1);
  }

  static void recordNotificationsOptedOut(
    SharedPreferences prefs,
    bool optedOut,
  ) {
    prefs.setBool(_kNotifOptOut, optedOut);
  }

  static Map<String, dynamic> getMetrics(SharedPreferences prefs) {
    return {
      'cohort': prefs.getString(_kCohort) ?? 'treatment',
      'day7Retained': prefs.getBool(_kDay7Retained) ?? false,
      'streaksSaved': prefs.getInt(_kStreaksSaved) ?? 0,
      'streaksLost': prefs.getInt(_kStreaksLost) ?? 0,
      'notificationsOptedOut': prefs.getBool(_kNotifOptOut) ?? false,
    };
  }
}
