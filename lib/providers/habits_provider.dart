import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../models/habit.dart';
import '../core/constants/game_constants.dart';
import '../services/adventure_service.dart';
import '../services/notification_service.dart';
import '../services/widget_service.dart';
import 'app_providers.dart';

/// Outcome of a single habit toggle.
class HabitToggleResult {
  const HabitToggleResult({
    this.xpAwarded = 0,
    this.capReached = false,
    this.completed = false,
  });

  /// Points actually granted (0 when the daily cap was hit).
  final int xpAwarded;

  /// True when the daily anti-spam cap blocked this completion's points.
  final bool capReached;

  /// True when the habit ended up checked, false when it was unchecked.
  final bool completed;
}

class HabitsNotifier extends Notifier<List<Habit>> {
  Timer? _backupTimer;

  @override
  List<Habit> build() {
    final storage = ref.watch(storageServiceProvider);
    final rawHabits = storage.loadHabits();
    return _applyRollover(rawHabits);
  }

  // ── Daily rollover ──────────────────────────────────────────────────────
  //
  // Runs at most once per calendar day per scope. It does two things:
  //   1. Recomputes every cached streak from the dates (source of truth).
  //   2. Offers a streak shield for a freshly detected single-period gap
  //      when the habit was on a streak before it - one shield per day,
  //      regardless of how many habits it protects.

  List<Habit> _applyRollover(List<Habit> habits) {
    final storage = ref.read(storageServiceProvider);
    final now = DateTime.now();
    final todayKey = Habit.formatDate(now);
    if (storage.loadLastRolloverDate() == todayKey) return habits;
    storage.saveLastRolloverDate(todayKey);
    storage.pruneDateScopedKeys();
    if (habits.isEmpty) return habits;

    final needsShield = <Habit>[];
    for (final h in habits) {
      if (h.isArchived) continue;
      final gapIdx = h.shiftPeriodIndex(h.periodIndex(now), -1);
      if (h.isPeriodCovered(gapIdx)) continue;
      final priorIdx = h.shiftPeriodIndex(gapIdx, -1);
      if (h.streakEndingAt(priorIdx) > 0) needsShield.add(h);
    }

    var useShield = false;
    if (needsShield.isNotEmpty) {
      final profile = ref.read(profileProvider);
      useShield = profile.streakShields > 0;
      if (useShield) {
        // Spend exactly one shield for the day. The decrement must happen
        // after this provider finishes initializing - modifying another
        // provider during build() is forbidden by Riverpod (assertion in
        // debug builds). The habit-side shielded dates are applied below
        // synchronously; the profile catch-up lands before the next frame.
        Future.microtask(() {
          try {
            ref.read(profileProvider.notifier).useStreakShield();
          } catch (_) {
            // Container disposed before the microtask ran - nothing to spend.
          }
        });
      }
    }

    var changed = false;
    final updated = <Habit>[];
    for (final h in habits) {
      var next = h;
      if (useShield && needsShield.contains(h)) {
        final gapIdx = h.shiftPeriodIndex(h.periodIndex(now), -1);
        next = next.copyWith(
          shieldedDates: [
            ...next.shieldedDates,
            Habit.formatDate(h.dateInPeriod(gapIdx)),
          ],
        );
      }
      final recompute = next.withStreakRecomputed(now);
      final trimmed = recompute.withOldDatesTrimmed(
        now,
        GameConstants.completedDateRetentionDays,
      );
      if (!identical(trimmed, next) || !identical(next, h)) changed = true;
      updated.add(trimmed);
    }

    if (changed) {
      storage.saveHabits(updated);
    }
    return updated;
  }

  /// Re-applies the daily rollover if the calendar day changed while the
  /// app stayed in memory (A10: long sessions must still roll over).
  /// Cheap no-op once the day's marker is written.
  List<Habit> recheckRollover() {
    final storage = ref.read(storageServiceProvider);
    final previousMarker = storage.loadLastRolloverDate();
    final updated = _applyRollover(state);
    final dayChanged = storage.loadLastRolloverDate() != previousMarker;
    if (!identical(updated, state) || dayChanged) {
      // A new calendar day must notify listeners even when the stored habit
      // objects are unchanged, otherwise the dashboard can keep showing
      // yesterday's completion state until some other state change happens.
      state = updated;
      _triggerCloudBackup();
      try {
        final pet = ref.read(petProvider);
        WidgetService.syncWidgetData(pet: pet, habits: state).catchError((e) {
          debugPrint('Widget sync error: $e');
          return true;
        });
      } catch (_) {}
    }
    return updated;
  }

  // ── Toggling ───────────────────────────────────────────────────────────

  HabitToggleResult toggleHabit(String id) {
    final today = Habit.formatDate(DateTime.now());
    final index = state.indexWhere((h) => h.id == id);
    if (index < 0) return const HabitToggleResult();
    final habit = state[index];

    final wasCompleted = habit.completedDates.contains(today);
    int granted = 0;
    var capReached = false;
    Habit updated;

    if (!wasCompleted) {
      final isDoubleXp = ref.read(profileProvider).isDoubleXpActive;
      final baseReward = isDoubleXp ? habit.xpReward * 2 : habit.xpReward;
      final earnedSoFar = state
          .where(
            (h) =>
                !h.isArchived &&
                h.id != habit.id &&
                h.completedDates.contains(today),
          )
          .length;
      capReached = earnedSoFar >= GameConstants.maxDailyCompletionsCap;
      granted = capReached ? 0 : baseReward;

      updated = habit.copyWith(
        completedDates: [...habit.completedDates, today],
        xpAwardedDate: today,
        xpAwardedAmount: granted,
      );
    } else {
      // Undo exactly what was granted for today.
      if (habit.xpAwardedDate == today && habit.xpAwardedAmount > 0) {
        granted = -habit.xpAwardedAmount;
      }
      updated = habit.copyWith(
        completedDates: habit.completedDates.where((d) => d != today).toList(),
        clearXpAward: true,
      );
    }

    updated = updated.withStreakRecomputed(DateTime.now());

    final next = List<Habit>.from(state);
    next[index] = updated;
    state = next;

    // Side effects, applied after the state is consistent. Each notifier
    // applies its part as one state write + one save, not two.
    if (granted > 0) {
      ref
          .read(petProvider.notifier)
          .grantHabitRewards(
            granted,
            adventureEnergyAmount: AdventureService.energyPerHabit,
          );
      ref
          .read(profileProvider.notifier)
          .applyHabitCompletion(xpDelta: granted, dewdropsDelta: 5);
    } else if (granted < 0) {
      ref
          .read(petProvider.notifier)
          .revertHabitRewards(
            -granted,
            adventureEnergyAmount: AdventureService.energyPerHabit,
          );
      ref
          .read(profileProvider.notifier)
          .applyHabitCompletion(xpDelta: granted, dewdropsDelta: -5);
    }

    // Reminders are daily repeats tied to the habit, not to today's
    // completion - they stay scheduled after a completion and are only
    // cancelled when the habit itself is deleted.

    ref.read(storageServiceProvider).saveHabits(state);
    _triggerCloudBackup();

    return HabitToggleResult(
      xpAwarded: granted,
      capReached: capReached,
      completed: !wasCompleted,
    );
  }

  /// Toggles a habit for an arbitrary calendar date (past or present).
  ///
  /// Backfilled days update history only - they never award XP, treats or
  /// currency. Otherwise a user could farm unlimited XP by ticking old
  /// dates, and undoing such a tick would claw back points that were never
  /// granted. Future days are rejected outright.
  HabitToggleResult toggleHabitForDate(String id, DateTime targetDate) {
    final targetStr = Habit.formatDate(targetDate);
    final todayStr = Habit.formatDate(DateTime.now());
    if (targetStr == todayStr) {
      return toggleHabit(id);
    }
    if (targetStr.compareTo(todayStr) > 0) {
      // A day cannot be completed before it happens.
      return const HabitToggleResult();
    }

    final index = state.indexWhere((h) => h.id == id);
    if (index < 0) return const HabitToggleResult();
    final habit = state[index];

    final wasCompleted = habit.completedDates.contains(targetStr);
    Habit updated;

    if (!wasCompleted) {
      updated = habit.copyWith(
        completedDates: [...habit.completedDates, targetStr],
      );
    } else {
      updated = habit.copyWith(
        completedDates: habit.completedDates
            .where((d) => d != targetStr)
            .toList(),
      );
    }

    updated = updated.withStreakRecomputed(DateTime.now());

    final next = List<Habit>.from(state);
    next[index] = updated;
    state = next;

    ref.read(storageServiceProvider).saveHabits(state);
    _triggerCloudBackup();

    return HabitToggleResult(completed: !wasCompleted);
  }

  // ── CRUD ───────────────────────────────────────────────────────────────

  /// Absorbs a missed day ([dateKey]) of [id] via a streak shield and
  /// recomputes the streak. Returns false when there is nothing to absorb.
  /// The caller is responsible for spending the shield on the profile.
  bool useShieldOn(String id, String dateKey) {
    final index = state.indexWhere((h) => h.id == id);
    if (index < 0) return false;
    final habit = state[index];
    if (habit.shieldedDates.contains(dateKey) ||
        habit.completedDates.contains(dateKey)) {
      return false;
    }
    final next = List<Habit>.from(state);
    next[index] = habit
        .copyWith(shieldedDates: [...habit.shieldedDates, dateKey])
        .withStreakRecomputed(DateTime.now());
    state = next;
    ref.read(storageServiceProvider).saveHabits(state);
    _triggerCloudBackup();
    return true;
  }

  bool addHabit({
    String? id,
    required String title,
    required CategoryItem category,
    HabitFrequency frequency = HabitFrequency.daily,
    HabitTimeOfDay timeOfDay = HabitTimeOfDay.anytime,
    required int xpReward,
    String? description,
  }) {
    final activeCount = state.where((h) => !h.isArchived).length;
    if (activeCount >= GameConstants.maxHabits) {
      return false;
    }
    final trimmedDescription = description?.trim();
    final newHabit = Habit(
      id: id ?? const Uuid().v4(),
      title: title.trim(),
      description: (trimmedDescription == null || trimmedDescription.isEmpty)
          ? null
          : trimmedDescription,
      category: category,
      frequency: frequency,
      timeOfDay: timeOfDay,
      xpReward: GameConstants.clampXpReward(xpReward),
      currentStreak: 0,
      bestStreak: 0,
      completedDates: [],
      createdAt: DateTime.now(),
    );

    state = [...state, newHabit];
    ref.read(storageServiceProvider).saveHabits(state);
    _triggerCloudBackup();
    return true;
  }

  void updateHabit({
    required String id,
    required String title,
    required HabitTimeOfDay timeOfDay,
    required int xpReward,
    required String description,
    required bool clearDescription,
    HabitFrequency? frequency,
    CategoryItem? category,
  }) {
    state = [
      for (final h in state)
        if (h.id == id)
          h.copyWith(
            title: title.trim(),
            timeOfDay: timeOfDay,
            xpReward: GameConstants.clampXpReward(xpReward),
            description: description,
            clearDescription: clearDescription,
            frequency: frequency,
            category: category,
          )
        else
          h,
    ];
    ref.read(storageServiceProvider).saveHabits(state);
    _triggerCloudBackup();
  }

  void restoreHabit(Habit habit) {
    if (state.any((h) => h.id == habit.id)) return;
    state = [...state, habit];
    ref.read(storageServiceProvider).saveHabits(state);
    _triggerCloudBackup();
  }

  void _triggerCloudBackup() {
    if (kIsWeb || Platform.environment.containsKey('FLUTTER_TEST')) return;
    _backupTimer?.cancel();
    _backupTimer = Timer(const Duration(seconds: 3), () {
      try {
        // Keep the daily reminder digest in sync with current state.
        final storage = ref.read(storageServiceProvider);
        NotificationService.refreshDailyReminder(
          remindersEnabled: storage.loadDailyReminders(),
          reminderTime: storage.loadDailyReminderTime(),
          habits: state,
        ).catchError((e) {
          debugPrint('Reminder refresh error: $e');
          return true;
        });

        final syncService = ref.read(syncServiceProvider);
        final profile = ref.read(profileProvider);
        final pet = ref.read(petProvider);
        syncService.syncUpstream(profile: profile, pet: pet).catchError((e) {
          debugPrint('Sync upstream error: $e');
          return true;
        });
        syncService
            .backupUserData(profile: profile, pet: pet, habits: state)
            .catchError((e) {
              debugPrint('Backup error: $e');
              return true;
            });
        WidgetService.syncWidgetData(pet: pet, habits: state).catchError((e) {
          debugPrint('Widget sync error: $e');
          return true;
        });
      } catch (_) {}
    });
  }

  void reorderHabits(int oldIndex, int newIndex) {
    if (oldIndex < 0 ||
        oldIndex >= state.length ||
        newIndex < 0 ||
        newIndex > state.length) {
      return;
    }
    final list = List<Habit>.from(state);
    if (newIndex > oldIndex) {
      newIndex -= 1;
    }
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);

    final reindexed = [
      for (int i = 0; i < list.length; i++) list[i].copyWith(sortOrder: i),
    ];

    state = reindexed;
    ref.read(storageServiceProvider).saveHabits(state);
    _triggerCloudBackup();
  }

  void toggleArchiveHabit(String id) {
    state = [
      for (final h in state)
        if (h.id == id) h.copyWith(isArchived: !h.isArchived) else h,
    ];
    ref.read(storageServiceProvider).saveHabits(state);
    _triggerCloudBackup();
  }

  void deleteHabit(String id) {
    state = state.where((h) => h.id != id).toList();
    ref.read(storageServiceProvider).saveHabits(state);
    _triggerCloudBackup();
  }

  void reload(List<Habit> habits) {
    state = habits;
  }
}

final habitsProvider = NotifierProvider<HabitsNotifier, List<Habit>>(
  HabitsNotifier.new,
);

class CategoriesNotifier extends Notifier<List<CategoryItem>> {
  @override
  List<CategoryItem> build() {
    final storage = ref.watch(storageServiceProvider);
    final custom = storage.loadCustomCategories();
    return [...CategoryItem.defaults, ...custom];
  }

  void addCustomCategory(String name, Color color) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;

    final id = 'custom_${DateTime.now().millisecondsSinceEpoch}';
    final newItem = CategoryItem(
      id: id,
      name: trimmed,
      color: color,
      isCustom: true,
    );

    state = [...state, newItem];
    final customOnly = state.where((c) => c.isCustom).toList();
    ref.read(storageServiceProvider).saveCustomCategories(customOnly);
  }
}

final categoriesProvider =
    NotifierProvider<CategoriesNotifier, List<CategoryItem>>(
      CategoriesNotifier.new,
    );
