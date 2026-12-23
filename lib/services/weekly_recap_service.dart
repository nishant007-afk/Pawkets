import 'package:flutter/foundation.dart';

import '../models/habit.dart';
import 'streak_experiment_service.dart';

/// The calm weekly summary shown on Profile, under the weekly chart.
///
/// Everything is derived from one rolling seven-day window (today plus the
/// six days before it), matching the chart directly above:
/// - [bestDay] is the day with the most completions in the window
///   (ties go to the more recent day),
/// - [streak] is the sanctuary streak now, compared with the same streak
///   one week ago via [streakDelta],
/// - [suggestion] is one short, data-driven nudge.
@immutable
class WeeklyRecap {
  const WeeklyRecap({
    required this.bestDay,
    required this.bestDayCount,
    required this.weekCompletions,
    required this.previousWeekCompletions,
    required this.streak,
    required this.previousStreak,
    required this.todayCompletions,
    required this.suggestion,
  });

  static const List<String> weekdayNames = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  final DateTime bestDay;
  final int bestDayCount;
  final int weekCompletions;
  final int previousWeekCompletions;
  final int streak;
  final int previousStreak;
  final int todayCompletions;
  final String suggestion;

  int get streakDelta => streak - previousStreak;
  int get completionDelta => weekCompletions - previousWeekCompletions;
  String get bestDayLabel => weekdayNames[bestDay.weekday - 1];

  String get bestDayCountLabel =>
      '$bestDayCount\u00A0${bestDayCount == 1 ? 'habit' : 'habits'}';

  /// Short chip copy for the streak comparison, e.g. `▲ 2 days`.
  String get streakDeltaLabel {
    final delta = streakDelta;
    if (delta == 0) {
      return streak == 0 ? 'No active streak' : 'Held at $streak';
    }
    final days = delta.abs();
    return '${delta > 0 ? '▲' : '▼'} $days ${days == 1 ? 'day' : 'days'}';
  }
}

/// Builds [WeeklyRecap] from habit history. Pure: no storage, no clock.
class WeeklyRecapService {
  WeeklyRecapService._();

  static WeeklyRecap? compute(List<Habit> habits, DateTime now) {
    final active = [
      for (final habit in habits)
        if (!habit.isArchived) habit,
    ];
    final today = DateTime(now.year, now.month, now.day);

    // Calendar-day arithmetic, not `subtract(Duration(days:))`: across a
    // DST change a 24h step can land on 23:00 of the wrong date, which
    // would shift the whole window by one day. The constructor normalizes
    // out-of-range days instead.
    DateTime dayOffset(int days) =>
        DateTime(today.year, today.month, today.day - days);

    var weekCompletions = 0;
    var todayCompletions = 0;
    var bestCount = 0;
    var bestDay = today;
    for (var i = 6; i >= 0; i--) {
      final day = dayOffset(i);
      final count = _completionsOn(active, day);
      weekCompletions += count;
      if (i == 0) todayCompletions = count;
      // `>=` makes a tie prefer the more recent day.
      if (count >= bestCount) {
        bestCount = count;
        bestDay = day;
      }
    }
    // Nothing to recap until something was completed this week.
    if (weekCompletions == 0) return null;

    var previousWeekCompletions = 0;
    for (var i = 13; i >= 7; i--) {
      previousWeekCompletions += _completionsOn(active, dayOffset(i));
    }

    final streak = StreakExperimentService.computeSanctuaryStreak(
      active,
      today,
    );
    final previousStreak = StreakExperimentService.computeSanctuaryStreak(
      active,
      dayOffset(7),
    );

    return WeeklyRecap(
      bestDay: bestDay,
      bestDayCount: bestCount,
      weekCompletions: weekCompletions,
      previousWeekCompletions: previousWeekCompletions,
      streak: streak,
      previousStreak: previousStreak,
      todayCompletions: todayCompletions,
      suggestion: _suggest(
        todayCompletions: todayCompletions,
        completionDelta: weekCompletions - previousWeekCompletions,
        bestCount: bestCount,
        bestDayLabel: WeeklyRecap.weekdayNames[bestDay.weekday - 1],
        streak: streak,
      ),
    );
  }

  static int _completionsOn(List<Habit> habits, DateTime day) {
    final key = Habit.formatDate(day);
    var count = 0;
    for (final habit in habits) {
      if (habit.completedDates.contains(key)) count++;
    }
    return count;
  }

  /// One sentence, picked by what is most useful right now. Order matters:
  /// keeping a live streak beats celebrating, and a dip beats praise. Each
  /// stays short so it holds to a few lines at 2x text.
  static String _suggest({
    required int todayCompletions,
    required int completionDelta,
    required int bestCount,
    required String bestDayLabel,
    required int streak,
  }) {
    if (todayCompletions == 0 && streak > 0) {
      return 'One habit today keeps your $streak-day streak.';
    }
    if (completionDelta < 0) {
      return 'Repeat one habit tomorrow to rebuild.';
    }
    if (bestCount >= 3) {
      return 'Borrow your $bestDayLabel rhythm tomorrow.';
    }
    if (completionDelta > 0) {
      return 'You beat last week - hold the pace.';
    }
    return 'Choose one small habit for tomorrow.';
  }
}
