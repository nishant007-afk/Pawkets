import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:habit_pet/models/habit.dart';
import 'package:habit_pet/services/daily_quest_service.dart';

Habit _habit(String id) => Habit(
  id: id,
  title: 'Habit $id',
  category: HabitCategory.health.toCategoryItem(),
  frequency: HabitFrequency.daily,
  xpReward: 15,
  createdAt: DateTime(2026),
);

void main() {
  test('no habits means no quests', () {
    final quests = DailyQuestService.build(
      habits: const [],
      completedToday: 0,
      fedToday: false,
      claimed: const {},
    );
    expect(quests, isEmpty);
  });

  test('the stretch quest shrinks to the number of habits', () {
    final quests = DailyQuestService.build(
      habits: [_habit('a'), _habit('b')],
      completedToday: 1,
      fedToday: false,
      claimed: const {},
    );
    final triple = quests.firstWhere((q) => q.id == 'triple');
    expect(triple.target, 2);
    expect(triple.progress, 1);
    expect(triple.label, 'Complete 2 rituals');
  });

  test('quests become claimable only when complete', () {
    final quests = DailyQuestService.build(
      habits: [_habit('a')],
      completedToday: 1,
      fedToday: false,
      claimed: const {},
    );
    expect(quests.firstWhere((q) => q.id == 'first').canClaim, isTrue);
    expect(quests.firstWhere((q) => q.id == 'feed').canClaim, isFalse);

    final claimed = DailyQuestService.build(
      habits: [_habit('a')],
      completedToday: 1,
      fedToday: true,
      claimed: const {'first'},
    );
    expect(claimed.firstWhere((q) => q.id == 'first').canClaim, isFalse);
    expect(claimed.firstWhere((q) => q.id == 'feed').canClaim, isTrue);
  });

  test('claims and feed flags reset with the next day', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final day = DateTime(2026, 12, 23, 10);
    final tomorrow = day.add(const Duration(days: 1));

    await DailyQuestService.markClaimed(prefs, 'first', now: day);
    await DailyQuestService.markFed(prefs, now: day);

    expect(DailyQuestService.claimed(prefs, now: day), {'first'});
    expect(DailyQuestService.wasFedToday(prefs, now: day), isTrue);

    expect(DailyQuestService.claimed(prefs, now: tomorrow), isEmpty);
    expect(DailyQuestService.wasFedToday(prefs, now: tomorrow), isFalse);
  });

  test('progress is clamped to the target', () {
    final quests = DailyQuestService.build(
      habits: [_habit('a')],
      completedToday: 9,
      fedToday: true,
      claimed: const {},
    );
    for (final quest in quests) {
      expect(quest.progress, lessThanOrEqualTo(quest.target));
    }
  });
}
