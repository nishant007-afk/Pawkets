import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/leaderboard_entry.dart';
import '../services/daily_quest_service.dart';
import '../services/storage_service.dart';
import '../services/streak_experiment_service.dart';
import '../services/sync_service.dart';
import '../services/telemetry_service.dart';
import 'habits_provider.dart';
import 'pet_provider.dart';
import 'profile_provider.dart';

export 'pet_provider.dart';
export 'profile_provider.dart';
export 'habits_provider.dart';

final storageServiceProvider = Provider<StorageService>((ref) {
  throw UnimplementedError(
    'StorageService must be overridden in ProviderScope',
  );
});

final syncServiceProvider = Provider<SyncService>((ref) {
  final storage = ref.watch(storageServiceProvider);
  final service = SyncService(storage);
  ref.onDispose(service.dispose);
  return service;
});

final syncStatusProvider = StreamProvider<SyncStatus>((ref) {
  final syncService = ref.watch(syncServiceProvider);
  return syncService.statusStream;
});

/// Sanctuary streak shared by every screen. Riverpod computes it once per
/// habits change instead of each watching screen recomputing it per build.
final sanctuaryStreakProvider = Provider<int>((ref) {
  return StreakExperimentService.computeSanctuaryStreak(
    ref.watch(habitsProvider),
    DateTime.now(),
  );
});

/// Ids of today's quests already rewarded, mirrored in memory so the card
/// rebuilds immediately after a claim.
final questClaimsProvider = StateProvider<Set<String>>((ref) {
  return DailyQuestService.claimed(ref.watch(storageServiceProvider).prefs);
});

/// Whether the companion has been fed today (prefs are not reactive).
final fedTodayProvider = StateProvider<bool>((ref) {
  return DailyQuestService.wasFedToday(
    ref.watch(storageServiceProvider).prefs,
  );
});

/// Today's small objectives, derived from the user's own habits.
final dailyQuestsProvider = Provider<List<DailyQuest>>((ref) {
  final habits = ref.watch(habitsProvider);
  final completedToday = habits
      .where((h) => !h.isArchived && h.isCompletedToday)
      .length;
  return DailyQuestService.build(
    habits: habits,
    completedToday: completedToday,
    fedToday: ref.watch(fedTodayProvider),
    claimed: ref.watch(questClaimsProvider),
  );
});

final liveLeaderboardProvider = FutureProvider<List<LeaderboardEntry>>((
  ref,
) async {
  final syncService = ref.watch(syncServiceProvider);
  // Only refetch when a field the board actually displays changes.
  // Watching the full profile/pet objects refetched (or at least rebuilt
  // the future) on every dewdrop/pet-food change.
  ref.watch(
    profileProvider.select(
      (p) => (
        p.id,
        p.effectiveDisplayName,
        p.countryCode,
        p.weekXp,
        p.weekStartKey,
        p.rankTier,
      ),
    ),
  );
  ref.watch(petProvider.select((p) => (p.name, p.species, p.level)));

  // Read-only: fetching the board never mutates cloud state. Upstream
  // pushes happen only from explicit local mutations (see habits_provider).
  return syncService.fetchLiveLeaderboard(
    currentUserProfile: ref.read(profileProvider),
    currentPet: ref.read(petProvider),
  );
});

final leaderboardProvider = Provider<List<LeaderboardEntry>>((ref) {
  final asyncValue = ref.watch(liveLeaderboardProvider);
  if (asyncValue.value != null) return asyncValue.value!;
  final profile = ref.watch(profileProvider);
  final pet = ref.watch(petProvider);
  return [
    LeaderboardEntry(
      id: profile.id,
      username: profile.username,
      country: profile.countryCode,
      petName: pet.name,
      petSpecies: pet.species,
      petLevel: pet.level,
      weeklyXp: profile.weekXpAsOf(DateTime.now()),
      rankTier: profile.rankTier,
      streakDays: ref.watch(sanctuaryStreakProvider),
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

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

final telemetryServiceProvider = Provider<TelemetryService>((ref) {
  return TelemetryService.instance;
});
