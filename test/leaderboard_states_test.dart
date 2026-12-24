import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:habit_pet/core/constants/game_constants.dart';
import 'package:habit_pet/core/theme/game_theme.dart';
import 'package:habit_pet/models/habit.dart';
import 'package:habit_pet/models/leaderboard_entry.dart';
import 'package:habit_pet/models/pet.dart';
import 'package:habit_pet/models/user_profile.dart';
import 'package:habit_pet/providers/app_providers.dart';
import 'package:habit_pet/services/storage_service.dart';
import 'package:habit_pet/services/sync_service.dart';
import 'package:habit_pet/ui/screens/leaderboard_screen.dart';
import 'package:habit_pet/ui/widgets/shimmer_skeleton.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<StorageService> seed() async {
    SharedPreferences.setMockInitialValues({
      'hp_seen_tutorial_v1': true,
      'hp_selected_starter_pet_guest_v5': true,
    });
    final prefs = await SharedPreferences.getInstance();
    final storage = StorageService(prefs);
    await storage.savePet(
      const Pet(
        id: 'pet_user',
        name: 'Pippa',
        species: PetSpecies.redPanda,
        level: 3,
        stage: 2,
      ),
    );
    await storage.saveHabits([
      Habit(
        id: 'h1',
        title: 'Mindful Hydration',
        category: HabitCategory.health.toCategoryItem(),
        frequency: HabitFrequency.daily,
        xpReward: 15,
        completedDates: [Habit.formatDate(DateTime(2026, 12, 23))],
        createdAt: DateTime(2026, 1, 1),
      ),
    ]);
    await storage.saveProfile(
      const UserProfile(
        id: 'user_local_1',
        username: 'Pathfinder',
        dewdrops: 200,
      ),
    );
    return storage;
  }

  LeaderboardEntry entry({
    required String id,
    required String name,
    required int xp,
    required RankTier tier,
    bool isCurrentUser = false,
    int streak = 0,
  }) {
    return LeaderboardEntry(
      id: id,
      username: name,
      country: 'US',
      petName: 'Pet $name',
      petSpecies: PetSpecies.redPanda,
      petLevel: 3,
      weeklyXp: xp,
      rankTier: tier,
      streakDays: streak,
      isCurrentUser: isCurrentUser,
    );
  }

  Future<void> pumpLeaderboard(
    WidgetTester tester,
    StorageService storage, {
    required Future<List<LeaderboardEntry>> Function() leaderboard,
    SyncStatus syncStatus = SyncStatus.onlineLive,
    Size size = const Size(393, 852),
    double scale = 1,
    bool disableAnimations = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          liveLeaderboardProvider.overrideWith((ref) => leaderboard()),
          syncStatusProvider.overrideWith((ref) => Stream.value(syncStatus)),
        ],
        child: MaterialApp(
          theme: GameTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              disableAnimations: disableAnimations,
            ),
            child: child!,
          ),
          home: const LeaderboardScreen(),
        ),
      ),
    );
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('shows the loading skeleton before rankings arrive', (
    tester,
  ) async {
    final storage = await seed();
    final completer = Completer<List<LeaderboardEntry>>();

    await pumpLeaderboard(tester, storage, leaderboard: () => completer.future);
    // First frame: future is pending.
    await tester.pump();

    expect(find.byType(LeaderboardSkeleton), findsOneWidget);
    expect(find.text('Showing last synced rankings'), findsNothing);

    // Complete to avoid a pending-timer/test hang.
    completer.complete(const []);
    await settle(tester);
  });

  testWidgets('shows the offline note when sync is using cached rankings', (
    tester,
  ) async {
    final storage = await seed();

    await pumpLeaderboard(
      tester,
      storage,
      syncStatus: SyncStatus.offlineCached,
      leaderboard: () async => [
        entry(
          id: 'user_local_1',
          name: 'Pathfinder',
          xp: 120,
          tier: RankTier.bronze,
          isCurrentUser: true,
          streak: 3,
        ),
      ],
    );
    await settle(tester);

    expect(find.text('Showing last synced rankings'), findsOneWidget);
    expect(find.byType(LeaderboardSkeleton), findsNothing);
  });

  testWidgets('hides the offline note when rankings are live', (tester) async {
    final storage = await seed();

    await pumpLeaderboard(
      tester,
      storage,
      syncStatus: SyncStatus.onlineLive,
      leaderboard: () async => [
        entry(
          id: 'user_local_1',
          name: 'Pathfinder',
          xp: 120,
          tier: RankTier.bronze,
          isCurrentUser: true,
        ),
      ],
    );
    await settle(tester);

    expect(find.text('Showing last synced rankings'), findsNothing);
  });

  testWidgets('renders a populated podium and standings list', (tester) async {
    final storage = await seed();

    await pumpLeaderboard(
      tester,
      storage,
      leaderboard: () async => [
        entry(id: 'u1', name: 'Ava', xp: 500, tier: RankTier.gold, streak: 9),
        entry(id: 'u2', name: 'Ben', xp: 400, tier: RankTier.silver, streak: 4),
        entry(id: 'u3', name: 'Cam', xp: 300, tier: RankTier.silver, streak: 2),
        entry(
          id: 'user_local_1',
          name: 'Pathfinder',
          xp: 120,
          tier: RankTier.bronze,
          isCurrentUser: true,
          streak: 1,
        ),
      ],
    );
    await settle(tester);

    expect(find.text('Ava'), findsOneWidget);
    expect(find.text('Ben'), findsOneWidget);
    expect(find.text('Cam'), findsOneWidget);
    expect(find.text('Pathfinder'), findsOneWidget);
    expect(find.text('The Woodland Arena Awaits!'), findsNothing);
  });

  testWidgets('renders the empty arena state when there are no rankings', (
    tester,
  ) async {
    final storage = await seed();

    await pumpLeaderboard(tester, storage, leaderboard: () async => const []);
    await settle(tester);

    expect(find.text('The Woodland Arena Awaits!'), findsOneWidget);
    expect(find.byType(LeaderboardSkeleton), findsNothing);
  });

  testWidgets('loading skeleton survives a 320px landscape viewport', (
    tester,
  ) async {
    final storage = await seed();
    final completer = Completer<List<LeaderboardEntry>>();

    await pumpLeaderboard(
      tester,
      storage,
      leaderboard: () => completer.future,
      size: const Size(568, 320),
    );
    await tester.pump();

    expect(find.byType(LeaderboardSkeleton), findsOneWidget);
    expect(tester.takeException(), isNull);

    completer.complete(const []);
    await settle(tester);
  });
}
