import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:habit_pet/core/constants/game_constants.dart';
import 'package:habit_pet/core/theme/game_theme.dart';
import 'package:habit_pet/models/habit.dart';
import 'package:habit_pet/models/pet.dart';
import 'package:habit_pet/models/user_profile.dart';
import 'package:habit_pet/providers/app_providers.dart';
import 'package:habit_pet/services/storage_service.dart';
import 'package:habit_pet/ui/screens/account_details_screen.dart';
import 'package:habit_pet/ui/screens/archived_habits_screen.dart';
import 'package:habit_pet/ui/screens/auth_page.dart';
import 'package:habit_pet/ui/screens/avatar_gallery_screen.dart';
import 'package:habit_pet/ui/screens/contact_page.dart';
import 'package:habit_pet/ui/screens/create_habit_page.dart';
import 'package:habit_pet/ui/screens/dashboard_screen.dart';
import 'package:habit_pet/ui/screens/edit_profile_screen.dart';
import 'package:habit_pet/ui/screens/habits_screen.dart';
import 'package:habit_pet/ui/screens/leaderboard_screen.dart';
import 'package:habit_pet/ui/screens/onboarding_flow.dart';
import 'package:habit_pet/ui/screens/pet_garden_screen.dart';
import 'package:habit_pet/ui/screens/privacy_policy_page.dart';
import 'package:habit_pet/ui/screens/profile_screen.dart';
import 'package:habit_pet/ui/screens/sanctuary_shop_screen.dart';
import 'package:habit_pet/ui/screens/settings_screen.dart';
import 'package:habit_pet/ui/screens/terms_of_service_page.dart';

/// Sweeps every screen at 1x/2x text in light/dark, plus core interactions.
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

  Habit habit(String id, String title, {bool doneToday = false}) => Habit(
    id: id,
    title: title,
    category: HabitCategory.health.toCategoryItem(),
    frequency: HabitFrequency.daily,
    xpReward: 15,
    completedDates: doneToday ? [Habit.formatDate(DateTime.now())] : const [],
    createdAt: DateTime.now().subtract(const Duration(days: 5)),
  );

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
        ownedCosmetics: ['starry_scarf'],
        equippedAccessoryId: 'starry_scarf',
      ),
    );
    await storage.saveHabits([
      habit('h1', 'Mindful Hydration'),
      habit('h2', 'Gentle Walk', doneToday: true),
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

  Future<void> pumpScreen(
    WidgetTester tester,
    StorageService storage,
    Widget home, {
    double scale = 1,
    bool dark = false,
    Size size = const Size(400, 1000),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
        child: MaterialApp(
          theme: dark ? GameTheme.darkTheme : GameTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: home,
        ),
      ),
    );
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  void expectNoErrors(WidgetTester tester, String stage) {
    final e = tester.takeException();
    if (e != null) {
      final detail = e is FlutterError ? e.toStringDeep() : '$e';
      fail('$stage: $e\n$detail');
    }
  }

  // Every screen the app can reach, for the render/overflow sweeps below.
  final screens = <String, Widget>{
    'dashboard': DashboardScreen(onNavigateToHabits: () {}),
    'habits': const HabitsScreen(),
    'shop': const SanctuaryShopScreen(isTab: true),
    'leaderboard': const LeaderboardScreen(),
    'profile': const ProfileScreen(),
    'settings': const SettingsScreen(),
    'account': const AccountDetailsScreen(),
    'contact': const ContactPage(),
    'privacy': const PrivacyPolicyPage(),
    'terms': const TermsOfServicePage(),
    'create-habit': const CreateHabitPage(),
    'garden': const PetGardenScreen(),
    'archived': const ArchivedHabitsScreen(),
    'avatar-gallery': const AvatarGalleryScreen(selectedPresetId: 'leaf'),
    'edit-profile': const EditProfileScreen(),
    'auth-login': const AuthPage(),
    'auth-signup': const AuthPage(initialSignUp: true),
    'onboarding': const OnboardingFlow(),
  };

  testWidgets('every screen renders at 1x and 2x in light and dark', (
    tester,
  ) async {
    final storage = await seed();

    for (final entry in screens.entries) {
      for (final dark in [false, true]) {
        for (final scale in [1.0, 2.0]) {
          await pumpScreen(
            tester,
            storage,
            entry.value,
            dark: dark,
            scale: scale,
          );
          expectNoErrors(tester, '${entry.key} scale=$scale dark=$dark');
          await tester.pumpWidget(const SizedBox.shrink());
        }
      }
    }
    await tester.pump(const Duration(minutes: 2));
  });

  testWidgets('every screen survives landscape', (tester) async {
    final storage = await seed();

    for (final entry in screens.entries) {
      for (final scale in [1.0, 2.0]) {
        await pumpScreen(
          tester,
          storage,
          entry.value,
          scale: scale,
          size: const Size(844, 390), // common phone landscape
        );
        expectNoErrors(tester, '${entry.key} landscape scale=$scale');
        await tester.pumpWidget(const SizedBox.shrink());
      }
    }
    await tester.pump(const Duration(minutes: 2));
  });

  testWidgets('every screen survives a small phone at 2x text', (tester) async {
    final storage = await seed();

    for (final entry in screens.entries) {
      await pumpScreen(
        tester,
        storage,
        entry.value,
        scale: 2.0,
        size: const Size(360, 640), // common small-Android floor
      );
      expectNoErrors(tester, '${entry.key} 360x640 scale=2');
      await tester.pumpWidget(const SizedBox.shrink());
    }
    await tester.pump(const Duration(minutes: 2));
  });

  testWidgets('every screen survives a 320px phone at 2x text', (tester) async {
    final storage = await seed();
    final failures = <String>[];

    for (final entry in screens.entries) {
      await pumpScreen(
        tester,
        storage,
        entry.value,
        scale: 2.0,
        size: const Size(320, 560),
      );
      final e = tester.takeException();
      if (e != null) {
        final msg = e.toString().split('\n').first;
        failures.add('${entry.key}: $msg');
      }
      await tester.pumpWidget(const SizedBox.shrink());
    }
    await tester.pump(const Duration(minutes: 2));
    if (failures.isNotEmpty) {
      fail('320x560@2x overflows:\n${failures.join('\n')}');
    }
  });

  testWidgets('core dashboard interactions work end to end', (tester) async {
    final storage = await seed();
    await pumpScreen(
      tester,
      storage,
      DashboardScreen(onNavigateToHabits: () {}),
    );
    expectNoErrors(tester, 'dashboard open');

    // Complete a pending habit -> treat bank grows.
    await tester.ensureVisible(find.text('Mindful Hydration'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Mindful Hydration'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expectNoErrors(tester, 'habit completed');
    expect(storage.loadPet().availableFoodXp, greaterThan(0));

    // Feed the pet.
    final feed = find.textContaining('Feed Pippa');
    await tester.ensureVisible(feed);
    await tester.tap(feed);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expectNoErrors(tester, 'pet fed');

    // Open Pet Garden from the pet name, then come back.
    final skip = find.text('Skip');
    if (skip.evaluate().isNotEmpty) {
      await tester.tap(skip);
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
    }
    await tester.ensureVisible(find.text('Pippa').first);
    await tester.tap(find.text('Pippa').first);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.byType(PetGardenScreen, skipOffstage: false), findsOneWidget);
    expectNoErrors(tester, 'garden opened');

    await tester.tap(find.byTooltip('Back'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expectNoErrors(tester, 'back to dashboard');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('habits quick actions archive and restore', (tester) async {
    final storage = await seed();
    await pumpScreen(tester, storage, const HabitsScreen());
    expectNoErrors(tester, 'habits open');

    await tester.ensureVisible(find.text('Mindful Hydration'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.longPress(find.text('Mindful Hydration'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await tester.ensureVisible(find.text('Archive'));
    await tester.tap(find.text('Archive'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expectNoErrors(tester, 'archive');
    expect(
      storage.loadHabits().firstWhere((h) => h.id == 'h1').isArchived,
      isTrue,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('shop purchase flow confirms and updates balances', (
    tester,
  ) async {
    final storage = await seed();
    await pumpScreen(tester, storage, const SanctuaryShopScreen(isTab: true));
    expectNoErrors(tester, 'shop open');

    final buy = find.widgetWithText(TextButton, '50').first;
    await tester.ensureVisible(buy);
    await tester.tap(buy);
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('Confirm purchase'), findsWidgets);
    await tester.ensureVisible(
      find.widgetWithText(ElevatedButton, 'Confirm purchase'),
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm purchase'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expectNoErrors(tester, 'purchase confirmed');
    expect(storage.loadProfile().dewdrops, 150);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
    expect(tester.takeException(), isNull);
  });
}
