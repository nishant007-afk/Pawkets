import 'package:flutter_test/flutter_test.dart';
import 'package:habit_pet/core/security/security_utils.dart';
import 'package:habit_pet/models/habit.dart';
import 'package:habit_pet/services/streak_experiment_service.dart';
import 'package:habit_pet/services/widget_service.dart';

void main() {
  group('SecurityUtils Google ownerSecret determinism', () {
    test('derives identical ownerSecret for same email and Google ID', () {
      const email = 'nishant@example.com';
      const googleId = 'google_uid_123456';
      final a = SecurityUtils.deriveOwnerSecret(email, 'google_oauth:$googleId');
      final b = SecurityUtils.deriveOwnerSecret(email, 'google_oauth:$googleId');
      final other = SecurityUtils.deriveOwnerSecret(email, 'google_oauth:other');

      expect(a, equals(b));
      expect(a, isNot(equals(other)));
    });
  });

  group('WidgetSyncData serialization', () {
    test('preserves topHabits across JSON round-trip', () {
      final data = WidgetSyncData(
        petName: 'Mochi',
        petSpecies: 'Snow Leopard',
        petLevel: 4,
        petStage: 2,
        happiness: 0.9,
        remainingHabitsToday: 2,
        completedHabitsToday: 1,
        streak: 6,
        topHabits: const [
          WidgetHabitItem(id: 'h1', title: 'Drink water'),
          WidgetHabitItem(id: 'h2', title: 'Read 10 pages'),
        ],
        lastUpdated: DateTime(2026, 11, 20, 9, 0),
      );

      final decoded = WidgetSyncData.fromJson(data.toJson());
      expect(decoded.petName, equals('Mochi'));
      expect(decoded.topHabits.length, equals(2));
      expect(decoded.topHabits.first.id, equals('h1'));
      expect(decoded.topHabits.last.title, equals('Read 10 pages'));
    });
  });

  group('StreakExperimentService', () {
    test('counts 1 completed habit per day toward sanctuary streak', () {
      final now = DateTime(2026, 11, 20, 12, 0);
      final today = Habit.formatDate(now);
      final yesterday = Habit.formatDate(now.subtract(const Duration(days: 1)));

      final habits = [
        Habit(
          id: 'h1',
          title: 'Walk',
          category: const CategoryItem(
            id: 'fitness',
            name: 'Fitness',
            iconCodePoint: 0,
            colorValue: 0xFF4A7C59,
          ),
          frequency: HabitFrequency.daily,
          timeOfDay: HabitTimeOfDay.morning,
          xpReward: 20,
          currentStreak: 2,
          bestStreak: 2,
          completedDates: [yesterday, today],
          createdAt: now.subtract(const Duration(days: 3)),
        ),
      ];

      expect(StreakExperimentService.computeSanctuaryStreak(habits, now), equals(2));
    });
  });
}
