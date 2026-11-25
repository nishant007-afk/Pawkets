import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/leaderboard_entry.dart';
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

final liveLeaderboardProvider = FutureProvider<List<LeaderboardEntry>>((
  ref,
) async {
  final syncService = ref.watch(syncServiceProvider);
  final userProfile = ref.watch(profileProvider);
  final pet = ref.watch(petProvider);

  // Read-only: fetching the board never mutates cloud state. Upstream
  // pushes happen only from explicit local mutations (see habits_provider).
  return syncService.fetchLiveLeaderboard(
    currentUserProfile: userProfile,
    currentPet: pet,
  );
});

final leaderboardProvider = Provider<List<LeaderboardEntry>>((ref) {
  final asyncValue = ref.watch(liveLeaderboardProvider);
  return asyncValue.value ??
      [
        LeaderboardEntry(
          id: ref.watch(profileProvider).id,
          username: ref.watch(profileProvider).username,
          country: ref.watch(profileProvider).countryCode,
          petName: ref.watch(petProvider).name,
          petSpecies: ref.watch(petProvider).species,
          petLevel: ref.watch(petProvider).level,
          weeklyXp: ref.watch(profileProvider).weekXpAsOf(DateTime.now()),
          rankTier: ref.watch(profileProvider).rankTier,
          streakDays: StreakExperimentService.computeSanctuaryStreak(
            ref.watch(habitsProvider),
            DateTime.now(),
          ),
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

final tutorialTriggerProvider = StateProvider<bool>((ref) => false);
