import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../models/habit.dart';
import '../models/pet.dart';
import '../models/user_profile.dart';
import '../models/leaderboard_entry.dart';
import '../core/constants/game_constants.dart';
import '../services/remote_config_service.dart';
import '../services/storage_service.dart';
import '../services/sync_service.dart';
import '../services/telemetry_service.dart';
import '../services/widget_service.dart';

final storageServiceProvider = Provider<StorageService>((ref) {
  throw UnimplementedError('StorageService must be overridden in ProviderScope');
});

final syncServiceProvider = Provider<SyncService>((ref) {
  final storage = ref.watch(storageServiceProvider);
  final service = SyncService(storage);
  ref.onDispose(service.dispose);
  return service;
});

class PetNotifier extends Notifier<Pet> {
  @override
  Pet build() {
    final storage = ref.watch(storageServiceProvider);
    return storage.loadPet();
  }

  void addFoodXp(int amount) {
    state = state.copyWith(
      availableFoodXp: state.availableFoodXp + amount,
    );
    ref.read(storageServiceProvider).savePet(state);
  }

  /// Adds XP directly to the pet's level progress and simultaneously
  /// deposits the same amount into the treat bank, in a single atomic save.
  LevelUpEvent? addPetXp(int amount, {bool commitImmediately = true}) {
    if (amount <= 0) return null;

    int newCurrentXp = state.currentXp + amount;
    final oldLevel = state.level;
    int newLevel = state.level;
    final oldStage = PetStage.fromLevel(oldLevel);
    int newTotalFed = state.totalXpFed + amount;
    double newHappiness = (state.happiness + 0.1).clamp(0.0, 1.0);
    // Treat bank also receives the same amount - one combined write below.
    int newAvailableFood = state.availableFoodXp + amount;

    while (newCurrentXp >= GameConstants.xpForLevel(newLevel)) {
      newCurrentXp -= GameConstants.xpForLevel(newLevel);
      newLevel += 1;
    }

    final newStage = PetStage.fromLevel(newLevel);

    final resultingPet = state.copyWith(
      currentXp: newCurrentXp,
      level: newLevel,
      availableFoodXp: newAvailableFood,
      totalXpFed: newTotalFed,
      happiness: newHappiness,
      stage: newStage.stageNumber,
    );

    if (newLevel > oldLevel) {
      if (commitImmediately) {
        state = resultingPet;
        ref.read(storageServiceProvider).savePet(state);
      }
      return LevelUpEvent(
        oldLevel: oldLevel,
        newLevel: newLevel,
        oldStage: oldStage,
        newStage: newStage,
        resultingPet: resultingPet,
      );
    } else {
      state = resultingPet;
      ref.read(storageServiceProvider).savePet(state);
      return null;
    }
  }

  void deductPetXp(int amount) {
    if (amount <= 0) return;
    int newCurrentXp = state.currentXp - amount;
    int newLevel = state.level;
    while (newCurrentXp < 0 && newLevel > 1) {
      newLevel -= 1;
      newCurrentXp += GameConstants.xpForLevel(newLevel);
    }
    if (newCurrentXp < 0) newCurrentXp = 0;
    final newStage = PetStage.fromLevel(newLevel);
    state = state.copyWith(
      currentXp: newCurrentXp,
      level: newLevel,
      totalXpFed: (state.totalXpFed - amount).clamp(0, 99999999),
      stage: newStage.stageNumber,
    );
    ref.read(storageServiceProvider).savePet(state);
  }

  LevelUpEvent? feedPet(int amount, {bool commitImmediately = true}) {
    if (amount <= 0 || state.availableFoodXp <= 0) return null;
    final actualAmount = amount > state.availableFoodXp ? state.availableFoodXp : amount;

    int newAvailable = state.availableFoodXp - actualAmount;
    int newCurrentXp = state.currentXp + actualAmount;
    final oldLevel = state.level;
    int newLevel = state.level;
    final oldStage = PetStage.fromLevel(oldLevel);
    int newTotalFed = state.totalXpFed + actualAmount;
    double newHappiness = (state.happiness + 0.15).clamp(0.0, 1.0);

    while (newCurrentXp >= GameConstants.xpForLevel(newLevel)) {
      newCurrentXp -= GameConstants.xpForLevel(newLevel);
      newLevel += 1;
    }

    final newStage = PetStage.fromLevel(newLevel);

    final resultingPet = state.copyWith(
      currentXp: newCurrentXp,
      level: newLevel,
      availableFoodXp: newAvailable,
      totalXpFed: newTotalFed,
      happiness: newHappiness,
      stage: newStage.stageNumber,
    );

    if (newLevel > oldLevel) {
      if (commitImmediately) {
        state = resultingPet;
        ref.read(storageServiceProvider).savePet(state);
      }
      return LevelUpEvent(
        oldLevel: oldLevel,
        newLevel: newLevel,
        oldStage: oldStage,
        newStage: newStage,
        resultingPet: resultingPet,
      );
    } else {
      // Normal feed without level up always commits immediately
      state = resultingPet;
      ref.read(storageServiceProvider).savePet(state);
      return null;
    }
  }

  void commitPendingPet(Pet pet) {
    state = pet;
    ref.read(storageServiceProvider).savePet(state);
  }

  void setSpecies(PetSpecies species) {
    state = state.copyWith(species: species);
    ref.read(storageServiceProvider).savePet(state);
  }

  void addBonusFoodXp(int amount) {
    if (amount <= 0) return;
    state = state.copyWith(availableFoodXp: state.availableFoodXp + amount);
    ref.read(storageServiceProvider).savePet(state);
  }

  void rename(String name) {
    if (name.trim().isEmpty) return;
    state = state.copyWith(name: name.trim());
    ref.read(storageServiceProvider).savePet(state);
  }

  void reload(Pet pet) {
    state = pet;
  }
}

final petProvider = NotifierProvider<PetNotifier, Pet>(PetNotifier.new);

class ProfileNotifier extends Notifier<UserProfile> {
  @override
  UserProfile build() {
    final storage = ref.watch(storageServiceProvider);
    return storage.loadProfile();
  }

  void reload(UserProfile profile) {
    state = profile;
  }

  void addLifetimeXp(int xp) {
    state = state.copyWith(
      totalLifetimeXp: state.totalLifetimeXp + xp,
    );
    ref.read(storageServiceProvider).saveProfile(state);
  }

  void upgradeToPro() {
    state = state.copyWith(
      isPro: true,
      streakShields: state.streakShields < 3 ? 3 : state.streakShields,
    );
    ref.read(storageServiceProvider).saveProfile(state);
  }

  void updateUsername(String name) {
    if (name.trim().isEmpty) return;
    state = state.copyWith(username: name.trim());
    ref.read(storageServiceProvider).saveProfile(state);
  }

  bool useStreakShield() {
    if (state.streakShields <= 0) return false;
    state = state.copyWith(streakShields: state.streakShields - 1);
    ref.read(storageServiceProvider).saveProfile(state);
    return true;
  }
}

final profileProvider = NotifierProvider<ProfileNotifier, UserProfile>(ProfileNotifier.new);

class HabitsNotifier extends Notifier<List<Habit>> {
  @override
  List<Habit> build() {
    final storage = ref.watch(storageServiceProvider);
    return storage.loadHabits();
  }

  static String _todayKey() {
    final now = DateTime.now();
    final year = now.year.toString().padLeft(4, '0');
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  LevelUpEvent? toggleHabit(String id, {bool commitLevelUpImmediately = true}) {
    final today = _todayKey();
    LevelUpEvent? levelUpEvent;
    state = [
      for (final habit in state)
        if (habit.id == id)
          _toggleSingle(habit, today, commitLevelUpImmediately, (event) => levelUpEvent = event)
        else
          habit
    ];
    ref.read(storageServiceProvider).saveHabits(state);
    _triggerCloudBackup();
    return levelUpEvent;
  }

  Habit _toggleSingle(
    Habit habit,
    String today,
    bool commitLevelUpImmediately,
    void Function(LevelUpEvent?) onLevelUp,
  ) {
    final wasCompleted = habit.completedDates.contains(today);
    if (!wasCompleted) {
      // Anti-cheat verification: Count total habits completed today
      final alreadyCompletedToday = state.where((h) => h.completedDates.contains(today)).length;
      // Cap at GameConstants.maxDailyCompletionsCap (15 quests) to prevent artificial leaderboard inflation
      final effectiveXp = (alreadyCompletedToday < GameConstants.maxDailyCompletionsCap)
          ? habit.xpReward
          : 0;

      final updatedDates = [...habit.completedDates, today];
      final newStreak = habit.currentStreak + 1;
      final newBest = newStreak > habit.bestStreak ? newStreak : habit.bestStreak;

      if (effectiveXp > 0) {
        // Add XP directly to pet progress towards next level
        final levelUp = ref.read(petProvider.notifier).addPetXp(
              effectiveXp,
              commitImmediately: commitLevelUpImmediately,
            );
        onLevelUp(levelUp);

        // Add to lifetime XP for rank tier
        ref.read(profileProvider.notifier).addLifetimeXp(effectiveXp);
      }

      return habit.copyWith(
        completedDates: updatedDates,
        currentStreak: newStreak,
        bestStreak: newBest,
      );
    } else {
      final updatedDates = habit.completedDates.where((d) => d != today).toList();
      final newStreak = habit.currentStreak > 0 ? habit.currentStreak - 1 : 0;

      // Deduct XP if task is unchecked
      ref.read(petProvider.notifier).deductPetXp(habit.xpReward);

      return habit.copyWith(
        completedDates: updatedDates,
        currentStreak: newStreak,
      );
    }
  }

  bool addHabit({
    required String title,
    String description = '',
    required CategoryItem category,
    HabitFrequency frequency = HabitFrequency.daily,
    RoutinePlacement routinePlacement = RoutinePlacement.anytime,
    int iconCodePoint = 0xe3e7,
    int dailyTarget = 1,
    bool reminderEnabled = false,
    String reminderTime = '20:00',
    required int xpReward,
  }) {
    final profile = ref.read(profileProvider);
    if (!profile.isPro && state.length >= GameConstants.maxFreeHabits) {
      return false;
    }

    final newHabit = Habit(
      id: const Uuid().v4(),
      title: title.trim(),
      description: description.trim(),
      category: category,
      frequency: frequency,
      routinePlacement: routinePlacement,
      iconCodePoint: iconCodePoint,
      dailyTarget: dailyTarget,
      reminderEnabled: reminderEnabled,
      reminderTime: reminderTime,
      xpReward: xpReward,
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

  void _triggerCloudBackup() {
    try {
      final syncService = ref.read(syncServiceProvider);
      final profile = ref.read(profileProvider);
      final pet = ref.read(petProvider);
      syncService.backupUserData(profile: profile, pet: pet, habits: state).ignore();
      WidgetService.syncWidgetData(pet: pet, habits: state).ignore();
    } catch (_) {}
  }

  void reorderHabits(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= state.length || newIndex < 0 || newIndex > state.length) return;
    final list = List<Habit>.from(state);
    if (newIndex > oldIndex) {
      newIndex -= 1;
    }
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);

    // Update sortOrder indexes
    final reindexed = [
      for (int i = 0; i < list.length; i++) list[i].copyWith(sortOrder: i)
    ];

    state = reindexed;
    ref.read(storageServiceProvider).saveHabits(state);
    _triggerCloudBackup();
  }

  void toggleArchiveHabit(String id) {
    state = [
      for (final h in state)
        if (h.id == id) h.copyWith(isArchived: !h.isArchived) else h
    ];
    ref.read(storageServiceProvider).saveHabits(state);
    _triggerCloudBackup();
  }

  void updateHabit({
    required String id,
    required String title,
    String description = '',
    required CategoryItem category,
    required HabitFrequency frequency,
    RoutinePlacement routinePlacement = RoutinePlacement.anytime,
    int iconCodePoint = 0xe3e7,
    int dailyTarget = 1,
    bool reminderEnabled = false,
    String reminderTime = '20:00',
    required int xpReward,
  }) {
    state = [
      for (final h in state)
        if (h.id == id)
          h.copyWith(
            title: title.trim(),
            description: description.trim(),
            category: category,
            frequency: frequency,
            routinePlacement: routinePlacement,
            iconCodePoint: iconCodePoint,
            dailyTarget: dailyTarget,
            reminderEnabled: reminderEnabled,
            reminderTime: reminderTime,
            xpReward: xpReward,
          )
        else
          h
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

final habitsProvider = NotifierProvider<HabitsNotifier, List<Habit>>(HabitsNotifier.new);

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
    NotifierProvider<CategoriesNotifier, List<CategoryItem>>(CategoriesNotifier.new);

final syncStatusProvider = StreamProvider<SyncStatus>((ref) {
  final syncService = ref.watch(syncServiceProvider);
  return syncService.statusStream;
});

final liveLeaderboardProvider = FutureProvider<List<LeaderboardEntry>>((ref) async {
  final syncService = ref.watch(syncServiceProvider);
  final userProfile = ref.watch(profileProvider);
  final pet = ref.watch(petProvider);

  // Sync current user's local stats upstream in background
  syncService.syncUpstream(profile: userProfile, pet: pet).ignore();

  // Fetch live global leaderboard with local fallback
  return syncService.fetchLiveLeaderboard(
    currentUserProfile: userProfile,
    currentPet: pet,
  );
});

final leaderboardProvider = Provider<List<LeaderboardEntry>>((ref) {
  final asyncValue = ref.watch(liveLeaderboardProvider);
  return asyncValue.value ?? [
    LeaderboardEntry(
      id: ref.watch(profileProvider).id,
      username: ref.watch(profileProvider).username,
      country: ref.watch(profileProvider).countryCode,
      petName: ref.watch(petProvider).name,
      petSpecies: ref.watch(petProvider).species,
      petLevel: ref.watch(petProvider).level,
      weeklyXp: ref.watch(petProvider).totalXpFed,
      rankTier: ref.watch(profileProvider).rankTier,
      isCurrentUser: true,
    ),
  ];
});

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final storage = ref.watch(storageServiceProvider);
    final isDark = storage.loadDarkMode();
    return isDark ? ThemeMode.dark : ThemeMode.light;
  }

  void toggleTheme() {
    final isCurrentlyDark = state == ThemeMode.dark;
    final nextMode = isCurrentlyDark ? ThemeMode.light : ThemeMode.dark;
    state = nextMode;
    ref.read(storageServiceProvider).saveDarkMode(!isCurrentlyDark);
  }

  void setTheme(bool isDark) {
    state = isDark ? ThemeMode.dark : ThemeMode.light;
    ref.read(storageServiceProvider).saveDarkMode(isDark);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

final homeHabitsProvider = Provider<List<Habit>>((ref) {
  final habits = ref.watch(habitsProvider);
  final uncompleted = habits.where((h) => !h.isCompletedToday).toList();
  final completed = habits.where((h) => h.isCompletedToday).toList();
  return [...uncompleted, ...completed];
});

final remoteConfigServiceProvider = Provider<RemoteConfigService>((ref) {
  final storage = ref.watch(storageServiceProvider);
  return RemoteConfigService(storage.prefs);
});

final remoteConfigProvider = FutureProvider<RemoteConfig>((ref) async {
  final service = ref.watch(remoteConfigServiceProvider);
  return service.fetchRemoteConfig();
});

final telemetryServiceProvider = Provider<TelemetryService>((ref) {
  return TelemetryService.instance;
});

