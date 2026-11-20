import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/pet.dart';
import '../models/habit.dart';

class WidgetHabitItem {
  final String id;
  final String title;

  const WidgetHabitItem({required this.id, required this.title});

  Map<String, dynamic> toJson() => {'id': id, 'title': title};

  factory WidgetHabitItem.fromJson(Map<String, dynamic> json) => WidgetHabitItem(
    id: json['id'] as String? ?? '',
    title: json['title'] as String? ?? '',
  );
}

class WidgetSyncData {
  final String petName;
  final String petSpecies;
  final int petLevel;
  final int petStage;
  final double happiness;
  final int remainingHabitsToday;
  final int completedHabitsToday;
  final int streak;
  final List<WidgetHabitItem> topHabits;
  final DateTime lastUpdated;

  const WidgetSyncData({
    required this.petName,
    required this.petSpecies,
    required this.petLevel,
    required this.petStage,
    required this.happiness,
    required this.remainingHabitsToday,
    required this.completedHabitsToday,
    required this.streak,
    this.topHabits = const [],
    required this.lastUpdated,
  });

  Map<String, dynamic> toJson() => {
    'petName': petName,
    'petSpecies': petSpecies,
    'petLevel': petLevel,
    'petStage': petStage,
    'happiness': happiness,
    'remainingHabitsToday': remainingHabitsToday,
    'completedHabitsToday': completedHabitsToday,
    'streak': streak,
    'topHabits': topHabits.map((h) => h.toJson()).toList(),
    'lastUpdated': lastUpdated.toIso8601String(),
  };

  factory WidgetSyncData.fromJson(Map<String, dynamic> json) {
    final rawTop = json['topHabits'] as List<dynamic>? ?? const [];
    return WidgetSyncData(
      petName: json['petName'] as String? ?? 'Rinzo',
      petSpecies: json['petSpecies'] as String? ?? 'Red Panda',
      petLevel: (json['petLevel'] as num?)?.toInt() ?? 1,
      petStage: (json['petStage'] as num?)?.toInt() ?? 1,
      happiness: (json['happiness'] as num?)?.toDouble() ?? 1.0,
      remainingHabitsToday: (json['remainingHabitsToday'] as num?)?.toInt() ?? 0,
      completedHabitsToday: (json['completedHabitsToday'] as num?)?.toInt() ?? 0,
      streak: (json['streak'] as num?)?.toInt() ?? 0,
      topHabits: rawTop
          .whereType<Map<String, dynamic>>()
          .map(WidgetHabitItem.fromJson)
          .toList(),
      lastUpdated: json['lastUpdated'] != null
          ? DateTime.parse(json['lastUpdated'] as String)
          : DateTime.now(),
    );
  }
}

class WidgetService {
  WidgetService._();

  static const String _widgetDataKey = 'hp_widget_payload_v1';

  /// Updates and exports home screen widget telemetry & top pending habits
  static Future<void> syncWidgetData({
    required Pet pet,
    required List<Habit> habits,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final activeTodayHabits = habits
          .where((h) => !h.isArchived && h.frequency == HabitFrequency.daily)
          .toList();
      final pendingToday = activeTodayHabits
          .where((h) => !h.isCompletedToday)
          .toList();
      final completedToday = activeTodayHabits.length - pendingToday.length;
      final remainingToday = pendingToday.length;

      final topHabits = pendingToday
          .take(3)
          .map((h) => WidgetHabitItem(id: h.id, title: h.title))
          .toList();

      final highestStreak = habits.fold<int>(
        0,
        (prev, h) => h.currentStreak > prev ? h.currentStreak : prev,
      );

      final payload = WidgetSyncData(
        petName: pet.name,
        petSpecies: pet.species.name,
        petLevel: pet.level,
        petStage: pet.stage,
        happiness: pet.happiness,
        remainingHabitsToday: remainingToday,
        completedHabitsToday: completedToday,
        streak: highestStreak,
        topHabits: topHabits,
        lastUpdated: DateTime.now(),
      );

      await prefs.setString(_widgetDataKey, jsonEncode(payload.toJson()));

      // Push data to home_widget for native Android/iOS widget
      final xpProgress = pet.currentXp / pet.requiredXpForNextLevel;
      await HomeWidget.saveWidgetData('pet_name', pet.name);
      await HomeWidget.saveWidgetData('pet_level', pet.level.toString());
      await HomeWidget.saveWidgetData('pet_species', pet.species.name);
      await HomeWidget.saveWidgetData(
        'habits_completed',
        completedToday.toString(),
      );
      await HomeWidget.saveWidgetData(
        'habits_total',
        activeTodayHabits.length.toString(),
      );
      await HomeWidget.saveWidgetData(
        'current_streak',
        highestStreak.toString(),
      );
      await HomeWidget.saveWidgetData(
        'xp_progress',
        xpProgress.toStringAsFixed(1),
      );
      for (int i = 0; i < 3; i++) {
        final item = i < topHabits.length ? topHabits[i] : null;
        await HomeWidget.saveWidgetData('top_habit_${i + 1}_id', item?.id ?? '');
        await HomeWidget.saveWidgetData(
          'top_habit_${i + 1}_title',
          item?.title ?? '',
        );
      }
      await HomeWidget.updateWidget(
        qualifiedAndroidName: 'com.habitpet.habit_pet.PetWidget',
      );
    } catch (e) {
      debugPrint('Widget telemetry sync notice: $e');
    }
  }

  /// Convenience method to trigger a widget refresh without recomputing data
  static Future<void> updateWidget() async {
    try {
      await HomeWidget.updateWidget(
        qualifiedAndroidName: 'com.habitpet.habit_pet.PetWidget',
      );
    } catch (e) {
      debugPrint('Widget update notice: $e');
    }
  }

  /// Loads current cached widget payload
  static Future<WidgetSyncData?> getLatestWidgetData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_widgetDataKey);
      if (raw == null || raw.isEmpty) return null;
      return WidgetSyncData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }
}
