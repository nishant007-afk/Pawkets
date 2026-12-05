import 'package:flutter/material.dart';

enum HabitCategory {
  health,
  focus,
  mind,
  discipline,
  fitness;

  CategoryItem toCategoryItem() {
    return CategoryItem.defaults.firstWhere(
      (c) => c.id == name,
      orElse: () => CategoryItem.defaults.first,
    );
  }
}

class CategoryItem {
  final String id;
  final String name;
  final Color color;
  final bool isCustom;

  const CategoryItem({
    required this.id,
    required this.name,
    required this.color,
    this.isCustom = false,
  });

  static const List<CategoryItem> defaults = [
    CategoryItem(id: 'health', name: 'Health', color: Color(0xFF2D6A4F)),
    CategoryItem(id: 'focus', name: 'Focus', color: Color(0xFF6366F1)),
    CategoryItem(id: 'mind', name: 'Mind', color: Color(0xFF8B5CF6)),
    CategoryItem(
      id: 'discipline',
      name: 'Discipline',
      color: Color(0xFFF59E0B),
    ),
    CategoryItem(id: 'fitness', name: 'Fitness', color: Color(0xFFEF4444)),
  ];

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'color': color.toARGB32(),
      'isCustom': isCustom,
    };
  }

  factory CategoryItem.fromJson(Map<String, dynamic> json) {
    return CategoryItem(
      id: json['id'] as String,
      name: json['name'] as String,
      color: Color((json['color'] as num?)?.toInt() ?? 0xFF2D6A4F),
      isCustom: json['isCustom'] as bool? ?? false,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CategoryItem &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}

enum HabitFrequency {
  daily(displayName: 'Today', subtitle: 'Resets daily at midnight'),
  weekly(displayName: 'Weekly', subtitle: 'Target to hit every week'),
  monthly(displayName: 'Monthly', subtitle: 'Longer cycle milestone');

  const HabitFrequency({required this.displayName, required this.subtitle});
  final String displayName;
  final String subtitle;
}

enum HabitTimeOfDay {
  anytime(label: 'Anytime', icon: Icons.schedule_rounded),
  morning(label: 'Morning', icon: Icons.wb_twilight_rounded),
  afternoon(label: 'Noon', icon: Icons.wb_sunny_rounded),
  evening(label: 'Evening', icon: Icons.bedtime_rounded);

  const HabitTimeOfDay({required this.label, required this.icon});
  final String label;
  final IconData icon;
}

class Habit {
  final String id;
  final String title;
  final String? description;
  final CategoryItem category;
  final HabitFrequency frequency;
  final HabitTimeOfDay timeOfDay;
  final int xpReward;
  final int currentStreak;
  final int bestStreak;
  final List<String> completedDates;

  /// Dates where a missed period was absorbed by a streak shield.
  /// These count as covered when the streak is computed.
  final List<String> shieldedDates;

  /// The day this habit was last granted XP, and how much, so undo
  /// always reverses exactly what was granted.
  final String? xpAwardedDate;
  final int xpAwardedAmount;

  final DateTime createdAt;
  final bool isArchived;
  final int sortOrder;

  const Habit({
    required this.id,
    required this.title,
    this.description,
    required this.category,
    this.frequency = HabitFrequency.daily,
    this.timeOfDay = HabitTimeOfDay.anytime,
    required this.xpReward,
    this.currentStreak = 0,
    this.bestStreak = 0,
    this.completedDates = const [],
    this.shieldedDates = const [],
    this.xpAwardedDate,
    this.xpAwardedAmount = 0,
    required this.createdAt,
    this.isArchived = false,
    this.sortOrder = 0,
  });

  bool isCompletedOnDate(DateTime date) {
    final key = formatDate(date);
    return completedDates.contains(key);
  }

  bool get isCompletedToday {
    return isCompletedOnDate(DateTime.now());
  }

  static String formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  // ---------------------------------------------------------------------------
  // Streak mathematics
  //
  // Streaks are derived from completedDates + shieldedDates rather than being
  // mutated counters, so they can never drift from what actually happened.
  //
  // A "period" is a day (daily), a Monday-anchored week (weekly) or a calendar
  // month (monthly). The streak is the run of consecutive covered periods
  // ending at the current period. If the current period is not covered yet,
  // the previous period still counts, so a streak stays alive during the day
  // it is still possible to keep.
  // ---------------------------------------------------------------------------

  /// Calendar day index (days since 1970-01-01, timezone-independent).
  static int dayIndex(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;

  static DateTime _startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Monday of the week containing [date] (local time).
  static DateTime weekStart(DateTime date) {
    final day = _startOfDay(date);
    return day.subtract(Duration(days: day.weekday - 1));
  }

  /// First day of the month containing [date] (local time).
  static DateTime monthStart(DateTime date) =>
      DateTime(date.year, date.month, 1);

  int periodIndex(DateTime date) {
    switch (frequency) {
      case HabitFrequency.daily:
        return dayIndex(date);
      case HabitFrequency.weekly:
        return dayIndex(weekStart(date)) ~/ 7;
      case HabitFrequency.monthly:
        return date.year * 12 + date.month;
    }
  }

  /// Shifts a period index by [delta] periods.
  int shiftPeriodIndex(int index, int delta) {
    switch (frequency) {
      case HabitFrequency.daily:
        return index + delta;
      case HabitFrequency.weekly:
        return index + delta;
      case HabitFrequency.monthly:
        final total = index + delta - 1;
        final year = total ~/ 12;
        final month = total % 12 + 1;
        return year * 12 + month;
    }
  }

  /// Period index for a stored `yyyy-MM-dd` key without allocating a
  /// [DateTime] per key per check. Streak math used to `DateTime.tryParse`
  /// every key for every period walked, which got expensive on long
  /// histories; parsing the padded fields directly is allocation-light.
  int? _periodIndexForKey(String key) {
    if (key.length < 10 || key[4] != '-' || key[7] != '-') {
      final date = DateTime.tryParse(key);
      return date == null ? null : periodIndex(date);
    }
    final year = int.tryParse(key.substring(0, 4));
    final month = int.tryParse(key.substring(5, 7));
    final day = int.tryParse(key.substring(8, 10));
    if (year == null || month == null || day == null) return null;
    switch (frequency) {
      case HabitFrequency.daily:
        return DateTime.utc(year, month, day).millisecondsSinceEpoch ~/
            Duration.millisecondsPerDay;
      case HabitFrequency.weekly:
        final utc = DateTime.utc(year, month, day);
        final monday = utc.subtract(Duration(days: utc.weekday - 1));
        return monday.millisecondsSinceEpoch ~/
            Duration.millisecondsPerDay ~/
            7;
      case HabitFrequency.monthly:
        return year * 12 + month;
    }
  }

  /// All covered period indexes, built once so streak walks are O(1)
  /// lookups instead of O(history) scans per step.
  Set<int> _coveredPeriods() {
    final covered = <int>{};
    for (final key in completedDates) {
      final index = _periodIndexForKey(key);
      if (index != null) covered.add(index);
    }
    for (final key in shieldedDates) {
      final index = _periodIndexForKey(key);
      if (index != null) covered.add(index);
    }
    return covered;
  }

  bool _anyKeyInPeriod(List<String> keys, int targetIndex) {
    for (final key in keys) {
      if (_periodIndexForKey(key) == targetIndex) return true;
    }
    return false;
  }

  /// Whether the habit's period containing [date] holds a completion or an
  /// absorbed (shielded) miss.
  bool isPeriodCovered(int periodIndex) =>
      _anyKeyInPeriod(completedDates, periodIndex) ||
      _anyKeyInPeriod(shieldedDates, periodIndex);

  /// Frequency-aware streak length as of [today].
  int streakAsOf(DateTime today) {
    final current = periodIndex(today);
    // The current period may simply not be done yet - the streak is then
    // judged on the previous period instead of being broken.
    int cursor = isPeriodCovered(current)
        ? current
        : shiftPeriodIndex(current, -1);
    return streakEndingAt(cursor);
  }

  /// Length of the covered run ending at (and including) [periodIndex].
  int streakEndingAt(int periodIndex) {
    final covered = _coveredPeriods();
    if (!covered.contains(periodIndex)) return 0;
    int cursor = periodIndex;
    int streak = 0;
    while (covered.contains(cursor)) {
      streak++;
      cursor = shiftPeriodIndex(cursor, -1);
    }
    return streak;
  }

  /// A real date inside [targetPeriodIndex] - used to record shielded misses.
  DateTime dateInPeriod(int targetPeriodIndex) {
    final now = DateTime.now();
    final delta = targetPeriodIndex - periodIndex(now);
    switch (frequency) {
      case HabitFrequency.daily:
        return now.add(Duration(days: delta));
      case HabitFrequency.weekly:
        return weekStart(now).add(Duration(days: 7 * delta));
      case HabitFrequency.monthly:
        final start = monthStart(now);
        return DateTime(start.year, start.month + delta, 1);
    }
  }

  /// Recomputes the cached streak fields from the source-of-truth dates.
  Habit withStreakRecomputed(DateTime today) {
    final streak = streakAsOf(today);
    final best = streak > bestStreak ? streak : bestStreak;
    if (streak == currentStreak && best == bestStreak) return this;
    return copyWith(currentStreak: streak, bestStreak: best);
  }

  /// Drops history older than [retentionDays] - except dates belonging to
  /// the active streak run, which are always kept so trimming can never
  /// shorten a live streak. `bestStreak` is a stored field and survives.
  Habit withOldDatesTrimmed(DateTime today, int retentionDays) {
    if (completedDates.isEmpty && shieldedDates.isEmpty) return this;
    var keepFrom = formatDate(today.subtract(Duration(days: retentionDays)));

    final covered = _coveredPeriods();
    var cursor = periodIndex(today);
    if (!covered.contains(cursor)) {
      cursor = shiftPeriodIndex(cursor, -1);
    }
    if (covered.contains(cursor)) {
      var runStart = cursor;
      while (covered.contains(shiftPeriodIndex(runStart, -1))) {
        runStart = shiftPeriodIndex(runStart, -1);
      }
      final runKey = formatDate(dateInPeriod(runStart));
      if (runKey.compareTo(keepFrom) < 0) keepFrom = runKey;
    }

    final keptCompleted = completedDates
        .where((d) => d.compareTo(keepFrom) >= 0)
        .toList();
    final keptShielded = shieldedDates
        .where((d) => d.compareTo(keepFrom) >= 0)
        .toList();
    if (keptCompleted.length == completedDates.length &&
        keptShielded.length == shieldedDates.length) {
      return this;
    }
    return copyWith(completedDates: keptCompleted, shieldedDates: keptShielded);
  }

  bool isCoveredOn(DateTime date) {
    final key = formatDate(date);
    return completedDates.contains(key) || shieldedDates.contains(key);
  }

  Habit copyWith({
    String? id,
    String? title,
    String? description,
    bool clearDescription = false,
    CategoryItem? category,
    HabitFrequency? frequency,
    HabitTimeOfDay? timeOfDay,
    int? xpReward,
    int? currentStreak,
    int? bestStreak,
    List<String>? completedDates,
    List<String>? shieldedDates,
    String? xpAwardedDate,
    int? xpAwardedAmount,
    bool clearXpAward = false,
    DateTime? createdAt,
    bool? isArchived,
    int? sortOrder,
  }) {
    return Habit(
      id: id ?? this.id,
      title: title ?? this.title,
      description: clearDescription ? null : (description ?? this.description),
      category: category ?? this.category,
      frequency: frequency ?? this.frequency,
      timeOfDay: timeOfDay ?? this.timeOfDay,
      xpReward: xpReward ?? this.xpReward,
      currentStreak: currentStreak ?? this.currentStreak,
      bestStreak: bestStreak ?? this.bestStreak,
      completedDates: completedDates ?? this.completedDates,
      shieldedDates: shieldedDates ?? this.shieldedDates,
      xpAwardedDate: clearXpAward
          ? null
          : (xpAwardedDate ?? this.xpAwardedDate),
      xpAwardedAmount: clearXpAward
          ? 0
          : (xpAwardedAmount ?? this.xpAwardedAmount),
      createdAt: createdAt ?? this.createdAt,
      isArchived: isArchived ?? this.isArchived,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category.toJson(),
      'frequency': frequency.name,
      'timeOfDay': timeOfDay.name,
      'xpReward': xpReward,
      'currentStreak': currentStreak,
      'bestStreak': bestStreak,
      'completedDates': completedDates,
      'shieldedDates': shieldedDates,
      'xpAwardedDate': xpAwardedDate,
      'xpAwardedAmount': xpAwardedAmount,
      'createdAt': createdAt.toIso8601String(),
      'isArchived': isArchived,
      'sortOrder': sortOrder,
    };
  }

  factory Habit.fromJson(Map<String, dynamic> json) {
    CategoryItem cat;
    if (json['category'] is Map<String, dynamic>) {
      cat = CategoryItem.fromJson(json['category'] as Map<String, dynamic>);
    } else {
      final catName = json['category'] as String? ?? 'health';
      cat = CategoryItem.defaults.firstWhere(
        (c) => c.name.toLowerCase() == catName.toLowerCase(),
        orElse: () => CategoryItem.defaults.first,
      );
    }

    return Habit(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      category: cat,
      frequency: HabitFrequency.values.firstWhere(
        (f) =>
            f.name == json['frequency'] || f.displayName == json['frequency'],
        orElse: () => HabitFrequency.daily,
      ),
      timeOfDay: HabitTimeOfDay.values.firstWhere(
        (t) => t.name == json['timeOfDay'],
        orElse: () => HabitTimeOfDay.anytime,
      ),
      xpReward: (json['xpReward'] as num?)?.toInt() ?? 25,
      currentStreak: (json['currentStreak'] as num?)?.toInt() ?? 0,
      bestStreak: (json['bestStreak'] as num?)?.toInt() ?? 0,
      completedDates:
          (json['completedDates'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      shieldedDates:
          (json['shieldedDates'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      xpAwardedDate: json['xpAwardedDate'] as String?,
      xpAwardedAmount: (json['xpAwardedAmount'] as num?)?.toInt() ?? 0,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
      isArchived: json['isArchived'] as bool? ?? false,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }
}
