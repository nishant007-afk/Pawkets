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
    CategoryItem(id: 'health', name: 'Health', color: Color(0xFF10B981)),
    CategoryItem(id: 'focus', name: 'Focus', color: Color(0xFF6366F1)),
    CategoryItem(id: 'mind', name: 'Mind', color: Color(0xFF8B5CF6)),
    CategoryItem(id: 'discipline', name: 'Discipline', color: Color(0xFFF59E0B)),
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
      color: Color((json['color'] as num?)?.toInt() ?? 0xFF10B981),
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

// Enum kept for backward compatibility with initial configs
enum HabitCategory {
  health(name: 'Health', color: Color(0xFF10B981)),
  focus(name: 'Focus', color: Color(0xFF6366F1)),
  mind(name: 'Mind', color: Color(0xFF8B5CF6)),
  discipline(name: 'Discipline', color: Color(0xFFF59E0B)),
  fitness(name: 'Fitness', color: Color(0xFFEF4444));

  const HabitCategory({required this.name, required this.color});
  final String name;
  final Color color;

  CategoryItem toCategoryItem() => CategoryItem(
        id: name.toLowerCase(),
        name: name,
        color: color,
        isCustom: false,
      );
}

enum HabitFrequency {
  daily(name: 'Today', subtitle: 'Resets daily at midnight'),
  weekly(name: 'Weekly', subtitle: 'Target to hit every week'),
  monthly(name: 'Monthly', subtitle: 'Longer cycle milestone');

  const HabitFrequency({required this.name, required this.subtitle});
  final String name;
  final String subtitle;

  /// Human-readable label for UI display.
  /// 'daily' shows as 'Daily' rather than the serialization-safe 'Today'.
  String get displayName {
    switch (this) {
      case HabitFrequency.daily:
        return 'Daily';
      case HabitFrequency.weekly:
        return 'Weekly';
      case HabitFrequency.monthly:
        return 'Monthly';
    }
  }
}

class Habit {
  final String id;
  final String title;
  final CategoryItem category;
  final HabitFrequency frequency;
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
    required this.category,
    this.frequency = HabitFrequency.daily,
    required this.xpReward,
    this.currentStreak = 0,
    this.bestStreak = 0,
    this.completedDates = const [],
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

  Habit copyWith({
    String? id,
    String? title,
    CategoryItem? category,
    HabitFrequency? frequency,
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
      category: category ?? this.category,
      frequency: frequency ?? this.frequency,
      xpReward: xpReward ?? this.xpReward,
      currentStreak: currentStreak ?? this.currentStreak,
      bestStreak: bestStreak ?? this.bestStreak,
      completedDates: completedDates ?? this.completedDates,
      createdAt: createdAt ?? this.createdAt,
      isArchived: isArchived ?? this.isArchived,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'category': category.toJson(),
      'frequency': frequency.name,
      'xpReward': xpReward,
      'currentStreak': currentStreak,
      'bestStreak': bestStreak,
      'completedDates': completedDates,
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
      category: cat,
      frequency: HabitFrequency.values.firstWhere(
        (f) => f.name == json['frequency'],
        orElse: () => HabitFrequency.daily,
      ),
      xpReward: (json['xpReward'] as num?)?.toInt() ?? 25,
      currentStreak: (json['currentStreak'] as num?)?.toInt() ?? 0,
      bestStreak: (json['bestStreak'] as num?)?.toInt() ?? 0,
      completedDates: (json['completedDates'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
      isArchived: json['isArchived'] as bool? ?? false,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }
}
