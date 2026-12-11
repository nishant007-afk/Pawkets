import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:habit_pet/core/constants/game_constants.dart';
import 'package:habit_pet/core/theme/game_theme.dart';
import 'package:habit_pet/models/habit.dart';
import 'package:habit_pet/models/pet.dart';
import 'package:habit_pet/providers/app_providers.dart';
import 'package:habit_pet/services/storage_service.dart';
import 'package:habit_pet/ui/screens/create_habit_page.dart';
import 'package:habit_pet/ui/screens/dashboard_screen.dart';
import 'package:habit_pet/ui/screens/onboarding_flow.dart';
import 'package:habit_pet/ui/screens/pet_garden_screen.dart';
import 'package:habit_pet/ui/widgets/pawkets_mascot.dart';

/// Simulated-user journeys against the real screens, in-process.
/// Seeds a returning guest user (tutorial seen, starter pet selected)
/// so the dashboard startup modals stay out of the way.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('home_widget'), (
      MethodCall methodCall,
    ) async {
      return true;
    });
  });

  Habit habit(String id, String title, {HabitTimeOfDay? timeOfDay}) {
    return Habit(
      id: id,
      title: title,
      category: HabitCategory.health.toCategoryItem(),
      frequency: HabitFrequency.daily,
      xpReward: 15,
      timeOfDay: timeOfDay ?? HabitTimeOfDay.morning,
      createdAt: DateTime.now(),
    );
  }

  Pet seedPet() => const Pet(
    id: 'pet_user',
    name: 'Pippa',
    species: PetSpecies.redPanda,
    level: 3,
    stage: 2,
    ownedCosmetics: ['starry_scarf'],
    equippedAccessoryId: 'starry_scarf',
    accentColorValue: 0xFFC95B8F,
  );

  Future<StorageService> seedStorage(List<Habit> habits) async {
    SharedPreferences.setMockInitialValues({
      'hp_seen_tutorial_v1': true,
      'hp_selected_starter_pet_guest_v5': true,
    });
    final prefs = await SharedPreferences.getInstance();
    final storage = StorageService(prefs);
    await storage.savePet(seedPet());
    await storage.saveHabits(habits);
    return storage;
  }

  void expectNoErrors(WidgetTester tester, String stage) {
    final e = tester.takeException();
    if (e != null) {
      final detail = e is FlutterError ? e.toStringDeep() : '$e';
      fail('$stage: $e\n$detail');
    }
  }

  Future<void> pumpSteps(WidgetTester tester, int n) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> pumpDashboard(
    WidgetTester tester,
    StorageService storage, {
    double textScale = 1,
    Size size = const Size(400, 1000),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
        child: MaterialApp(
          theme: GameTheme.lightTheme,
          builder: textScale == 1
              ? null
              : (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(textScale)),
                  child: child!,
                ),
          home: DashboardScreen(onNavigateToHabits: () {}),
        ),
      ),
    );
    await pumpSteps(tester, 4);
  }

  testWidgets('user completes a habit and feeds the pet from dashboard', (
    tester,
  ) async {
    final storage = await seedStorage([
      habit('h1', 'Mindful Hydration'),
      habit('h2', 'Gentle Walk'),
    ]);
    await pumpDashboard(tester, storage);
    expectNoErrors(tester, 'dashboard open');

    // Complete the first habit by tapping its row.
    await tester.ensureVisible(find.text('Mindful Hydration'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Mindful Hydration'));
    await pumpSteps(tester, 5);
    expectNoErrors(tester, 'habit completion');
    expect(storage.loadPet().availableFoodXp, greaterThan(0));

    // Feed the pet with the treats just earned.
    final feed = find.textContaining('Feed Pippa');
    await tester.ensureVisible(feed);
    await tester.tap(feed);
    await pumpSteps(tester, 5);
    expectNoErrors(tester, 'feeding');
    expect(storage.loadPet().availableFoodXp, 0);
    expect(storage.loadPet().currentXp, greaterThan(0));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('user creates a monthly habit from the dashboard', (
    tester,
  ) async {
    final storage = await seedStorage([habit('h1', 'Mindful Hydration')]);
    await pumpDashboard(tester, storage);

    await tester.tap(find.byTooltip('New Habit'));
    await pumpSteps(tester, 3);
    expect(find.byType(CreateHabitPage), findsOneWidget);
    expectNoErrors(tester, 'create habit open');

    await tester.enterText(find.byType(TextField).first, 'Stretch every day');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(find.text('Monthly'));
    await tester.tap(find.text('Monthly'));
    await tester.pump(const Duration(milliseconds: 300));

    final saveBtn = find.text('Create Habit');
    await tester.ensureVisible(saveBtn);
    await tester.tap(saveBtn);
    await pumpSteps(tester, 5);
    expectNoErrors(tester, 'habit created');

    expect(
      storage.loadHabits().any((h) => h.frequency == HabitFrequency.monthly),
      isTrue,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('user with no habits sees the empty state', (tester) async {
    final storage = await seedStorage([]);
    await pumpDashboard(tester, storage);
    expectNoErrors(tester, 'empty dashboard');
    expect(find.text('No Habits Yet'), findsWidgets);

    await tester.tap(find.byTooltip('New Habit'));
    await pumpSteps(tester, 3);
    expect(find.byType(CreateHabitPage), findsOneWidget);
    expectNoErrors(tester, 'create from empty state');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('dashboard holds up at 2x accessibility text', (tester) async {
    final storage = await seedStorage([
      habit('h1', 'Mindful Hydration'),
      habit('h2', 'Gentle Walk', timeOfDay: HabitTimeOfDay.evening),
    ]);
    await pumpDashboard(
      tester,
      storage,
      textScale: 2,
      size: const Size(360, 800),
    );
    expectNoErrors(tester, 'dashboard at 2x text');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('onboarding holds up at 2x accessibility text', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = StorageService(prefs);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
        child: MaterialApp(
          theme: GameTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: const OnboardingFlow(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expectNoErrors(tester, 'onboarding intro at 2x');

    await tester.ensureVisible(find.text('Get Started'));
    await tester.tap(find.text('Get Started'));
    await tester.pump(const Duration(milliseconds: 500));
    expectNoErrors(tester, 'onboarding habits step at 2x');

    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pump(const Duration(milliseconds: 500));
    expectNoErrors(tester, 'onboarding companion step at 2x');

    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pump(const Duration(milliseconds: 500));
    expectNoErrors(tester, 'onboarding name step at 2x');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('user taps Pip and each quip retypes cleanly', (tester) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = StorageService(prefs);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
        child: MaterialApp(
          theme: GameTheme.lightTheme,
          home: const OnboardingFlow(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text("Hey, I'm Pip!"), findsOneWidget);

    // Tap Pip: next quip types out from the start.
    await tester.tap(find.byType(PawketsMascot).first);
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text("Tap me again, I don't bite."), findsNothing);
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.text("Tap me again, I don't bite."), findsOneWidget);
    expectNoErrors(tester, 'pip quip retype');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('user previews locked and current stages in Pet Garden', (
    tester,
  ) async {
    final storage = await seedStorage([habit('h1', 'Mindful Hydration')]);
    await pumpDashboard(tester, storage);
    expectNoErrors(tester, 'dashboard open');

    await tester.ensureVisible(find.text('Pippa').first);
    await tester.tap(find.text('Pippa').first);
    await pumpSteps(tester, 5);
    expect(find.byType(PetGardenScreen, skipOffstage: false), findsOneWidget);
    expectNoErrors(tester, 'garden open');

    final radiant = find.text('Radiant', skipOffstage: false);
    if (radiant.evaluate().isNotEmpty) {
      await tester.ensureVisible(radiant);
      await tester.tap(radiant);
      await pumpSteps(tester, 3);
      expectNoErrors(tester, 'radiant stage preview');
    }

    final egg = find.text('Egg', skipOffstage: false);
    if (egg.evaluate().isNotEmpty) {
      await tester.ensureVisible(egg);
      await tester.tap(egg);
      await pumpSteps(tester, 3);
      expectNoErrors(tester, 'egg stage preview');
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
    expect(tester.takeException(), isNull);
  });
}
