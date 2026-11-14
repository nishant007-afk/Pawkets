import 'package:flutter/material.dart';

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
    CategoryItem(id: 'health', name: 'Health', color: Color(0xFF58B37C)),
    CategoryItem(id: 'focus', name: 'Focus', color: Color(0xFF6B8FA3)),
    CategoryItem(id: 'fitness', name: 'Fitness', color: Color(0xFFE09F3E)),
    CategoryItem(
      id: 'mindfulness',
      name: 'Mindfulness',
      color: Color(0xFF40916C),
    ),
    CategoryItem(id: 'learning', name: 'Learning', color: Color(0xFF7C8A6A)),
    CategoryItem(id: 'custom', name: 'Custom', color: Color(0xFF94A69B)),
  ];

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'color': color.toARGB32(),
    'isCustom': isCustom,
  };

  factory CategoryItem.fromJson(Map<String, dynamic> json) => CategoryItem(
    id: json['id'] as String? ?? 'health',
    name: json['name'] as String? ?? 'Health',
    color: Color((json['color'] as num?)?.toInt() ?? 0xFF58B37C),
    isCustom: json['isCustom'] as bool? ?? false,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is CategoryItem && other.id == id);
  @override
  int get hashCode => id.hashCode;
}

enum HabitCategory {
  health(name: 'Health', color: Color(0xFF58B37C)),
  focus(name: 'Focus', color: Color(0xFF6B8FA3)),
  mind(name: 'Mindfulness', color: Color(0xFF40916C)),
  discipline(name: 'Discipline', color: Color(0xFFE09F3E)),
  fitness(name: 'Fitness', color: Color(0xFFE09F3E));

  const HabitCategory({required this.name, required this.color});
  final String name;
  final Color color;
  CategoryItem toCategoryItem() =>
      CategoryItem(id: name.toLowerCase(), name: name, color: color);
}

enum HabitFrequency {
  daily(name: 'Daily', subtitle: 'Resets daily at midnight'),
  weekly(name: 'Weekly', subtitle: 'Target to hit every week'),
  monthly(name: 'Monthly', subtitle: 'Longer cycle milestone');

  const HabitFrequency({required this.name, required this.subtitle});
  final String name;
  final String subtitle;
  String get displayName => name;
}

enum RoutinePlacement {
  anytime(label: 'Anytime', icon: Icons.schedule_outlined),
  morning(label: 'Morning', icon: Icons.wb_twilight_rounded),
  afternoon(label: 'Afternoon', icon: Icons.wb_sunny_outlined),
  evening(label: 'Evening', icon: Icons.dark_mode_outlined);

  const RoutinePlacement({required this.label, required this.icon});
  final String label;
  final IconData icon;
}

class Habit {
  final String id;
  final String title;
  final String description;
  final CategoryItem category;
  final HabitFrequency frequency;
  final RoutinePlacement routinePlacement;
  final int iconCodePoint;
  final int dailyTarget;
  final bool reminderEnabled;
  final String reminderTime; // HH:mm
  final int xpReward;
  final int currentStreak;
  final int bestStreak;
  final List<String> completedDates;
  final DateTime createdAt;
  final bool isArchived;
  final int sortOrder;

  const Habit({
    required this.id,
    required this.title,
    this.description = '',
    required this.category,
    this.frequency = HabitFrequency.daily,
    this.routinePlacement = RoutinePlacement.anytime,
    this.iconCodePoint = 0xe3e7, // water_drop_outlined-ish fallback
    this.dailyTarget = 1,
    this.reminderEnabled = false,
    this.reminderTime = '20:00',
    required this.xpReward,
    this.currentStreak = 0,
    this.bestStreak = 0,
    this.completedDates = const [],
    required this.createdAt,
    this.isArchived = false,
    this.sortOrder = 0,
  });

  bool isCompletedOnDate(DateTime date) =>
      completedDates.contains(formatDate(date));
  bool get isCompletedToday => isCompletedOnDate(DateTime.now());

  static String formatDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  IconData get iconData => IconData(iconCodePoint, fontFamily: 'MaterialIcons');

  Habit copyWith({
    String? id,
    String? title,
    String? description,
    CategoryItem? category,
    HabitFrequency? frequency,
    RoutinePlacement? routinePlacement,
    int? iconCodePoint,
    int? dailyTarget,
    bool? reminderEnabled,
    String? reminderTime,
    int? xpReward,
    int? currentStreak,
    int? bestStreak,
    List<String>? completedDates,
    DateTime? createdAt,
    bool? isArchived,
    int? sortOrder,
  }) {
    return Habit(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      frequency: frequency ?? this.frequency,
      routinePlacement: routinePlacement ?? this.routinePlacement,
      iconCodePoint: iconCodePoint ?? this.iconCodePoint,
      dailyTarget: dailyTarget ?? this.dailyTarget,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderTime: reminderTime ?? this.reminderTime,
      xpReward: xpReward ?? this.xpReward,
      currentStreak: currentStreak ?? this.currentStreak,
      bestStreak: bestStreak ?? this.bestStreak,
      completedDates: completedDates ?? this.completedDates,
      createdAt: createdAt ?? this.createdAt,
      isArchived: isArchived ?? this.isArchived,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'category': category.toJson(),
    'frequency': frequency.name,
    'routinePlacement': routinePlacement.name,
    'iconCodePoint': iconCodePoint,
    'dailyTarget': dailyTarget,
    'reminderEnabled': reminderEnabled,
    'reminderTime': reminderTime,
    'xpReward': xpReward,
    'currentStreak': currentStreak,
    'bestStreak': bestStreak,
    'completedDates': completedDates,
    'createdAt': createdAt.toIso8601String(),
    'isArchived': isArchived,
    'sortOrder': sortOrder,
  };

  factory Habit.fromJson(Map<String, dynamic> json) {
    CategoryItem cat;
    if (json['category'] is Map<String, dynamic>) {
      cat = CategoryItem.fromJson(json['category'] as Map<String, dynamic>);
    } else {
      final catName = (json['category'] as String? ?? 'health').toLowerCase();
      cat = CategoryItem.defaults.firstWhere(
        (c) => c.name.toLowerCase() == catName || c.id == catName,
        orElse: () => CategoryItem.defaults.first,
      );
    }
    final rpName = json['routinePlacement'] as String? ?? 'anytime';
    final rp = RoutinePlacement.values.firstWhere(
      (e) => e.name == rpName,
      orElse: () => RoutinePlacement.anytime,
    );
    final freqName = json['frequency'] as String? ?? 'daily';
    final freq = HabitFrequency.values.firstWhere(
      (f) => f.name == freqName,
      orElse: () => HabitFrequency.daily,
    );
    return Habit(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      category: cat,
      frequency: freq,
      routinePlacement: rp,
      iconCodePoint: (json['iconCodePoint'] as num?)?.toInt() ?? 0xe3e7,
      dailyTarget: (json['dailyTarget'] as num?)?.toInt() ?? 1,
      reminderEnabled: json['reminderEnabled'] as bool? ?? false,
      reminderTime: json['reminderTime'] as String? ?? '20:00',
      xpReward: (json['xpReward'] as num?)?.toInt() ?? 30,
      currentStreak: (json['currentStreak'] as num?)?.toInt() ?? 0,
      bestStreak: (json['bestStreak'] as num?)?.toInt() ?? 0,
      completedDates:
          (json['completedDates'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      isArchived: json['isArchived'] as bool? ?? false,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }
}
