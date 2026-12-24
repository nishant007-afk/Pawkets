import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'package:habit_pet/ui/screens/auth_page.dart';
import 'package:habit_pet/ui/screens/account_details_screen.dart';
import 'package:habit_pet/ui/screens/archived_habits_screen.dart';
import 'package:habit_pet/ui/screens/avatar_gallery_screen.dart';
import 'package:habit_pet/ui/screens/contact_page.dart';
import 'package:habit_pet/ui/screens/edit_profile_screen.dart';
import 'package:habit_pet/ui/screens/privacy_policy_page.dart';
import 'package:habit_pet/ui/screens/terms_of_service_page.dart';

import 'package:habit_pet/ui/widgets/pet_canvas.dart';
import 'package:habit_pet/ui/widgets/weekly_recap_card.dart';
import 'package:habit_pet/ui/screens/create_habit_page.dart';
import 'package:habit_pet/ui/screens/dashboard_screen.dart';
import 'package:habit_pet/ui/screens/leaderboard_screen.dart';
import 'package:habit_pet/ui/screens/main_navigation_screen.dart';
import 'package:habit_pet/ui/screens/onboarding_flow.dart';
import 'package:habit_pet/ui/screens/pet_garden_screen.dart';
import 'package:habit_pet/ui/screens/settings_screen.dart';
import 'package:habit_pet/ui/screens/habits_screen.dart';
import 'package:habit_pet/ui/screens/profile_screen.dart';
import 'package:habit_pet/ui/screens/sanctuary_shop_screen.dart';

/// Manual visual-review harness - NOT part of the test suite (the file is
/// not named *_test.dart, so `flutter test` ignores it).
///
/// Renders key screens into PNGs under test/goldens/ so the design can be
/// inspected without an emulator:
///
///   flutter test test/visual_review.dart --update-goldens
///
/// The bundled variable fonts don't rasterize in the test engine, so this
/// substitutes Windows system fonts under the app's family names purely to
/// judge layout and hierarchy - not typography. Goldens are gitignored.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('home_widget'), (
          MethodCall methodCall,
        ) async {
          return true;
        });
    // The bundled variable fonts don't rasterize in the test engine, so
    // substitute real system fonts under the app's family names purely for
    // visual layout review.
    for (final (family, path) in [
      ('Fraunces', r'C:\Windows\Fonts\segoeuib.ttf'),
      ('DMSans', r'C:\Windows\Fonts\segoeui.ttf'),
      ('JetBrains Mono', r'C:\Windows\Fonts\consola.ttf'),
      (
        'MaterialIcons',
        r'C:\flutter\bin\cache\artifacts\material_fonts\materialicons-regular.otf',
      ),
      (
        'CupertinoIcons',
        r'C:\flutter\bin\cache\artifacts\material_fonts\materialicons-regular.otf',
      ),
    ]) {
      final bytes = File(path).readAsBytesSync();
      final loader = FontLoader(family)
        ..addFont(Future.value(ByteData.view(bytes.buffer)));
      await loader.load();
    }
  });

  Habit habit(
    String id,
    String title, {
    bool doneToday = false,
    int streak = 0,
  }) => Habit(
    id: id,
    title: title,
    category: HabitCategory.health.toCategoryItem(),
    frequency: HabitFrequency.daily,
    xpReward: 15,
    currentStreak: streak,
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
      habit('h1', 'Mindful Hydration', streak: 4),
      habit('h2', 'Gentle Walk', doneToday: true, streak: 7),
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
    bool dark = false,
    double scale = 1,
    Size size = const Size(393, 852),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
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
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  Future<void> golden(
    WidgetTester tester,
    StorageService storage,
    String name,
    Widget home, {
    bool dark = false,
    double scale = 1,
    Size size = const Size(393, 852),
  }) async {
    await pumpScreen(
      tester,
      storage,
      home,
      dark: dark,
      scale: scale,
      size: size,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
  }

  testWidgets('dashboard light', (tester) async {
    final storage = await seed();
    await golden(
      tester,
      storage,
      'dashboard_light',
      DashboardScreen(onNavigateToHabits: () {}),
    );
  });

  testWidgets('dashboard dark', (tester) async {
    final storage = await seed();
    await golden(
      tester,
      storage,
      'dashboard_dark',
      DashboardScreen(onNavigateToHabits: () {}),
      dark: true,
    );
  });

  testWidgets('dashboard all done', (tester) async {
    final storage = await seed();
    await storage.saveHabits([
      habit('h1', 'Mindful Hydration', doneToday: true, streak: 4),
      habit('h2', 'Gentle Walk', doneToday: true, streak: 7),
    ]);
    await golden(
      tester,
      storage,
      'dashboard_all_done',
      DashboardScreen(onNavigateToHabits: () {}),
    );
  });

  testWidgets('dashboard empty', (tester) async {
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
    await storage.saveProfile(
      const UserProfile(
        id: 'user_local_1',
        username: 'Pathfinder',
        dewdrops: 200,
      ),
    );
    await golden(
      tester,
      storage,
      'dashboard_empty',
      DashboardScreen(onNavigateToHabits: () {}),
    );
  });

  testWidgets('dashboard scrolled', (tester) async {
    final storage = await seed();
    await storage.saveHabits([
      ...storage.loadHabits(),
      habit('h3', 'Stretch for five minutes', streak: 2),
      habit('h4', 'Read ten pages', streak: 1),
      habit('h5', 'Drink water', streak: 6),
      habit('h6', 'Morning sunlight', streak: 3),
      habit('h7', 'Journal one line', streak: 9),
      habit('h8', 'Tidy the desk', streak: 2),
    ]);
    await pumpScreen(
      tester,
      storage,
      DashboardScreen(onNavigateToHabits: () {}),
    );
    final scrollable = tester.state<ScrollableState>(
      find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    scrollable.position.jumpTo(320);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/dashboard_scrolled.png'),
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
  });

  testWidgets('onboarding light', (tester) async {
    final storage = await seed();
    await golden(tester, storage, 'onboarding_light', const OnboardingFlow());
  });

  testWidgets('create habit light', (tester) async {
    final storage = await seed();
    await golden(
      tester,
      storage,
      'create_habit_light',
      const CreateHabitPage(),
    );
  });

  testWidgets('garden light', (tester) async {
    final storage = await seed();
    await golden(tester, storage, 'garden_light', const PetGardenScreen());
  });

  testWidgets('leaderboard light', (tester) async {
    final storage = await seed();
    await golden(
      tester,
      storage,
      'leaderboard_light',
      const LeaderboardScreen(),
    );
  });

  testWidgets('settings light', (tester) async {
    final storage = await seed();
    await golden(tester, storage, 'settings_light', const SettingsScreen());
  });

  testWidgets('auth light', (tester) async {
    final storage = await seed();
    await golden(tester, storage, 'auth_light', const AuthPage());
  });

  testWidgets('leaderboard 2x', (tester) async {
    final storage = await seed();
    await golden(
      tester,
      storage,
      'leaderboard_2x',
      const LeaderboardScreen(),
      scale: 2,
    );
  });

  testWidgets('habits light', (tester) async {
    final storage = await seed();
    await golden(tester, storage, 'habits_light', const HabitsScreen());
  });

  testWidgets('profile light', (tester) async {
    final storage = await seed();
    await golden(tester, storage, 'profile_light', const ProfileScreen());
  });

  testWidgets('profile without a recap', (tester) async {
    final storage = await seed();
    // No completions this week -> the recap card must vanish without
    // leaving a gap between the profile card and the guest banner.
    await storage.saveHabits([habit('h1', 'Mindful Hydration', streak: 4)]);
    await golden(tester, storage, 'profile_no_recap', const ProfileScreen());
  });

  testWidgets('profile 2x', (tester) async {
    final storage = await seed();
    await golden(
      tester,
      storage,
      'profile_2x',
      const ProfileScreen(),
      scale: 2,
    );
  });

  testWidgets('profile small 2x', (tester) async {
    final storage = await seed();
    await golden(
      tester,
      storage,
      'profile_small_2x',
      const ProfileScreen(),
      scale: 2,
      size: const Size(320, 640),
    );
  });

  testWidgets('main navigation with dock', (tester) async {
    final storage = await seed();
    // The tab goldens above render screens bare; this one includes the
    // floating dock that MainNavigationScreen owns at runtime.
    await golden(
      tester,
      storage,
      'main_navigation_profile',
      const MainNavigationScreen(initialIndex: 4),
    );
  });

  // Shared harness for the recap-only renders (chip states, 2x stress,
  // entrance film strip). The card takes an injectable clock, so these are
  // deterministic.
  final recapNow = DateTime(2026, 12, 23); // Wednesday
  Habit recapHabit(String id, List<DateTime> days) => Habit(
    id: id,
    title: 'Habit $id',
    category: HabitCategory.health.toCategoryItem(),
    frequency: HabitFrequency.daily,
    xpReward: 15,
    completedDates: days.map(Habit.formatDate).toList(),
    createdAt: DateTime(2026, 1, 1),
  );

  Future<void> pumpRecap(
    WidgetTester tester,
    Widget child, {
    bool dark = false,
    double scale = 1,
    Size size = const Size(320, 560),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: dark ? GameTheme.darkTheme : GameTheme.lightTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(
          backgroundColor: GameTheme.canvasOf(dark),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: child,
          ),
        ),
      ),
    );
  }

  testWidgets('weekly recap small 2x', (tester) async {
    await pumpRecap(
      tester,
      WeeklyRecapCard(
        now: recapNow,
        habits: [
          recapHabit('h1', [
            for (var i = 0; i < 4; i++) recapNow.subtract(Duration(days: i)),
          ]),
          recapHabit('h2', [recapNow.subtract(const Duration(days: 2))]),
          recapHabit('h3', [
            recapNow.subtract(const Duration(days: 4)),
            recapNow.subtract(const Duration(days: 8)),
          ]),
        ],
      ),
      scale: 2,
    );
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/weekly_recap_small_2x.png'),
    );
  });

  testWidgets('weekly recap states', (tester) async {
    DateTime daysAgo(int days) =>
        DateTime(recapNow.year, recapNow.month, recapNow.day - days);
    await pumpRecap(
      tester,
      Column(
        children: [
          // Streak grew: soft sage chip.
          WeeklyRecapCard(
            now: recapNow,
            habits: [
              recapHabit('up', [daysAgo(1)]),
            ],
          ),
          // Streak dipped: neutral, quiet chip.
          WeeklyRecapCard(
            now: recapNow,
            habits: [
              recapHabit('down', [
                daysAgo(1),
                for (var i = 8; i <= 12; i++) daysAgo(i),
              ]),
            ],
          ),
          // Streak unchanged: neutral chip.
          WeeklyRecapCard(
            now: recapNow,
            habits: [
              recapHabit('held', [
                daysAgo(1),
                daysAgo(2),
                daysAgo(8),
                daysAgo(9),
              ]),
            ],
          ),
          // No streak either week: neutral chip.
          WeeklyRecapCard(
            now: recapNow,
            habits: [
              recapHabit('none', [daysAgo(4)]),
            ],
          ),
        ],
      ),
      size: const Size(393, 900),
    );
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/weekly_recap_states.png'),
    );
  });

  testWidgets('shop light', (tester) async {
    final storage = await seed();
    await golden(
      tester,
      storage,
      'shop_light',
      const SanctuaryShopScreen(isTab: true),
    );
  });

  Future<void> captureFrame(WidgetTester tester, String name) async {
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/frames/$name.png'),
    );
  }

  /// Pumps to each timestamp and captures a frame, so a whole animation can
  /// be reviewed as a film strip.
  Future<void> captureTimeline(
    WidgetTester tester,
    String name,
    List<Duration> steps,
  ) async {
    var elapsed = Duration.zero;
    for (var i = 0; i < steps.length; i++) {
      final delta = steps[i] - elapsed;
      if (delta > Duration.zero) await tester.pump(delta);
      elapsed = steps[i];
      await captureFrame(tester, '${name}_f$i');
    }
  }

  testWidgets('anim habit toggle', (tester) async {
    final storage = await seed();
    await pumpScreen(
      tester,
      storage,
      DashboardScreen(onNavigateToHabits: () {}),
    );
    await tester.tap(find.text('Mindful Hydration'));
    await captureTimeline(tester, 'habit_toggle', const [
      Duration.zero,
      Duration(milliseconds: 75),
      Duration(milliseconds: 150),
      Duration(milliseconds: 225),
      Duration(milliseconds: 300),
      Duration(milliseconds: 450),
      Duration(milliseconds: 700),
    ]);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
  });

  testWidgets('anim completed accordion', (tester) async {
    final storage = await seed();
    await pumpScreen(
      tester,
      storage,
      DashboardScreen(onNavigateToHabits: () {}),
    );
    await tester.tap(find.text('Completed today (1)'));
    await captureTimeline(tester, 'accordion', const [
      Duration.zero,
      Duration(milliseconds: 55),
      Duration(milliseconds: 110),
      Duration(milliseconds: 165),
      Duration(milliseconds: 220),
      Duration(milliseconds: 330),
    ]);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
  });

  testWidgets('anim pet tap', (tester) async {
    final storage = await seed();
    await pumpScreen(
      tester,
      storage,
      DashboardScreen(onNavigateToHabits: () {}),
    );
    await tester.tap(find.byType(PetCanvas).first);
    await captureTimeline(tester, 'pet_tap', const [
      Duration.zero,
      Duration(milliseconds: 80),
      Duration(milliseconds: 160),
      Duration(milliseconds: 240),
      Duration(milliseconds: 320),
      Duration(milliseconds: 420),
      Duration(milliseconds: 520),
      Duration(milliseconds: 650),
    ]);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
  });

  testWidgets('anim weekly recap', (tester) async {
    await pumpRecap(
      tester,
      WeeklyRecapCard(
        now: recapNow,
        habits: [
          recapHabit('h1', [recapNow.subtract(const Duration(days: 1))]),
        ],
      ),
    );
    await captureTimeline(tester, 'recap_entrance', const [
      Duration.zero,
      Duration(milliseconds: 100),
      Duration(milliseconds: 200),
      Duration(milliseconds: 300),
      Duration(milliseconds: 400),
      Duration(milliseconds: 500),
    ]);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
  });

  testWidgets('account details light', (tester) async {
    final storage = await seed();
    await golden(
      tester,
      storage,
      'account_details_light',
      const AccountDetailsScreen(),
    );
  });

  testWidgets('contact light', (tester) async {
    final storage = await seed();
    await golden(tester, storage, 'contact_light', const ContactPage());
  });

  testWidgets('privacy light', (tester) async {
    final storage = await seed();
    await golden(tester, storage, 'privacy_light', const PrivacyPolicyPage());
  });

  testWidgets('terms light', (tester) async {
    final storage = await seed();
    await golden(tester, storage, 'terms_light', const TermsOfServicePage());
  });

  testWidgets('archived light', (tester) async {
    final storage = await seed();
    await golden(
      tester,
      storage,
      'archived_light',
      const ArchivedHabitsScreen(),
    );
  });

  testWidgets('avatar gallery light', (tester) async {
    final storage = await seed();
    await golden(
      tester,
      storage,
      'avatar_gallery_light',
      const AvatarGalleryScreen(selectedPresetId: 'leaf'),
    );
  });

  testWidgets('edit profile light', (tester) async {
    final storage = await seed();
    await golden(
      tester,
      storage,
      'edit_profile_light',
      const EditProfileScreen(),
    );
  });

  testWidgets('auth signup light', (tester) async {
    final storage = await seed();
    await golden(
      tester,
      storage,
      'auth_signup_light',
      const AuthPage(initialSignUp: true),
    );
  });

  testWidgets('onboarding steps', (tester) async {
    final storage = await seed();
    await pumpScreen(tester, storage, const OnboardingFlow());
    await captureFrame(tester, 'onboarding_step0');
    await tester.tap(find.text('Get Started'));
    // Let Pip's typewriter finish in real-sized frames so the
    // AnimatedSwitcher also drops the outgoing step.
    for (var i = 0; i < 9; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    await captureFrame(tester, 'onboarding_step1');
    await tester.tap(find.text('Continue'));
    // Let Pip's typewriter finish in real-sized frames so the
    // AnimatedSwitcher also drops the outgoing step.
    for (var i = 0; i < 9; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    await captureFrame(tester, 'onboarding_step2');
    await tester.tap(find.text('Continue'));
    // Let Pip's typewriter finish in real-sized frames so the
    // AnimatedSwitcher also drops the outgoing step.
    for (var i = 0; i < 9; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    await captureFrame(tester, 'onboarding_step3');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
  });

  testWidgets('dark tabs', (tester) async {
    final storage = await seed();
    for (final (name, screen) in <(String, Widget)>[
      ('habits_dark', const HabitsScreen()),
      ('profile_dark', const ProfileScreen()),
      ('shop_dark', const SanctuaryShopScreen(isTab: true)),
      ('leaderboard_dark', const LeaderboardScreen()),
      ('settings_dark', const SettingsScreen()),
    ]) {
      await pumpScreen(tester, storage, screen, dark: true);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/$name.png'),
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(minutes: 2));
    }
  });

  testWidgets('habit quick action sheet', (tester) async {
    final storage = await seed();
    await pumpScreen(
      tester,
      storage,
      DashboardScreen(onNavigateToHabits: () {}),
    );
    await tester.longPress(find.text('Mindful Hydration'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/habit_sheet_light.png'),
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
  });

  testWidgets('shop purchase sheet', (tester) async {
    final storage = await seed();
    await pumpScreen(tester, storage, const SanctuaryShopScreen(isTab: true));
    final buy = find.widgetWithText(TextButton, '50').first;
    await tester.ensureVisible(buy);
    await tester.tap(buy);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/shop_purchase_sheet.png'),
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
  });

  testWidgets('small phone tabs', (tester) async {
    final storage = await seed();
    for (final (name, screen) in <(String, Widget)>[
      ('dashboard_small', DashboardScreen(onNavigateToHabits: () {})),
      ('habits_small', const HabitsScreen()),
      ('profile_small', const ProfileScreen()),
      ('shop_small', const SanctuaryShopScreen(isTab: true)),
    ]) {
      await pumpScreen(tester, storage, screen, size: const Size(320, 640));
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/$name.png'),
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(minutes: 2));
    }
  });

  testWidgets('small phone tabs 2x', (tester) async {
    final storage = await seed();
    for (final (name, screen) in <(String, Widget)>[
      ('dashboard_small_2x', DashboardScreen(onNavigateToHabits: () {})),
      ('habits_small_2x', const HabitsScreen()),
      ('profile_small_2x', const ProfileScreen()),
      ('shop_small_2x', const SanctuaryShopScreen(isTab: true)),
      ('leaderboard_small_2x', const LeaderboardScreen()),
      ('settings_small_2x', const SettingsScreen()),
    ]) {
      await pumpScreen(
        tester,
        storage,
        screen,
        scale: 2,
        size: const Size(320, 640),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/$name.png'),
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(minutes: 2));
    }
  });

  testWidgets('leaderboard states', (tester) async {
    final storage = await seed();
    LeaderboardEntry entry(
      String id,
      String name,
      int xp,
      RankTier tier, {
      bool me = false,
      int streak = 0,
    }) => LeaderboardEntry(
      id: id,
      username: name,
      country: 'US',
      petName: 'Pet $name',
      petSpecies: PetSpecies.redPanda,
      petLevel: 3,
      weeklyXp: xp,
      rankTier: tier,
      streakDays: streak,
      isCurrentUser: me,
    );
    final entries = [
      entry('u1', 'Ava', 500, RankTier.gold, streak: 9),
      entry('u2', 'Ben', 400, RankTier.silver, streak: 4),
      entry('u3', 'Cam', 300, RankTier.silver, streak: 2),
      entry(
        'user_local_1',
        'Pathfinder',
        120,
        RankTier.bronze,
        me: true,
        streak: 1,
      ),
    ];

    for (final (name, status) in [
      ('leaderboard_populated', SyncStatus.onlineLive),
      ('leaderboard_offline', SyncStatus.offlineCached),
    ]) {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageServiceProvider.overrideWithValue(storage),
            liveLeaderboardProvider.overrideWith((ref) async => entries),
            syncStatusProvider.overrideWith((ref) => Stream.value(status)),
          ],
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: GameTheme.lightTheme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1)),
              child: child!,
            ),
            home: const LeaderboardScreen(),
          ),
        ),
      );
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/$name.png'),
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(minutes: 2));
    }
  });

  testWidgets('landscape tabs', (tester) async {
    final storage = await seed();
    for (final (name, screen) in <(String, Widget)>[
      ('dashboard_landscape', DashboardScreen(onNavigateToHabits: () {})),
      ('habits_landscape', const HabitsScreen()),
      ('profile_landscape', const ProfileScreen()),
      ('shop_landscape', const SanctuaryShopScreen(isTab: true)),
      ('leaderboard_landscape', const LeaderboardScreen()),
      ('settings_landscape', const SettingsScreen()),
    ]) {
      await pumpScreen(
        tester,
        storage,
        screen,
        size: const Size(844, 390), // common phone landscape
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/$name.png'),
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(minutes: 2));
    }
  });
  testWidgets('pet art sheet', (tester) async {
    tester.view.physicalSize = const Size(720, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    Widget row(int stage) => Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (final species in const [
          PetSpecies.redPanda,
          PetSpecies.forestFox,
          PetSpecies.snowLeopard,
          PetSpecies.ironBear,
        ])
          SizedBox(
            width: 160,
            height: 160,
            child: PetCanvas(
              pet: Pet(
                id: 'p_${species.name}',
                name: species.name,
                species: species,
                level: stage == 2 ? 3 : 8,
                stage: stage,
              ),
              size: 160,
              showAmbientGlow: false,
            ),
          ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: const Color(0xFFF6F3EC),
          body: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [row(2), const SizedBox(height: 20), row(3)],
          ),
        ),
      ),
    );
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/pet_art_sheet.png'),
    );
  });
}
