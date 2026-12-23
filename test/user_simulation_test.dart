import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dart:convert';

import 'package:habit_pet/core/constants/game_constants.dart';
import 'package:habit_pet/models/user_profile.dart';
import 'package:habit_pet/services/adventure_service.dart';
import 'package:habit_pet/services/backup_codec.dart';
import 'package:habit_pet/ui/dialogs/adventure_discovery_dialog.dart';
import 'package:habit_pet/ui/screens/auth_page.dart';
import 'package:habit_pet/ui/screens/edit_profile_screen.dart';
import 'package:habit_pet/ui/screens/account_details_screen.dart';
import 'package:habit_pet/ui/screens/contact_page.dart';
import 'package:habit_pet/ui/screens/habits_screen.dart';
import 'package:habit_pet/ui/screens/leaderboard_screen.dart';
import 'package:habit_pet/ui/screens/privacy_policy_page.dart';
import 'package:habit_pet/ui/screens/terms_of_service_page.dart';
import 'package:habit_pet/ui/screens/profile_screen.dart';
import 'package:habit_pet/ui/screens/sanctuary_shop_screen.dart';
import 'package:habit_pet/ui/screens/settings_screen.dart';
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
import 'package:habit_pet/ui/widgets/smoui/smoui_widgets.dart';
import 'package:habit_pet/ui/widgets/streak_badge.dart';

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

  Pet seedPet({
    AdventureStatus? adventureStatus,
    DateTime? adventureStartedAt,
  }) => Pet(
    id: 'pet_user',
    name: 'Pippa',
    species: PetSpecies.redPanda,
    level: 3,
    stage: 2,
    adventureStatus: adventureStatus ?? AdventureStatus.idle,
    adventureStartedAt: adventureStartedAt,
    ownedCosmetics: const ['starry_scarf'],
    equippedAccessoryId: 'starry_scarf',
    accentColorValue: 0xFFC95B8F,
  );

  Future<StorageService> seedStorage(
    List<Habit> habits, {
    Pet? pet,
    UserProfile? profile,
  }) async {
    SharedPreferences.setMockInitialValues({
      'hp_seen_tutorial_v1': true,
      'hp_selected_starter_pet_guest_v5': true,
    });
    final prefs = await SharedPreferences.getInstance();
    final storage = StorageService(prefs);
    await storage.savePet(pet ?? seedPet());
    await storage.saveHabits(habits);
    if (profile != null) await storage.saveProfile(profile);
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
    await tester.ensureVisible(find.text('More options'));
    await tester.tap(find.text('More options'));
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

  testWidgets('user claims a returned pet\'s adventure discovery', (
    tester,
  ) async {
    final storage = await seedStorage(
      [habit('h1', 'Mindful Hydration')],
      pet: seedPet(
        adventureStatus: AdventureStatus.exploring,
        adventureStartedAt: DateTime.now().subtract(
          const Duration(hours: 7),
        ),
      ),
    );
    await pumpDashboard(tester, storage);
    expectNoErrors(tester, 'dashboard with returned pet');

    final claim = find.textContaining('Claim discovery');
    expect(claim, findsOneWidget);
    await tester.ensureVisible(claim);
    await tester.tap(claim);
    await pumpSteps(tester, 5);
    expect(find.byType(AdventureDiscoveryDialog), findsOneWidget);
    expectNoErrors(tester, 'discovery dialog');

    await tester.tap(find.text('Nice!'));
    await pumpSteps(tester, 3);
    expect(storage.loadPet().adventureStatus, AdventureStatus.idle);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('user sees exploring status while the pet is away', (
    tester,
  ) async {
    final storage = await seedStorage(
      [habit('h1', 'Mindful Hydration')],
      pet: seedPet(
        adventureStatus: AdventureStatus.exploring,
        adventureStartedAt: DateTime.now().subtract(
          const Duration(hours: 2),
        ),
      ),
    );
    await pumpDashboard(tester, storage);
    expect(find.textContaining('is exploring'), findsOneWidget);
    expect(find.text('Returning'), findsOneWidget);
    expect(find.textContaining('Claim discovery'), findsNothing);
    expectNoErrors(tester, 'exploring status');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('user buys a streak shield with dewdrops in the shop', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final storage = await seedStorage(
      [habit('h1', 'Mindful Hydration')],
      profile: const UserProfile(
        id: 'user_local_1',
        username: 'Pathfinder',
        dewdrops: 200,
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
        child: MaterialApp(
          theme: GameTheme.lightTheme,
          home: SanctuaryShopScreen(isTab: true),
        ),
      ),
    );
    await pumpSteps(tester, 4);
    expectNoErrors(tester, 'shop open');

    final buy = find.widgetWithText(TextButton, '50').first;
    await tester.ensureVisible(buy);
    await tester.tap(buy);
    await pumpSteps(tester, 3);
    // Review sheet: cost and balance-after before confirming.
    expect(find.text('Confirm purchase'), findsWidgets);
    expect(find.text('150 Dewdrops'), findsOneWidget);
    await tester.ensureVisible(
      find.widgetWithText(ElevatedButton, 'Confirm purchase'),
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm purchase'));
    await pumpSteps(tester, 3);
    await tester.pump(const Duration(milliseconds: 500));
    expectNoErrors(tester, 'shield purchase');
    expect(storage.loadProfile().dewdrops, 150);
    expect(storage.loadProfile().streakShields, 2);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('user without enough dewdrops gets the cannot-afford message', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final storage = await seedStorage(
      [habit('h1', 'Mindful Hydration')],
      profile: const UserProfile(
        id: 'user_local_1',
        username: 'Pathfinder',
        dewdrops: 10,
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
        child: MaterialApp(
          theme: GameTheme.lightTheme,
          home: SanctuaryShopScreen(isTab: true),
        ),
      ),
    );
    await pumpSteps(tester, 4);

    final buy = find.widgetWithText(TextButton, '50').first;
    await tester.ensureVisible(buy);
    await tester.tap(buy);
    await pumpSteps(tester, 3);
    expect(find.textContaining('more Dewdrops'), findsOneWidget);
    expect(
      tester
          .widget<ElevatedButton>(
            find.widgetWithText(ElevatedButton, 'Confirm purchase'),
          )
          .onPressed,
      isNull,
    );
    expect(storage.loadProfile().dewdrops, 10);
    expectNoErrors(tester, 'insufficient dewdrops');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('user gets inline validation errors on invalid login', (
    tester,
  ) async {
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
          home: AuthPage(),
        ),
      ),
    );
    await pumpSteps(tester, 3);
    expectNoErrors(tester, 'auth open');

    await tester.enterText(find.byType(TextField).first, 'notanemail');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byType(TextField).at(1), 'x');
    await tester.pump(const Duration(milliseconds: 300));

    final loginBtn = find.text('Sign In', skipOffstage: false).first;
    await tester.ensureVisible(loginBtn);
    await tester.tap(loginBtn);
    await pumpSteps(tester, 3);
    expect(find.text('Please enter a valid email address'), findsOneWidget);
    expectNoErrors(tester, 'invalid login validation');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('user archives a habit from the habits screen', (tester) async {
    final storage = await seedStorage([habit('h1', 'Mindful Hydration')]);
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
        child: MaterialApp(
          theme: GameTheme.lightTheme,
          home: HabitsScreen(),
        ),
      ),
    );
    await pumpSteps(tester, 4);
    expectNoErrors(tester, 'habits screen open');

    // Long-press is the discoverable gesture that opens the quick
    // action sheet (the more_horiz icon lives in the swipe background).
    await tester.longPress(find.text('Mindful Hydration'));
    await pumpSteps(tester, 4);
    expectNoErrors(tester, 'quick action sheet');

    await tester.ensureVisible(find.text('Archive'));
    await tester.tap(find.text('Archive'));
    await pumpSteps(tester, 3);
    expect(storage.loadHabits().single.isArchived, isTrue);
    expectNoErrors(tester, 'habit archived');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('user toggles dark mode and reminders in settings', (
    tester,
  ) async {
    final storage = await seedStorage(
      [habit('h1', 'Mindful Hydration')],
      profile: const UserProfile(id: 'user_local_1', username: 'Pathfinder'),
    );
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
        child: MaterialApp(
          theme: GameTheme.lightTheme,
          home: SettingsScreen(),
        ),
      ),
    );
    await pumpSteps(tester, 4);
    expectNoErrors(tester, 'settings open');

    final switches = find.byType(Switch);
    await tester.ensureVisible(switches.first);
    await tester.tap(switches.first);
    await pumpSteps(tester, 3);
    expectNoErrors(tester, 'dark mode toggle');

    // Daily reminders default ON, so toggle relative to the initial value.
    final remindersBefore = tester.widget<Switch>(switches.at(1)).value;
    await tester.ensureVisible(switches.at(1));
    await tester.tap(switches.at(1));
    await pumpSteps(tester, 3);
    await tester.pump(const Duration(milliseconds: 500));
    expectNoErrors(tester, 'reminder toggle');
    expect(tester.widget<Switch>(switches.at(1)).value, isNot(remindersBefore));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('user switches companion species in edit profile', (
    tester,
  ) async {
    final storage = await seedStorage(
      [habit('h1', 'Mindful Hydration')],
      profile: const UserProfile(id: 'user_local_1', username: 'Pathfinder'),
    );
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
        child: MaterialApp(
          theme: GameTheme.lightTheme,
          home: EditProfileScreen(),
        ),
      ),
    );
    await pumpSteps(tester, 4);
    expectNoErrors(tester, 'edit profile open');

    // Species options are labelled by their first word only.
    await tester.ensureVisible(find.text('Forest'));
    await tester.tap(find.text('Forest'));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await pumpSteps(tester, 4);
    await tester.pump(const Duration(milliseconds: 500));
    expectNoErrors(tester, 'profile saved');

    final savedPet = storage.loadPet();
    expect(savedPet.species, PetSpecies.forestFox);
    expect(savedPet.equippedAccessoryId, 'starry_scarf');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 1));
    expect(tester.takeException(), isNull);
  });

  test('backup export round-trips pet style, habits, and profile', () {
    final pet = seedPet();
    final h = habit('h1', 'Mindful Hydration');
    const profile = UserProfile(
      id: 'user_local_1',
      username: 'Pathfinder',
      dewdrops: 42,
    );
    final raw = jsonEncode({
      'pet': pet.toJson(),
      'habits': [h.toJson()],
      'profile': profile.toJson(),
    });

    final result = BackupCodec.parse(raw);

    expect(result.isValid, isTrue);
    expect(result.pet!.equippedAccessoryId, 'starry_scarf');
    expect(result.pet!.accentColorValue, 0xFFC95B8F);
    expect(result.pet!.ownedCosmetics, ['starry_scarf']);
    expect(result.habits, hasLength(1));
    expect(result.profile!.dewdrops, 42);
  });

  testWidgets('remaining screens hold up at 2x accessibility text', (
    tester,
  ) async {
    final storage = await seedStorage(
      [habit('h1', 'Mindful Hydration')],
      profile: const UserProfile(
        id: 'user_local_1',
        username: 'Pathfinder',
        dewdrops: 200,
      ),
    );
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    Widget screen(Widget home) {
      return ProviderScope(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
        child: MaterialApp(
          theme: GameTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: home,
        ),
      );
    }

    final screens = <String, Widget>{
      'habits': const HabitsScreen(),
      'garden': const PetGardenScreen(),
      'profile': const ProfileScreen(),
      'shop': const SanctuaryShopScreen(isTab: true),
    };
    for (final entry in screens.entries) {
      await tester.pumpWidget(screen(entry.value));
      await pumpSteps(tester, 3);
      expectNoErrors(tester, '${entry.key} at 2x text');
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('user repairs a slipped streak with a shield', (tester) async {
    final dayBefore = Habit.formatDate(
      DateTime.now().subtract(const Duration(days: 2)),
    );
    final slipped = Habit(
      id: 'h1',
      title: 'Mindful Hydration',
      category: HabitCategory.health.toCategoryItem(),
      frequency: HabitFrequency.daily,
      xpReward: 15,
      completedDates: [dayBefore],
      createdAt: DateTime.now().subtract(const Duration(days: 5)),
    );
    // No shields held: the rollover cannot auto-apply one, so the manual
    // dewdrop repair path is what the banner offers.
    final storage = await seedStorage(
      [slipped],
      profile: const UserProfile(
        id: 'user_local_1',
        username: 'Pathfinder',
        streakShields: 0,
        dewdrops: 100,
      ),
    );
    await pumpDashboard(tester, storage);
    expectNoErrors(tester, 'dashboard with recovery banner');

    final banner = find.textContaining('Yesterday slipped');
    await tester.ensureVisible(banner);
    await tester.pump(const Duration(milliseconds: 300));
    final repair = find.text('Repair (25 Dewdrops)');
    await tester.ensureVisible(repair);
    await tester.tap(repair);
    await pumpSteps(tester, 4);
    await tester.pump(const Duration(milliseconds: 500));
    expectNoErrors(tester, 'streak repaired with dewdrops');

    final yesterday = Habit.formatDate(
      DateTime.now().subtract(const Duration(days: 1)),
    );
    expect(storage.loadHabits().single.shieldedDates, contains(yesterday));
    expect(storage.loadProfile().dewdrops, 75);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('sheets and forms hold up at 2x accessibility text', (
    tester,
  ) async {
    final storage = await seedStorage([habit('h1', 'Mindful Hydration')]);
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    Widget screen(Widget home) {
      return ProviderScope(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
        child: MaterialApp(
          theme: GameTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: home,
        ),
      );
    }

    // Quick-action sheet from the habits list.
    await tester.pumpWidget(screen(const HabitsScreen()));
    await pumpSteps(tester, 3);
    await tester.ensureVisible(find.text('Mindful Hydration'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.longPress(find.text('Mindful Hydration'));
    await pumpSteps(tester, 4);
    expect(find.text('HISTORY', skipOffstage: false), findsOneWidget);
    expectNoErrors(tester, 'quick action sheet at 2x');
    await tester.tapAt(const Offset(10, 10));
    await pumpSteps(tester, 3);

    // Streak playbook from the dashboard flame badge.
    await tester.pumpWidget(
      screen(DashboardScreen(onNavigateToHabits: () {})),
    );
    await pumpSteps(tester, 4);
    expectNoErrors(tester, 'dashboard at 2x for playbook');
    final badge = find.byType(DuoStreakFlameBadge);
    await tester.ensureVisible(badge);
    await tester.tap(badge);
    await pumpSteps(tester, 4);
    expectNoErrors(tester, 'streak playbook at 2x');
    await tester.tapAt(const Offset(10, 10));
    await pumpSteps(tester, 3);

    // Create-habit form with a long title.
    await tester.pumpWidget(screen(const CreateHabitPage()));
    await pumpSteps(tester, 3);
    await tester.enterText(
      find.byType(TextField).first,
      'A very long habit title that keeps going and going to test wrapping behaviour in the form fields at large text sizes',
    );
    await pumpSteps(tester, 3);
    expectNoErrors(tester, 'create habit form at 2x');

    // Auth form.
    await tester.pumpWidget(screen(const AuthPage()));
    await pumpSteps(tester, 3);
    expectNoErrors(tester, 'auth form at 2x');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('leaderboard, account, and legal screens hold up at 2x', (
    tester,
  ) async {
    final storage = await seedStorage(
      [habit('h1', 'Mindful Hydration')],
      profile: const UserProfile(
        id: 'user_local_1',
        username: 'Pathfinder',
        dewdrops: 200,
      ),
    );
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    Widget screen(Widget home) {
      return ProviderScope(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
        child: MaterialApp(
          theme: GameTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: home,
        ),
      );
    }

    final screens = <String, Widget>{
      'leaderboard': LeaderboardScreen(),
      'account': AccountDetailsScreen(),
      'privacy': PrivacyPolicyPage(),
      'terms': TermsOfServicePage(),
    };
    for (final entry in screens.entries) {
      await tester.pumpWidget(screen(entry.value));
      await pumpSteps(tester, 4);
      expectNoErrors(tester, '${entry.key} at 2x');
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('user sends a support message from contact page', (
    tester,
  ) async {
    final storage = await seedStorage([habit('h1', 'Mindful Hydration')]);
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
        child: MaterialApp(
          theme: GameTheme.lightTheme,
          home: const ContactPage(),
        ),
      ),
    );
    await pumpSteps(tester, 3);
    expectNoErrors(tester, 'contact open');

    await tester.enterText(find.byType(TextField).at(0), 'Pathfinder');
    await tester.enterText(find.byType(TextField).at(1), 'user@example.com');
    await tester.enterText(
      find.byType(TextField).at(2),
      'Hello, my pet disappeared from the garden.',
    );
    await tester.pump(const Duration(milliseconds: 300));

    final send = find.textContaining('Send');
    await tester.ensureVisible(send);
    await tester.tap(send);
    await pumpSteps(tester, 4);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Message Dispatched'), findsOneWidget);
    expectNoErrors(tester, 'support message sent');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('signup button stays disabled until policy is agreed', (
    tester,
  ) async {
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
          home: const AuthPage(initialSignUp: true),
        ),
      ),
    );
    await pumpSteps(tester, 3);
    expectNoErrors(tester, 'signup open');

    await tester.enterText(find.byType(TextField).at(0), 'Pathfinder');
    await tester.enterText(find.byType(TextField).at(1), 'user@example.com');
    await tester.enterText(find.byType(TextField).at(2), 'Str0ng!Pass');
    await tester.enterText(find.byType(TextField).at(3), 'Str0ng!Pass');
    await tester.pump(const Duration(milliseconds: 300));

    // Button is disabled until the policy is accepted (canSubmit includes
    // _acceptedPolicy), so tapping it does nothing yet.
    SmouiButton createButton() => tester.widget<SmouiButton>(
      find.widgetWithText(SmouiButton, 'Create Account').first,
    );
    expect(createButton().onTap, isNull);
    expectNoErrors(tester, 'policy gate closed');

    // Accepting the policy enables the button.
    await tester.ensureVisible(find.byType(Checkbox).first);
    await tester.tap(find.byType(Checkbox).first);
    await tester.pump(const Duration(milliseconds: 300));
    expect(createButton().onTap, isNotNull);
    expectNoErrors(tester, 'policy gate open');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('ad-locked shop item fails gracefully without an ad', (
    tester,
  ) async {
    final storage = await seedStorage(
      [habit('h1', 'Mindful Hydration')],
      profile: const UserProfile(
        id: 'user_local_1',
        username: 'Pathfinder',
        dewdrops: 200,
      ),
    );
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
        child: MaterialApp(
          theme: GameTheme.lightTheme,
          home: const SanctuaryShopScreen(isTab: true),
        ),
      ),
    );
    await pumpSteps(tester, 4);
    expectNoErrors(tester, 'shop open');

    final watchAd = find.text('Watch Ad').first;
    await tester.ensureVisible(watchAd);
    await tester.tap(watchAd);
    await pumpSteps(tester, 4);
    await tester.pump(const Duration(milliseconds: 500));
    // On desktop/test platforms AdService simulates an earned reward, so
    // the item unlocks (on a real phone with no ad loaded it shows the
    // "currently loading" message instead).
    expect(find.textContaining('Winter Solstice unlocked!'), findsOneWidget);
    expect(storage.loadProfile().isShopItemUnlocked('avatar_solstice'), isTrue);
    expectNoErrors(tester, 'ad tap handled gracefully');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('weekly check-in strip reflects completion days', (
    tester,
  ) async {
    const weekdayNames = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final seeded = Habit(
      id: 'h1',
      title: 'Mindful Hydration',
      category: HabitCategory.health.toCategoryItem(),
      frequency: HabitFrequency.daily,
      xpReward: 15,
      completedDates: [
        Habit.formatDate(today),
        Habit.formatDate(yesterday),
      ],
      createdAt: DateTime.now().subtract(const Duration(days: 10)),
    );
    final storage = await seedStorage([seeded]);
    await pumpDashboard(tester, storage);
    expectNoErrors(tester, 'dashboard with weekly strip');

    final todayName = weekdayNames[today.weekday - 1];
    final yesterdayName = weekdayNames[yesterday.weekday - 1];
    expect(
      find.bySemanticsLabel('$todayName completed, today'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('$yesterdayName completed'), findsOneWidget);
    // The other five days exist as not-completed semantics.
    expect(find.bySemanticsLabel(RegExp('no habits completed')), findsNWidgets(5));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile weekly chart reflects seeded completion days', (
    tester,
  ) async {
    const weekdayNames = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    Habit seeded(String id, List<DateTime> days) => Habit(
      id: id,
      title: 'Habit $id',
      category: HabitCategory.health.toCategoryItem(),
      frequency: HabitFrequency.daily,
      xpReward: 15,
      completedDates: days.map(Habit.formatDate).toList(),
      createdAt: DateTime.now().subtract(const Duration(days: 10)),
    );

    final storage = await seedStorage([
      seeded('h1', [today, yesterday]),
      seeded('h2', [today]),
    ]);
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
        child: MaterialApp(
          theme: GameTheme.lightTheme,
          home: const ProfileScreen(),
        ),
      ),
    );
    await pumpSteps(tester, 4);
    expectNoErrors(tester, 'profile with weekly chart');

    final todayName = weekdayNames[today.weekday - 1];
    final yesterdayName = weekdayNames[yesterday.weekday - 1];
    expect(
      find.bySemanticsLabel(RegExp('$todayName: 2 completed')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp('$yesterdayName: 1 completed')),
      findsOneWidget,
    );
    expect(find.text('This week'), findsOneWidget);
    expect(find.text('▲ 3 vs last week'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
    expect(tester.takeException(), isNull);
  });
}
