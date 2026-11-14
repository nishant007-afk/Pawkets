import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:habit_pet/core/constants/game_constants.dart';
import 'package:habit_pet/models/habit.dart';
import 'package:habit_pet/models/pet.dart';
import 'package:habit_pet/services/storage_service.dart';
import 'package:habit_pet/providers/app_providers.dart';
import 'package:habit_pet/providers/auth_provider.dart';
import 'package:habit_pet/ui/screens/auth_page.dart';
import 'package:habit_pet/ui/screens/create_habit_page.dart';
import 'package:habit_pet/ui/screens/splash_screen.dart';
import 'package:habit_pet/ui/widgets/habit_card.dart';
import 'package:habit_pet/ui/widgets/google_logo.dart';
import 'package:habit_pet/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Habit Model Tests', () {
    test('isCompletedToday returns true when today is in completedDates', () {
      final now = DateTime.now();
      final todayStr = Habit.formatDate(now);

      final habit = Habit(
        id: 'test_1',
        title: 'Drink Water',
        category: HabitCategory.health.toCategoryItem(),
        frequency: HabitFrequency.daily,
        xpReward: 15,
        completedDates: [todayStr],
        createdAt: now,
      );

      expect(habit.isCompletedToday, isTrue);
      expect(habit.frequency, HabitFrequency.daily);
    });

    test('RankTier resolves correctly from XP thresholds', () {
      expect(RankTier.fromXp(100), RankTier.bronze);
      expect(RankTier.fromXp(300), RankTier.silver);
      expect(RankTier.fromXp(850), RankTier.gold);
      expect(RankTier.fromXp(1600), RankTier.platinum);
      expect(RankTier.fromXp(3500), RankTier.diamond);
      expect(RankTier.fromXp(7000), RankTier.mythic);
    });

    test('Free tier limit allows 10 habits', () {
      expect(GameConstants.maxFreeHabits, 10);
    });

    test('Custom categories can be created and saved', () {
      final custom = CategoryItem(
        id: 'custom_123',
        name: 'Coding',
        color: const Color(0xFF06B6D4),
        isCustom: true,
      );

      final json = custom.toJson();
      final reconstituted = CategoryItem.fromJson(json);

      expect(reconstituted.id, 'custom_123');
      expect(reconstituted.name, 'Coding');
      expect(reconstituted.isCustom, isTrue);
    });

    test('Pet leveling and food calculation functions properly', () {
      const pet = Pet(
        id: 'pet_test',
        name: 'Rinzo',
        species: PetSpecies.redPanda,
        level: 1,
        currentXp: 0,
        availableFoodXp: 100,
      );

      expect(pet.petStage, PetStage.egg);
      expect(pet.stageTitle, 'Egg');
      expect(pet.requiredXpForNextLevel, GameConstants.xpForLevel(1));
    });

    test('PetStage resolves correctly across levels and evolution', () {
      // Levels 1-2: Egg
      expect(PetStage.fromLevel(1), PetStage.egg);
      expect(PetStage.fromLevel(2), PetStage.egg);
      // Level 3: Hatchling
      expect(PetStage.fromLevel(3), PetStage.hatchling);
      // Levels 4-5: Juvenile
      expect(PetStage.fromLevel(4), PetStage.juvenile);
      expect(PetStage.fromLevel(5), PetStage.juvenile);
      // Level 6+: Awakened
      expect(PetStage.fromLevel(6), PetStage.awakened);
      expect(PetStage.fromLevel(10), PetStage.awakened);
    });

    test('XP requirement scales across evolution stages', () {
      final lvl1 = GameConstants.xpForLevel(1);
      final lvl2 = GameConstants.xpForLevel(2);
      final lvl3 = GameConstants.xpForLevel(3);
      final lvl4 = GameConstants.xpForLevel(4);
      final lvl5 = GameConstants.xpForLevel(5);
      final lvl10 = GameConstants.xpForLevel(10);
      final lvl20 = GameConstants.xpForLevel(20);

      expect(lvl1, 100);
      expect(lvl2, 150);
      expect(lvl3, 150);
      expect(lvl4, 200);
      expect(lvl5, 200);
      expect(lvl10, greaterThan(lvl3 * 2));
      expect(lvl20, greaterThan(lvl10 * 2));
    });

    test('Feeding pet triggers LevelUpEvent and stage evolution', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);

      final container = ProviderContainer(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
        ],
      );

      final initialPet = container.read(petProvider);
      expect(initialPet.petStage, PetStage.egg);

      // Level 1 requires 200 XP, Level 2 requires 285 XP.
      // At level 3 (after 485 XP total), the egg hatches into Hatchling!
      container.read(petProvider.notifier).addFoodXp(600);
      final event = container.read(petProvider.notifier).feedPet(500);

      expect(event, isNotNull);
      expect(event!.oldLevel, 1);
      expect(event.newLevel, 3);
      expect(event.oldStage, PetStage.egg);
      expect(event.newStage, PetStage.hatchling);
      expect(event.isStageEvolution, isTrue);

      final evolvedPet = container.read(petProvider);
      expect(evolvedPet.stageTitle, 'Hatchling');
      expect(evolvedPet.level, 3);
    });

    test('ThemeMode defaults to system mode and toggles', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);

      final container = ProviderContainer(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
        ],
      );

      expect(container.read(themeModeProvider), ThemeMode.system);
      container.read(themeModeProvider.notifier).toggleTheme();
      expect(container.read(themeModeProvider), ThemeMode.dark);
      container.read(themeModeProvider.notifier).toggleTheme();
      expect(container.read(themeModeProvider), ThemeMode.light);
    });
  });

  group('Authentication & Database Credential Matching Tests', () {
    test('Sign up enforces Terms and Privacy Policy acceptance', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );

      final notifier = container.read(authProvider.notifier);

      // Attempt signup without accepting terms
      final resultRejected = await notifier.signUpWithEmail(
        'hero@example.com',
        'SuperSecret@123',
        'Aria',
        acceptedPrivacyPolicy: false,
      );

      expect(resultRejected, isFalse);
      expect(container.read(authProvider).errorMessage, isNotNull);
      expect(storage.loadUsersDatabase().isEmpty, isTrue);

      // Attempt signup with weak password (missing symbol or uppercase or < 8 chars)
      final weakPasswordResult = await notifier.signUpWithEmail(
        'hero@example.com',
        'simple',
        'Aria',
        acceptedPrivacyPolicy: true,
      );
      expect(weakPasswordResult, isFalse);
      expect(container.read(authProvider).errorMessage, contains('at least 8 characters'));

      final missingSymbolResult = await notifier.signUpWithEmail(
        'hero@example.com',
        'SuperSecret123',
        'Aria',
        acceptedPrivacyPolicy: true,
      );
      expect(missingSymbolResult, isFalse);
      expect(container.read(authProvider).errorMessage, isNotNull);

      // Attempt signup with valid compliant password
      final resultSuccess = await notifier.signUpWithEmail(
        'hero@example.com',
        'SuperSecret@123',
        'Aria',
        acceptedPrivacyPolicy: true,
      );

      expect(resultSuccess, isTrue);
      expect(container.read(authProvider).user, isNotNull);
      expect(container.read(authProvider).user!.email, 'hero@example.com');
      expect(container.read(authProvider).user!.displayName, 'Aria');
      expect(container.read(authProvider).user!.isGuest, isFalse);

      // Stored in database with salted hash
      final db = storage.loadUsersDatabase();
      expect(db.containsKey('hero@example.com'), isTrue);
      final storedRecord = db['hero@example.com']!;
      expect(storedRecord['passwordHash'], isNotEmpty);
      expect(storedRecord['salt'], isNotEmpty);
      // Raw password is never stored in plaintext
      expect(storedRecord['passwordHash'], isNot('SuperSecret@123'));
    });

    test('Sign up rejects duplicate email', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );

      final notifier = container.read(authProvider.notifier);
      await notifier.signUpWithEmail('hero@example.com', 'SecurePass@123', 'Aria', acceptedPrivacyPolicy: true);

      // Duplicate registration attempt
      final duplicate = await notifier.signUpWithEmail('hero@example.com', 'OtherSecurePass#456', 'Aria Two', acceptedPrivacyPolicy: true);
      expect(duplicate, isFalse);
      expect(container.read(authProvider).errorMessage, contains('already exists'));
    });

    test('Sign in verifies credentials and rejects incorrect passwords', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );

      final notifier = container.read(authProvider.notifier);
      await notifier.signUpWithEmail('hero@example.com', 'CorrectPass@123', 'Aria', acceptedPrivacyPolicy: true);
      await notifier.signOut();
      expect(container.read(authProvider).user!.isGuest, isTrue);

      // Attempt sign in with wrong password
      final wrongPwdResult = await notifier.signInWithEmail('hero@example.com', 'WrongPassword@123');
      expect(wrongPwdResult, isFalse);
      expect(container.read(authProvider).errorMessage, isNotNull);
      expect(container.read(authProvider).user!.isGuest, isTrue);

      // Attempt sign in with non-existent account
      final wrongEmailResult = await notifier.signInWithEmail('nobody@example.com', 'CorrectPass@123');
      expect(wrongEmailResult, isFalse);
      expect(container.read(authProvider).errorMessage, contains('Account not found'));

      // Sign in with correct password
      final successResult = await notifier.signInWithEmail('hero@example.com', 'CorrectPass@123');
      expect(successResult, isTrue);
      expect(container.read(authProvider).user!.email, 'hero@example.com');
      expect(container.read(authProvider).user!.displayName, 'Aria');
      expect(container.read(authProvider).user!.isGuest, isFalse);
    });

    test('Change password requires correct current password and updates database', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );

      final notifier = container.read(authProvider.notifier);
      await notifier.signUpWithEmail('hero@example.com', 'OldPassword@123', 'Aria', acceptedPrivacyPolicy: true);

      // Attempt change with incorrect current password
      final failAttempt = await notifier.changePassword(
        currentPassword: 'BadPassword@123',
        newPassword: 'NewBrandNewPassword@123',
      );
      expect(failAttempt, isFalse);
      expect(container.read(authProvider).errorMessage, contains('Current password is incorrect'));

      // Attempt change with non-compliant new password
      final shortAttempt = await notifier.changePassword(
        currentPassword: 'OldPassword@123',
        newPassword: '123',
      );
      expect(shortAttempt, isFalse);
      expect(container.read(authProvider).errorMessage, contains('at least 8 characters'));

      // Successful change
      final successAttempt = await notifier.changePassword(
        currentPassword: 'OldPassword@123',
        newPassword: 'NewBrandNewPassword@123',
      );
      expect(successAttempt, isTrue);

      // Verify sign in with old password fails now
      await notifier.signOut();
      final oldPwdLogin = await notifier.signInWithEmail('hero@example.com', 'OldPassword@123');
      expect(oldPwdLogin, isFalse);

      // Sign in with new password succeeds
      final newPwdLogin = await notifier.signInWithEmail('hero@example.com', 'NewBrandNewPassword@123');
      expect(newPwdLogin, isTrue);
      expect(container.read(authProvider).user!.email, 'hero@example.com');
    });

    test('User progress (habits, XP, pet levels, streak) is preserved without overwrite', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);

      // Save custom habits, pet, profile
      final customHabit = Habit(
        id: 'h_1',
        title: 'Morning Yoga',
        category: HabitCategory.mind.toCategoryItem(),
        frequency: HabitFrequency.daily,
        xpReward: 20,
        createdAt: DateTime.now(),
      );
      await storage.saveHabits([customHabit]);
      await storage.savePet(const Pet(
        id: 'pet_user',
        name: 'Thunder Lynx',
        species: PetSpecies.ironBear,
        level: 8,
        currentXp: 150,
        availableFoodXp: 80,
      ));

      // Re-read with fresh ProviderContainer as if app reopened or updated
      final freshContainer = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );

      final loadedHabits = freshContainer.read(habitsProvider);
      final loadedPet = freshContainer.read(petProvider);

      expect(loadedHabits.length, 1);
      expect(loadedHabits.first.title, 'Morning Yoga');
      expect(loadedPet.name, 'Thunder Lynx');
      expect(loadedPet.species, PetSpecies.ironBear);
      expect(loadedPet.level, 8);
      expect(loadedPet.petStage, PetStage.awakened);
    });
  });

  group('Widget Tests', () {
    testWidgets('App renders splash screen on fresh launch and transitions to AuthPage', (tester) async {
      SharedPreferences.setMockInitialValues({
        'hp_completed_auth_gate_v1': false,
        'hp_seen_tutorial_v1': false,
      });
      final prefs = await SharedPreferences.getInstance();
      final storageService = StorageService(prefs);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageServiceProvider.overrideWithValue(storageService),
          ],
          child: const PawketsApp(),
        ),
      );

      await tester.pump();
      expect(find.byType(SplashScreen), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('Continue as guest'), findsOneWidget);
    });

    testWidgets('App renders onboarding once auth gate is completed', (tester) async {
      SharedPreferences.setMockInitialValues({
        'hp_completed_auth_gate_v1': true,
      });
      final prefs = await SharedPreferences.getInstance();
      final storageService = StorageService(prefs);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageServiceProvider.overrideWithValue(storageService),
          ],
          child: const PawketsApp(),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.textContaining('Choose'), findsWidgets);
    });

    testWidgets('App renders main navigation directly once auth and tutorial are completed', (tester) async {
      SharedPreferences.setMockInitialValues({
        'hp_completed_auth_gate_v1': true,
        'hp_seen_tutorial_v1': true,
        'hp_selected_starter_pet_guest_v5': true,
      });
      final prefs = await SharedPreferences.getInstance();
      final storageService = StorageService(prefs);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageServiceProvider.overrideWithValue(storageService),
          ],
          child: const PawketsApp(),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Home'), findsWidgets);
      expect(find.text('Home'), findsWidgets);
      expect(find.text('Routines'), findsWidgets);
      expect(find.text('Leaderboard'), findsWidgets);
      // Walkthrough overlay has been removed from home screen
      expect(find.text('STEP 1 OF 3'), findsNothing);
      expect(find.text('Companion Pet Arena & Stages'), findsNothing);
    });

    testWidgets('App renders clean dashboard when walkthrough already seen', (tester) async {
      SharedPreferences.setMockInitialValues({
        'hp_completed_auth_gate_v1': true,
        'hp_seen_tutorial_v1': true,
        'hp_seen_home_walkthrough_v1': true,
        'hp_selected_starter_pet_guest_v5': true,
      });
      final prefs = await SharedPreferences.getInstance();
      final storageService = StorageService(prefs);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageServiceProvider.overrideWithValue(storageService),
          ],
          child: const PawketsApp(),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Home'), findsWidgets);
      expect(find.text('STEP 1 OF 3'), findsNothing);
      expect(find.text('Home'), findsWidgets);
    });

    testWidgets('CreateHabitPage shows required error when quest title is empty on submit', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storageService = StorageService(prefs);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageServiceProvider.overrideWithValue(storageService),
          ],
          child: const MaterialApp(
            home: CreateHabitPage(),
          ),
        ),
      );

      await tester.pump();

      // Attempt to tap CREATE HABIT QUEST with empty title
      final submitFinder = find.textContaining('Add'); if (submitFinder.evaluate().isEmpty) { /* fallback */ } final _ = submitFinder; 
      expect(submitFinder, findsOneWidget);
      await tester.tap(submitFinder);
      await tester.pump();

      // Expect required error to be displayed
      expect(find.byType(SnackBar), findsWidgets);
    });

    testWidgets('CreateHabitPage displays difficulty XP amounts (+15 XP, +30 XP, +50 XP)', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storageService = StorageService(prefs);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageServiceProvider.overrideWithValue(storageService),
          ],
          child: const MaterialApp(
            home: CreateHabitPage(),
          ),
        ),
      );

      await tester.pump();

      expect(find.text('+15 XP'), findsOneWidget);
      expect(find.text('+30 XP'), findsOneWidget);
      expect(find.text('+50 XP'), findsOneWidget);
    });

    testWidgets('HabitCard renders difficulty badge and XP reward', (tester) async {
      final habit = Habit(
        id: 'card_test',
        title: 'Morning Run',
        category: HabitCategory.fitness.toCategoryItem(),
        frequency: HabitFrequency.daily,
        xpReward: GameConstants.xpHard,
        currentStreak: 4,
        createdAt: DateTime.now(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HabitCard(
              habit: habit,
              onToggle: () {},
            ),
          ),
        ),
      );

      await tester.pump();

      expect(find.text('Morning Run'), findsOneWidget);
      expect(find.text('Hard'), findsOneWidget);
      expect(find.text('+50 XP'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
    });

    test('Marking a habit as done adds XP directly to pet currentXp', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );

      final initialPet = container.read(petProvider);
      expect(initialPet.currentXp, 0);

      // Create habit on clean slate
      final allCategories = container.read(categoriesProvider);
      container.read(habitsProvider.notifier).addHabit(
        title: 'Morning Meditation',
        category: allCategories.first,
        frequency: HabitFrequency.daily,
        xpReward: GameConstants.xpMedium,
      );

      final habit = container.read(habitsProvider).first;
      final xpReward = habit.xpReward;

      // Mark habit as done
      container.read(habitsProvider.notifier).toggleHabit(habit.id);

      final updatedPet = container.read(petProvider);
      // XP is added directly to pet
      expect(updatedPet.currentXp, xpReward);
      expect(updatedPet.totalXpFed, xpReward);
    });

    testWidgets('CreateHabitPage shows feedback SnackBar on successful quest creation', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storageService = StorageService(prefs);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageServiceProvider.overrideWithValue(storageService),
          ],
          child: const MaterialApp(
            home: CreateHabitPage(),
          ),
        ),
      );

      await tester.pump();

      // Enter title
      await tester.enterText(find.byType(TextField).first, 'Evening Meditation');
      await tester.pump();

      // Submit
      await tester.tap(find.text('CREATE HABIT QUEST'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(SnackBar), findsWidgets);
    });

    testWidgets('AuthPage renders Log In and Create Account buttons without spinning loader blocking', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storageService = StorageService(prefs);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageServiceProvider.overrideWithValue(storageService),
          ],
          child: const MaterialApp(
            home: AuthPage(),
          ),
        ),
      );

      await tester.pump();

      // Should show Log In button immediately without loader
      expect(find.text('Log in'), findsWidgets);
      expect(find.text('Authenticating...'), findsNothing);

      // Switch to Create Account mode
      await tester.tap(find.text('Sign up').first);
      await tester.pump();

      expect(find.text('Create account'), findsWidgets);
      expect(find.text('Name'), findsWidgets);
      expect(find.text('Authenticating...'), findsNothing);
    });

    test('Anti-cheat caps daily XP at maxDailyCompletionsCap preventing leaderboard spam', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );

      // Upgrade to Pro to remove the free 10-habit limit for this anti-cheat verification
      container.read(profileProvider.notifier).upgradeToPro();

      final categories = container.read(categoriesProvider);

      // Add 16 habits
      for (int i = 0; i < 16; i++) {
        container.read(habitsProvider.notifier).addHabit(
          title: 'Habit Quest $i',
          category: categories.first,
          xpReward: 30,
        );
      }

      // Complete the first 15 habits (allowed cap)
      final habits = container.read(habitsProvider);
      for (int i = 0; i < 15; i++) {
        container.read(habitsProvider.notifier).toggleHabit(habits[i].id);
      }

      // 15 habits * 30 XP = 450 total XP.
      // Level 1 takes 200 XP -> advances to Level 2.
      // Remaining XP = 450 - 200 = 250 XP at Level 2.
      expect(container.read(profileProvider).totalLifetimeXp, 15 * 30);
      expect(container.read(petProvider).level, 2);
      expect(container.read(petProvider).currentXp, 250);

      // Complete the 16th habit: completion is recorded, but XP is capped at 0
      container.read(habitsProvider.notifier).toggleHabit(habits[15].id);
      expect(container.read(profileProvider).totalLifetimeXp, 15 * 30);
      expect(container.read(petProvider).level, 2);
      expect(container.read(petProvider).currentXp, 250);
    });

    test('Disposable email addresses are rejected during sign up', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );

      final notifier = container.read(authProvider.notifier);

      final result = await notifier.signUpWithEmail(
        'test@mailinator.com',
        'supersecret123',
        'Scammer',
        acceptedPrivacyPolicy: true,
      );

      expect(result, isFalse);
      expect(container.read(authProvider).errorMessage, isNotNull);
    });

    test('Session inactivity detects 30+ days and logs user out', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);

      // Setup user in database and 31-day old session
      await storage.saveActiveSessionUserEmail('olduser@example.com');
      await storage.saveSessionLastActive(DateTime.now().subtract(const Duration(days: 31)));

      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );

      final authState = container.read(authProvider);
      expect(authState.user!.isGuest, isTrue);
      expect(authState.errorMessage, contains('Session expired'));
    });

    test('Google Sign In creates verified account and logs in', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );

      final success = await container.read(authProvider.notifier).signInWithGoogle(
        googleEmail: 'hero@gmail.com',
        googleDisplayName: 'Google Hero',
      );

      expect(success, isTrue);
      final user = container.read(authProvider).user;
      expect(user!.email, 'hero@gmail.com');
      expect(user.displayName, 'Google Hero');
      expect(user.authProvider, 'google');
      expect(user.isOtpVerified, isTrue);
    });

    test('Habit completion directly feeds pet XP and streak shields refill on Pro upgrade', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );

      // Verify non-pro behavior initially
      final profileBefore = container.read(profileProvider);
      expect(profileBefore.isPro, isFalse);

      // Upgrade to Pro
      container.read(profileProvider.notifier).upgradeToPro();
      final profileAfter = container.read(profileProvider);
      expect(profileAfter.isPro, isTrue);
      expect(profileAfter.streakShields >= 3, isTrue);

      // Add a habit
      final categories = container.read(categoriesProvider);
      container.read(habitsProvider.notifier).addHabit(
        title: 'Learn Flutter',
        category: categories.first,
        xpReward: 30,
      );

      final habit = container.read(habitsProvider).first;
      // Complete the habit: automatically adds directly to pet XP without treat bank
      container.read(habitsProvider.notifier).toggleHabit(habit.id);

      // Check pet XP: habit directly awards 30 XP
      final pet = container.read(petProvider);
      expect(pet.currentXp, 30);

      // Check lifetime XP: awards 30 lifetime XP
      final updatedProfile = container.read(profileProvider);
      expect(updatedProfile.totalLifetimeXp, 30);
    });

    test('Password change generates OTP and successfully updates password upon verification', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );

      final authNotifier = container.read(authProvider.notifier);

      // 1. Sign up user
      final signupOtp = await authNotifier.generateRegistrationOtp(
        email: 'user@example.com',
        password: 'InitialPassword@123',
        name: 'Tester',
        acceptedPrivacyPolicy: true,
      );
      expect(signupOtp, isNotNull);
      final signupSuccess = await authNotifier.verifyOtpAndCompleteSignUp(signupOtp!);
      expect(signupSuccess, isTrue);

      // 2. Request password change OTP
      final changeOtp = await authNotifier.generatePasswordChangeOtp(
        currentPassword: 'InitialPassword@123',
        newPassword: 'BrandNewPassword#456',
      );
      expect(changeOtp, isNotNull);
      expect(changeOtp!.length, 6);

      // Verify wrong code fails
      final wrongCodeSuccess = await authNotifier.verifyOtpAndChangePassword('000000');
      expect(wrongCodeSuccess, isFalse);

      // Verify correct code succeeds
      final correctCodeSuccess = await authNotifier.verifyOtpAndChangePassword(changeOtp);
      expect(correctCodeSuccess, isTrue);

      // Sign out and sign in with new password
      await authNotifier.signOut();
      final loginSuccess = await authNotifier.signInWithEmail('user@example.com', 'BrandNewPassword#456');
      expect(loginSuccess, isTrue);
    });

    test('Account deletion generates OTP and erases user data upon verification', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );

      final authNotifier = container.read(authProvider.notifier);

      // 1. Sign up user
      final signupOtp = await authNotifier.generateRegistrationOtp(
        email: 'delete_me@example.com',
        password: 'DeletePassword!123',
        name: 'Soon Deleted',
        acceptedPrivacyPolicy: true,
      );
      final signupSuccess = await authNotifier.verifyOtpAndCompleteSignUp(signupOtp!);
      expect(signupSuccess, isTrue);
      expect(container.read(authProvider).user!.email, 'delete_me@example.com');

      // 2. Request delete account OTP
      final deleteOtp = await authNotifier.generateDeleteAccountOtp();
      expect(deleteOtp, isNotNull);
      expect(deleteOtp!.length, 6);

      // Wrong code fails
      final wrongCodeSuccess = await authNotifier.verifyOtpAndDeleteAccount('999999');
      expect(wrongCodeSuccess, isFalse);
      expect(container.read(authProvider).user!.email, 'delete_me@example.com');

      // Correct code deletes account
      final deleteSuccess = await authNotifier.verifyOtpAndDeleteAccount(deleteOtp);
      expect(deleteSuccess, isTrue);
      expect(container.read(authProvider).user!.isGuest, isTrue);

      // Cannot log in anymore
      final loginAttempt = await authNotifier.signInWithEmail('delete_me@example.com', 'DeletePassword!123');
      expect(loginAttempt, isFalse);
    });

    test('Habit reordering and archiving functions correctly', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );

      final habitsNotifier = container.read(habitsProvider.notifier);
      final categories = container.read(categoriesProvider);

      habitsNotifier.addHabit(title: 'Quest A', category: categories.first, xpReward: 20);
      habitsNotifier.addHabit(title: 'Quest B', category: categories.first, xpReward: 30);
      habitsNotifier.addHabit(title: 'Quest C', category: categories.first, xpReward: 50);

      var list = container.read(habitsProvider);
      expect(list.length, 3);
      expect(list[0].title, 'Quest A');
      expect(list[1].title, 'Quest B');
      expect(list[2].title, 'Quest C');

      // Reorder Quest C to top
      habitsNotifier.reorderHabits(2, 0);
      list = container.read(habitsProvider);
      expect(list[0].title, 'Quest C');
      expect(list[1].title, 'Quest A');
      expect(list[2].title, 'Quest B');

      // Archive Quest A
      final questAId = list[1].id;
      habitsNotifier.toggleArchiveHabit(questAId);
      list = container.read(habitsProvider);
      expect(list.firstWhere((h) => h.id == questAId).isArchived, isTrue);

      // Unarchive Quest A
      habitsNotifier.toggleArchiveHabit(questAId);
      list = container.read(habitsProvider);
      expect(list.firstWhere((h) => h.id == questAId).isArchived, isFalse);
    });

    testWidgets('GoogleLogo widget renders official 4-color brand mark cleanly', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: GoogleLogo(size: 24),
            ),
          ),
        ),
      );

      expect(find.byType(GoogleLogo), findsOneWidget);
      expect(find.byType(CustomPaint), findsWidgets);
    });
  });
}
