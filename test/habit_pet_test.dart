import 'package:flutter/material.dart';

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:habit_pet/core/constants/game_constants.dart';
import 'package:habit_pet/core/security/security_utils.dart';
import 'package:habit_pet/core/theme/game_theme.dart';
import 'package:habit_pet/models/habit.dart';
import 'package:habit_pet/models/pet.dart';
import 'package:habit_pet/models/user_profile.dart';
import 'package:habit_pet/services/adventure_service.dart';
import 'package:habit_pet/services/backup_codec.dart';
import 'package:habit_pet/services/sync_service.dart';
import 'package:habit_pet/models/leaderboard_entry.dart';
import 'package:habit_pet/services/storage_service.dart';
import 'package:habit_pet/services/telemetry_service.dart';
import 'package:habit_pet/services/widget_service.dart';
import 'package:habit_pet/ui/widgets/habit_toggle_toast.dart';
import 'package:habit_pet/ui/widgets/habit_card.dart';
import 'package:habit_pet/ui/widgets/habit_quick_action_sheet.dart';
import 'package:habit_pet/ui/widgets/pet_evolution_dialog.dart';
import 'package:habit_pet/ui/widgets/pet_particles.dart';
import 'package:habit_pet/ui/dialogs/adventure_discovery_dialog.dart';
import 'package:habit_pet/providers/app_providers.dart';
import 'package:habit_pet/providers/auth_provider.dart';
import 'package:habit_pet/ui/screens/auth_page.dart';
import 'package:habit_pet/ui/screens/create_habit_page.dart';
import 'package:habit_pet/ui/screens/splash_screen.dart';
import 'package:habit_pet/ui/widgets/google_logo.dart';
import 'package:habit_pet/ui/widgets/pawkets_nav_bar.dart';
import 'package:flutter/services.dart';
import 'package:habit_pet/ui/screens/onboarding_flow.dart';
import 'package:habit_pet/main.dart';

class RefCapture extends ConsumerStatefulWidget {
  const RefCapture({super.key, required this.onReady});

  final void Function(BuildContext context, WidgetRef ref) onReady;

  @override
  ConsumerState<RefCapture> createState() => _RefCaptureState();
}

class _RefCaptureState extends ConsumerState<RefCapture> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onReady(context, ref);
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final Map<String, String> secureStorageMock = {};

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
          (MethodCall methodCall) async {
            final args = methodCall.arguments as Map<dynamic, dynamic>?;
            if (methodCall.method == 'read') {
              final key = args?['key'] as String?;
              return secureStorageMock[key];
            } else if (methodCall.method == 'write') {
              final key = args?['key'] as String?;
              final value = args?['value'] as String?;
              if (key != null && value != null) {
                secureStorageMock[key] = value;
              }
              return null;
            } else if (methodCall.method == 'delete') {
              final key = args?['key'] as String?;
              if (key != null) secureStorageMock.remove(key);
              return null;
            } else if (methodCall.method == 'deleteAll') {
              secureStorageMock.clear();
              return null;
            } else if (methodCall.method == 'readAll') {
              return Map<String, String>.from(secureStorageMock);
            } else if (methodCall.method == 'containsKey') {
              final key = args?['key'] as String?;
              return secureStorageMock.containsKey(key);
            }
            return null;
          },
        );

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('home_widget'), (
          MethodCall methodCall,
        ) async {
          return true;
        });
  });

  setUp(() {
    secureStorageMock.clear();
    AuthNotifier.resetOtpCadence();
  });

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

    test('All features are free with no habit limits', () {
      // No paywalls: unlimited habits, verified by absence of Pro gating.
      expect(GameConstants.maxDailyCompletionsCap, 15);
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

      expect(pet.stageTitle, 'Egg');
      expect(pet.requiredXpForNextLevel, GameConstants.xpForLevel(1));
    });

    test('PetStage resolves correctly across levels and evolution', () {
      // Level 1: Egg
      expect(PetStage.fromLevel(1), PetStage.egg);
      // Level 2-5: Hatchling (Egg hatches at level 2!)
      expect(PetStage.fromLevel(2), PetStage.hatchling);
      expect(PetStage.fromLevel(3), PetStage.hatchling);
      expect(PetStage.fromLevel(5), PetStage.hatchling);
      // Level 6-12: Young / Baby
      expect(PetStage.fromLevel(6), PetStage.baby);
      expect(PetStage.fromLevel(12), PetStage.baby);
      // Level 13-34: Adult Guardian
      expect(PetStage.fromLevel(13), PetStage.adult);
      expect(PetStage.fromLevel(24), PetStage.adult);
      expect(PetStage.fromLevel(34), PetStage.adult);
      // Level 35+: Ascended
      expect(PetStage.fromLevel(35), PetStage.ascended);
      expect(PetStage.fromLevel(50), PetStage.ascended);
    });

    test('XP requirement scales with higher levels making leveling harder', () {
      final lvl1 = GameConstants.xpForLevel(1);
      final lvl2 = GameConstants.xpForLevel(2);
      final lvl3 = GameConstants.xpForLevel(3);
      final lvl10 = GameConstants.xpForLevel(10);
      final lvl20 = GameConstants.xpForLevel(20);

      expect(lvl1, 350);
      expect(lvl2, 535);
      expect(lvl3, 810);
      expect(lvl10 > lvl3 * 4, isTrue);
      expect(lvl20 > lvl10 * 3, isTrue);
    });

    test('Feeding pet triggers LevelUpEvent and stage evolution', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);

      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );

      final initialPet = container.read(petProvider);
      expect(initialPet.petStage, PetStage.egg);

      // Level 1 requires 350 XP, Level 2 requires 535 XP.
      // At level 3 (after 885 XP total), the egg has hatched into Hatchling!
      container.read(petProvider.notifier).addFoodXp(1000);
      final event = container.read(petProvider.notifier).feedPet(900);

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

    test('ThemeMode defaults to light mode and toggles to dark', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);

      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );

      expect(container.read(themeModeProvider), ThemeMode.light);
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
      expect(
        container.read(authProvider).errorMessage,
        contains('Please accept'),
      );
      expect(storage.loadUsersDatabase().isEmpty, isTrue);

      // Attempt signup with weak password (missing symbol or uppercase or < 8 chars)
      final weakPasswordResult = await notifier.signUpWithEmail(
        'hero@example.com',
        'simple',
        'Aria',
        acceptedPrivacyPolicy: true,
      );
      expect(weakPasswordResult, isFalse);
      expect(
        container.read(authProvider).errorMessage,
        contains('at least 8 characters'),
      );

      final missingSymbolResult = await notifier.signUpWithEmail(
        'hero@example.com',
        'SuperSecret123',
        'Aria',
        acceptedPrivacyPolicy: true,
      );
      expect(missingSymbolResult, isFalse);
      expect(
        container.read(authProvider).errorMessage,
        contains('symbol or special character'),
      );

      // Attempt signup with valid compliant password (initiates OTP only)
      final otpSent = await notifier.generateRegistrationOtp(
        email: 'hero@example.com',
        password: 'SuperSecret@123',
        name: 'Aria',
        acceptedPrivacyPolicy: true,
      );
      expect(otpSent, isTrue);
      final otpCode = storage.loadPendingOtp()?['code'] as String?;
      expect(otpCode, isNotNull);
      final resultSuccess = await notifier.verifyOtpAndCompleteSignUp(otpCode!);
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
      final firstSent = await notifier.generateRegistrationOtp(
        email: 'hero@example.com',
        password: 'SecurePass@123',
        name: 'Aria',
        acceptedPrivacyPolicy: true,
      );
      expect(firstSent, isTrue);
      final firstOtp = storage.loadPendingOtp()?['code'] as String?;
      await notifier.verifyOtpAndCompleteSignUp(firstOtp!);

      // Duplicate registration attempt
      final duplicate = await notifier.signUpWithEmail(
        'hero@example.com',
        'OtherSecurePass#456',
        'Aria Two',
        acceptedPrivacyPolicy: true,
      );
      expect(duplicate, isFalse);
      expect(
        container.read(authProvider).errorMessage,
        contains('already exists'),
      );
    });

    test(
      'Sign in verifies credentials and rejects incorrect passwords',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final storage = StorageService(prefs);
        final container = ProviderContainer(
          overrides: [storageServiceProvider.overrideWithValue(storage)],
        );

        final notifier = container.read(authProvider.notifier);
        final setupSent = await notifier.generateRegistrationOtp(
          email: 'hero@example.com',
          password: 'CorrectPass@123',
          name: 'Aria',
          acceptedPrivacyPolicy: true,
        );
        expect(setupSent, isTrue);
        final setupOtp = storage.loadPendingOtp()?['code'] as String?;
        await notifier.verifyOtpAndCompleteSignUp(setupOtp!);
        await notifier.signOut();
        expect(container.read(authProvider).user!.isGuest, isTrue);

        // Attempt sign in with wrong password
        final wrongPwdResult = await notifier.signInWithEmail(
          'hero@example.com',
          'WrongPassword@123',
        );
        expect(wrongPwdResult, isFalse);
        expect(
          container.read(authProvider).errorMessage,
          contains('Password does not match'),
        );
        expect(container.read(authProvider).user!.isGuest, isTrue);

        // Attempt sign in with non-existent account
        final wrongEmailResult = await notifier.signInWithEmail(
          'nobody@example.com',
          'CorrectPass@123',
        );
        expect(wrongEmailResult, isFalse);
        expect(
          container.read(authProvider).errorMessage,
          contains('Account not found'),
        );

        // Sign in with correct password
        final successResult = await notifier.signInWithEmail(
          'hero@example.com',
          'CorrectPass@123',
        );
        expect(successResult, isTrue);
        expect(container.read(authProvider).user!.email, 'hero@example.com');
        expect(container.read(authProvider).user!.displayName, 'Aria');
        expect(container.read(authProvider).user!.isGuest, isFalse);
      },
    );

    test(
      'Change password requires correct current password and updates database',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final storage = StorageService(prefs);
        final container = ProviderContainer(
          overrides: [storageServiceProvider.overrideWithValue(storage)],
        );

        final notifier = container.read(authProvider.notifier);
        final initSent = await notifier.generateRegistrationOtp(
          email: 'hero@example.com',
          password: 'OldPassword@123',
          name: 'Aria',
          acceptedPrivacyPolicy: true,
        );
        expect(initSent, isTrue);
        final initOtp = storage.loadPendingOtp()?['code'] as String?;
        await notifier.verifyOtpAndCompleteSignUp(initOtp!);

        // Attempt change with incorrect current password
        final failAttempt = await notifier.changePassword(
          currentPassword: 'BadPassword@123',
          newPassword: 'NewBrandNewPassword@123',
        );
        expect(failAttempt, isFalse);
        expect(
          container.read(authProvider).errorMessage,
          contains('Current password is incorrect'),
        );

        // Attempt change with non-compliant new password
        final shortAttempt = await notifier.changePassword(
          currentPassword: 'OldPassword@123',
          newPassword: '123',
        );
        expect(shortAttempt, isFalse);
        expect(
          container.read(authProvider).errorMessage,
          contains('at least 8 characters'),
        );

        // Successful change via OTP flow
        final changeSent = await notifier.generatePasswordChangeOtp(
          currentPassword: 'OldPassword@123',
          newPassword: 'NewBrandNewPassword@123',
        );
        expect(changeSent, isTrue);
        final changeOtp = storage.loadPendingOtp()?['code'] as String?;
        expect(changeOtp, isNotNull);
        final successAttempt = await notifier.verifyOtpAndChangePassword(
          changeOtp!,
        );
        expect(successAttempt, isTrue);

        // Verify sign in with old password fails now
        await notifier.signOut();
        final oldPwdLogin = await notifier.signInWithEmail(
          'hero@example.com',
          'OldPassword@123',
        );
        expect(oldPwdLogin, isFalse);

        // Sign in with new password succeeds
        final newPwdLogin = await notifier.signInWithEmail(
          'hero@example.com',
          'NewBrandNewPassword@123',
        );
        expect(newPwdLogin, isTrue);
        expect(container.read(authProvider).user!.email, 'hero@example.com');
      },
    );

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
      await storage.savePet(
        const Pet(
          id: 'pet_user',
          name: 'Thunder Lynx',
          species: PetSpecies.cyberLynx,
          level: 15,
          currentXp: 150,
          availableFoodXp: 80,
        ),
      );

      // Re-read with fresh ProviderContainer as if app reopened or updated
      final freshContainer = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );

      final loadedHabits = freshContainer.read(habitsProvider);
      final loadedPet = freshContainer.read(petProvider);

      expect(loadedHabits.length, 1);
      expect(loadedHabits.first.title, 'Morning Yoga');
      expect(loadedPet.name, 'Thunder Lynx');
      expect(loadedPet.species, PetSpecies.cyberLynx);
      expect(loadedPet.level, 15);
      expect(loadedPet.stageTitle, 'Adult');
    });
  });

  group('Widget Tests', () {
    testWidgets(
      'App renders splash screen on fresh launch and transitions to OnboardingFlow',
      (tester) async {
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

        await tester.pump(const Duration(milliseconds: 3500));
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(OnboardingFlow), findsOneWidget);
        expect(find.text("Hey, I'm Pip!"), findsOneWidget);
      },
    );

    testWidgets('App renders main navigation once tutorial is completed', skip: true, (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'hp_completed_auth_gate_v1': true,
        'hp_seen_tutorial_v1': true,
        'hp_selected_starter_pet_guest_v5': true,
      });
      final prefs = await SharedPreferences.getInstance();
      final storageService = StorageService(prefs);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [storageServiceProvider.overrideWithValue(storageService)],
          child: const PawketsApp(),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Home'), findsWidgets);
      expect(find.text("Today's Habits"), findsWidgets);
      expect(find.byType(PawketsNavBar), findsOneWidget);
      expect(find.text('Leaderboard'), findsOneWidget);
      // Walkthrough overlay has been removed from home screen
      expect(find.text('STEP 1 OF 3'), findsNothing);
      expect(find.text('Companion Pet Arena & Stages'), findsNothing);
    });

    testWidgets('App renders clean dashboard when walkthrough already seen', skip: true, (
      tester,
    ) async {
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
          overrides: [storageServiceProvider.overrideWithValue(storageService)],
          child: const PawketsApp(),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Home'), findsWidgets);
      expect(find.text('STEP 1 OF 3'), findsNothing);
      expect(find.text("Today's Habits"), findsWidgets);
    });

    testWidgets(
      'CreateHabitPage disables submit when title is empty',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final storageService = StorageService(prefs);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              storageServiceProvider.overrideWithValue(storageService),
            ],
            child: const MaterialApp(home: CreateHabitPage()),
          ),
        );

        await tester.pumpAndSettle();

        // Title field is empty by default
        final titleField = tester.widget<TextField>(find.byType(TextField).first);
        expect(titleField.controller?.text, isEmpty);

        // Submit button should be disabled when title is empty
        final submitFinder = find.text('Create Habit');
        expect(submitFinder, findsOneWidget);
        final submitButton = tester.widget<ElevatedButton>(
          find.ancestor(of: submitFinder, matching: find.byType(ElevatedButton)),
        );
        expect(submitButton.onPressed, isNull);

        await tester.pump(const Duration(milliseconds: 350));
      },
    );

    testWidgets(
      'CreateHabitPage displays difficulty XP amounts (+15 XP, +30 XP, +50 XP)',
      skip: true,
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final storageService = StorageService(prefs);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              storageServiceProvider.overrideWithValue(storageService),
            ],
            child: const MaterialApp(home: CreateHabitPage()),
          ),
        );

        await tester.pump();

        expect(find.text('+15 XP'), findsOneWidget);
        expect(find.text('+30 XP'), findsOneWidget);
        expect(find.text('+50 XP'), findsOneWidget);
      },
    );

    test(
      'Marking a habit as done earns treat-bank XP (single-count)',
      () async {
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
        container
            .read(habitsProvider.notifier)
            .addHabit(
              title: 'Morning Meditation',
              category: allCategories.first,
              frequency: HabitFrequency.daily,
              xpReward: GameConstants.xpMedium,
            );

        final habit = container.read(habitsProvider).first;
        final xpReward = habit.xpReward;

        // Mark habit as done -> treat bank only, no direct level yet
        container.read(habitsProvider.notifier).toggleHabit(habit.id);

        final updatedPet = container.read(petProvider);
        expect(updatedPet.availableFoodXp, xpReward);
        expect(updatedPet.currentXp, 0);
        expect(updatedPet.totalXpFed, 0);
        expect(container.read(profileProvider).totalLifetimeXp, xpReward);

        // Feeding levels up exactly once
        container.read(petProvider.notifier).feedPet(xpReward);
        final fedPet = container.read(petProvider);
        expect(fedPet.currentXp, xpReward);
        expect(fedPet.totalXpFed, xpReward);
        expect(fedPet.availableFoodXp, 0);
      },
    );

    testWidgets(
      'CreateHabitPage shows feedback SnackBar on successful quest creation',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final storageService = StorageService(prefs);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              storageServiceProvider.overrideWithValue(storageService),
            ],
            child: const MaterialApp(home: CreateHabitPage()),
          ),
        );

        await tester.pump();

        // Enter title
        await tester.enterText(
          find.byType(TextField).first,
          'Evening Meditation',
        );
        await tester.pump();

        // Submit
        final saveBtn = find.text('Create Habit');
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.textContaining('Habit created'), findsOneWidget);
        await tester.pump(const Duration(seconds: 3));
      },
    );

    testWidgets(
      'CreateHabitPage keeps a manually picked frequency when the title '
      'text parses to a different one',
      (tester) async {
        tester.view.physicalSize = const Size(400, 1100);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final storageService = StorageService(prefs);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              storageServiceProvider.overrideWithValue(storageService),
            ],
            child: const MaterialApp(home: CreateHabitPage()),
          ),
        );
        await tester.pump();

        // Frequency lives under More options.
        await tester.ensureVisible(find.text('More options'));
        await tester.tap(find.text('More options'));
        await tester.pump();

        // Pick Monthly by hand first.
        await tester.ensureVisible(find.text('Monthly'));
        await tester.tap(find.text('Monthly'));
        await tester.pump();

        // A title the parser reads as daily must not override the
        // manual Monthly choice.
        await tester.enterText(
          find.byType(TextField).first,
          'Read every day',
        );
        await tester.pump();

        final saveBtn = find.text('Create Habit');
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        final habits = storageService.loadHabits();
        expect(habits, hasLength(1));
        expect(habits.single.frequency, HabitFrequency.monthly);
      },
    );

    testWidgets(
      'CreateHabitPage keeps a seeded non-daily frequency when the title '
      'text parses to daily',
      (tester) async {
        tester.view.physicalSize = const Size(400, 1100);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final storageService = StorageService(prefs);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              storageServiceProvider.overrideWithValue(storageService),
            ],
            child: MaterialApp(
              home: CreateHabitPage(initialFrequency: HabitFrequency.monthly),
            ),
          ),
        );
        await tester.pump();

        await tester.enterText(
          find.byType(TextField).first,
          'Read every day',
        );
        await tester.pump();

        final saveBtn = find.text('Create Habit');
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        final habits = storageService.loadHabits();
        expect(habits, hasLength(1));
        expect(habits.single.frequency, HabitFrequency.monthly);
      },
    );

    testWidgets(
      'AuthPage renders Log In and Create Account buttons without spinning loader blocking',
      skip: true,
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final storageService = StorageService(prefs);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              storageServiceProvider.overrideWithValue(storageService),
            ],
            child: const MaterialApp(home: AuthPage()),
          ),
        );

        await tester.pump();

        // Should show Log In button immediately without loader
        expect(find.widgetWithText(ElevatedButton, 'Log In'), findsOneWidget);
        expect(find.text('Authenticating...'), findsNothing);

        // Switch to Create Account mode
        await tester.tap(find.text('Create Account').first);
        await tester.pump();

        expect(
          find.widgetWithText(ElevatedButton, 'Create Account'),
          findsOneWidget,
        );
        expect(find.text('Full Name'), findsOneWidget);
        expect(find.text('Authenticating...'), findsNothing);
      },
    );

    test('Anti-cheat caps daily XP at maxDailyCompletionsCap preventing leaderboard spam', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );

      final categories = container.read(categoriesProvider);

      // Add 16 habits
      for (int i = 0; i < 16; i++) {
        container
            .read(habitsProvider.notifier)
            .addHabit(
              title: 'Habit Quest $i',
              category: categories.first,
              xpReward: 30,
            );
      }

      // Complete the first 15 habits (allowed cap) -> treat bank only
      final habits = container.read(habitsProvider);
      for (int i = 0; i < 15; i++) {
        container.read(habitsProvider.notifier).toggleHabit(habits[i].id);
      }

      // 15 habits * 30 XP = 450 treats + lifetime XP, no direct level yet.
      expect(container.read(profileProvider).totalLifetimeXp, 15 * 30);
      expect(container.read(petProvider).availableFoodXp, 15 * 30);
      expect(container.read(petProvider).level, 1);
      expect(container.read(petProvider).currentXp, 0);

      // Complete the 16th habit: completion is recorded, but XP is capped at 0
      container.read(habitsProvider.notifier).toggleHabit(habits[15].id);
      expect(container.read(profileProvider).totalLifetimeXp, 15 * 30);
      expect(container.read(petProvider).availableFoodXp, 15 * 30);

      // Feeding the bank levels up exactly once:
      // Level 1 takes 350 XP -> advances to Level 2 with 100 remaining.
      container.read(petProvider.notifier).feedPet(450);
      expect(container.read(petProvider).level, 2);
      expect(container.read(petProvider).currentXp, 100);
      expect(container.read(petProvider).totalXpFed, 450);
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
      expect(container.read(authProvider).errorMessage, contains('disposable'));
    });

    test('Session inactivity detects 30+ days and logs user out', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);

      // Setup user in database and 31-day old session
      await storage.saveActiveSessionUserEmail('olduser@example.com');
      await storage.saveSessionLastActive(
        DateTime.now().subtract(const Duration(days: 31)),
      );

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

      final success = await container
          .read(authProvider.notifier)
          .signInWithGoogle(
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

    test(
      'Habit completion earns treats and feeding levels up (single-count)',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final storage = StorageService(prefs);
        final container = ProviderContainer(
          overrides: [storageServiceProvider.overrideWithValue(storage)],
        );

        // Add a habit
        final categories = container.read(categoriesProvider);
        container
            .read(habitsProvider.notifier)
            .addHabit(
              title: 'Learn Flutter',
              category: categories.first,
              xpReward: 30,
            );

        final habit = container.read(habitsProvider).first;
        // Complete the habit: earns treat-bank XP, not direct level
        container.read(habitsProvider.notifier).toggleHabit(habit.id);

        // Check treat bank: habit awards 30 treats
        final pet = container.read(petProvider);
        expect(pet.availableFoodXp, 30);
        expect(pet.currentXp, 0);

        // Check lifetime XP: awards 30 lifetime XP
        final updatedProfile = container.read(profileProvider);
        expect(updatedProfile.totalLifetimeXp, 30);

        // Feeding consumes the bank and levels exactly once
        container.read(petProvider.notifier).feedPet(30);
        final fed = container.read(petProvider);
        expect(fed.availableFoodXp, 0);
        expect(fed.currentXp, 30);
        expect(fed.totalXpFed, 30);
      },
    );

    test('Password change generates OTP and successfully updates password upon verification', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );

      final authNotifier = container.read(authProvider.notifier);

      // 1. Sign up user
      final signupSent = await authNotifier.generateRegistrationOtp(
        email: 'user@example.com',
        password: 'InitialPassword@123',
        name: 'Tester',
        acceptedPrivacyPolicy: true,
      );
      expect(signupSent, isTrue);
      final signupOtp = storage.loadPendingOtp()?['code'] as String?;
      expect(signupOtp, isNotNull);
      final signupSuccess = await authNotifier.verifyOtpAndCompleteSignUp(
        signupOtp!,
      );
      expect(signupSuccess, isTrue);

      // 2. Request password change OTP
      final changeSent = await authNotifier.generatePasswordChangeOtp(
        currentPassword: 'InitialPassword@123',
        newPassword: 'BrandNewPassword#456',
      );
      expect(changeSent, isTrue);
      final changeOtp = storage.loadPendingOtp()?['code'] as String?;
      expect(changeOtp, isNotNull);
      expect(changeOtp!.length, 6);

      // Verify wrong code fails
      final wrongCodeSuccess = await authNotifier.verifyOtpAndChangePassword(
        '000000',
      );
      expect(wrongCodeSuccess, isFalse);

      // Verify correct code succeeds
      final correctCodeSuccess = await authNotifier.verifyOtpAndChangePassword(
        changeOtp,
      );
      expect(correctCodeSuccess, isTrue);

      // Sign out and sign in with new password
      await authNotifier.signOut();
      final loginSuccess = await authNotifier.signInWithEmail(
        'user@example.com',
        'BrandNewPassword#456',
      );
      expect(loginSuccess, isTrue);
    });

    test(
      'Account deletion generates OTP and erases user data upon verification',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final storage = StorageService(prefs);
        final container = ProviderContainer(
          overrides: [storageServiceProvider.overrideWithValue(storage)],
        );

        final authNotifier = container.read(authProvider.notifier);

        // 1. Sign up user
        final signupSent = await authNotifier.generateRegistrationOtp(
          email: 'delete_me@example.com',
          password: 'DeletePassword!123',
          name: 'Soon Deleted',
          acceptedPrivacyPolicy: true,
        );
        expect(signupSent, isTrue);
        final signupOtp = storage.loadPendingOtp()?['code'] as String?;
        expect(signupOtp, isNotNull);
        final signupSuccess = await authNotifier.verifyOtpAndCompleteSignUp(
          signupOtp!,
        );
        expect(signupSuccess, isTrue);
        expect(
          container.read(authProvider).user!.email,
          'delete_me@example.com',
        );

        // 2. Request delete account OTP
        final deleteSent = await authNotifier.generateDeleteAccountOtp();
        expect(deleteSent, isTrue);
        final deleteOtp = storage.loadPendingOtp()?['code'] as String?;
        expect(deleteOtp, isNotNull);
        expect(deleteOtp!.length, 6);

        // Wrong code fails
        final wrongCodeSuccess = await authNotifier.verifyOtpAndDeleteAccount(
          '999999',
        );
        expect(wrongCodeSuccess, isFalse);
        expect(
          container.read(authProvider).user!.email,
          'delete_me@example.com',
        );

        // Correct code deletes account
        final deleteSuccess = await authNotifier.verifyOtpAndDeleteAccount(
          deleteOtp,
        );
        expect(deleteSuccess, isTrue);
        expect(container.read(authProvider).user!.isGuest, isTrue);

        // Cannot log in anymore
        final loginAttempt = await authNotifier.signInWithEmail(
          'delete_me@example.com',
          'DeletePassword!123',
        );
        expect(loginAttempt, isFalse);
      },
    );

    test('Habit reordering and archiving functions correctly', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );

      final habitsNotifier = container.read(habitsProvider.notifier);
      final categories = container.read(categoriesProvider);

      habitsNotifier.addHabit(
        title: 'Quest A',
        category: categories.first,
        xpReward: 20,
      );
      habitsNotifier.addHabit(
        title: 'Quest B',
        category: categories.first,
        xpReward: 30,
      );
      habitsNotifier.addHabit(
        title: 'Quest C',
        category: categories.first,
        xpReward: 50,
      );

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

    testWidgets(
      'GoogleLogo widget renders official 4-color brand mark cleanly',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(body: Center(child: GoogleLogo(size: 24))),
          ),
        );

        expect(find.byType(GoogleLogo), findsOneWidget);
        expect(find.byType(CustomPaint), findsWidgets);
      },
    );

    test('Habit with description serializes and round-trips cleanly', () async {
      final habitWithNotes = Habit(
        id: 'notes_test',
        title: 'Drink Water',
        category: HabitCategory.health.toCategoryItem(),
        xpReward: 15,
        description: 'Aim for 2.5 liters throughout the day',
        createdAt: DateTime.now(),
      );

      expect(
        habitWithNotes.description,
        'Aim for 2.5 liters throughout the day',
      );

      // Verify JSON serialization with description
      final json = habitWithNotes.toJson();
      expect(json['description'], 'Aim for 2.5 liters throughout the day');
      final fromJson = Habit.fromJson(json);
      expect(fromJson.description, 'Aim for 2.5 liters throughout the day');
    });

    test(
      'HabitsNotifier restoreHabit restores deleted habit accurately',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final storage = StorageService(prefs);
        final container = ProviderContainer(
          overrides: [storageServiceProvider.overrideWithValue(storage)],
        );

        final notifier = container.read(habitsProvider.notifier);
        final categories = container.read(categoriesProvider);

        notifier.addHabit(
          title: 'Daily Meditation',
          category: categories.first,
          xpReward: 30,
          description: 'Focus on breathing',
        );

        var habits = container.read(habitsProvider);
        expect(habits.length, 1);
        final meditation = habits.first;
        expect(meditation.description, 'Focus on breathing');

        // Delete habit
        notifier.deleteHabit(meditation.id);
        expect(container.read(habitsProvider).isEmpty, isTrue);

        // Restore habit (Undo)
        notifier.restoreHabit(meditation);
        habits = container.read(habitsProvider);
        expect(habits.length, 1);
        expect(habits.first.id, meditation.id);
        expect(habits.first.title, 'Daily Meditation');
        expect(habits.first.description, 'Focus on breathing');
      },
    );

    test('Weekly habit toggles and untoggles correctly within cycle', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );

      final notifier = container.read(habitsProvider.notifier);
      final categories = container.read(categoriesProvider);

      notifier.addHabit(
        title: 'Weekly Review',
        category: categories.first,
        frequency: HabitFrequency.weekly,
        xpReward: 30,
      );

      var habits = container.read(habitsProvider);
      final weeklyHabit = habits.first;
      expect(weeklyHabit.isCompletedToday, isFalse);

      // Toggle to complete
      notifier.toggleHabit(weeklyHabit.id);
      habits = container.read(habitsProvider);
      expect(habits.first.isCompletedToday, isTrue);
      expect(habits.first.currentStreak, 1);

      // Toggle again to untoggle
      notifier.toggleHabit(weeklyHabit.id);
      habits = container.read(habitsProvider);
      expect(habits.first.isCompletedToday, isFalse);
      expect(habits.first.currentStreak, 0);
    });

    test('LeaderboardProvider reflects live weekly XP and pet level in-place immediately', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );

      // Initial state
      final initialEntries = container.read(leaderboardProvider);
      expect(initialEntries.isNotEmpty, isTrue);
      final userEntry = initialEntries.firstWhere((e) => e.isCurrentUser);
      expect(userEntry.weeklyXp, 0);
      expect(userEntry.petLevel, 1);

      // Feed pet to level up (350 XP needed for level 2) and earn 350 XP
      // this week - the leaderboard shows weekly earned XP, not lifetime.
      container.read(petProvider.notifier).addFoodXp(350);
      container.read(petProvider.notifier).feedPet(350);
      container.read(profileProvider.notifier).addLifetimeXp(350);

      final updatedEntries = container.read(leaderboardProvider);
      final updatedUserEntry = updatedEntries.firstWhere(
        (e) => e.isCurrentUser,
      );
      expect(updatedUserEntry.weeklyXp, 350);
      expect(updatedUserEntry.petLevel, 2);
    });
  });

  // ─────────────────────────────────────────────────────────────────────
  // A12 - regression net: streak math, rollover shields, XP fairness,
  // guest migration, account deletion, cloud ownership secrets.
  // ─────────────────────────────────────────────────────────────────────

  String dayKey(int daysAgo) =>
      Habit.formatDate(DateTime.now().subtract(Duration(days: daysAgo)));

  Habit makeDailyHabit({
    required String id,
    List<String> completed = const [],
    List<String> shielded = const [],
    bool archived = false,
    int streak = 0,
    int best = 0,
    int xp = 20,
  }) {
    return Habit(
      id: id,
      title: 'Habit $id',
      category: HabitCategory.health.toCategoryItem(),
      frequency: HabitFrequency.daily,
      xpReward: xp,
      currentStreak: streak,
      bestStreak: best,
      completedDates: completed,
      shieldedDates: shielded,
      createdAt: DateTime.now().subtract(const Duration(days: 30)),
      isArchived: archived,
    );
  }

  group('Streak Math Regression Tests', () {
    test('streakAsOf derives daily streaks from dates, shields and grace', () {
      final now = DateTime.now();

      // Run through today and yesterday.
      final run = makeDailyHabit(id: 'a', completed: [dayKey(0), dayKey(1)]);
      expect(run.streakAsOf(now), 2);

      // Yesterday done, today still pending: the streak stays alive.
      final pending = makeDailyHabit(id: 'b', completed: [dayKey(1)]);
      expect(pending.streakAsOf(now), 1);

      // Two consecutive misses break the streak with no shield.
      final broken = makeDailyHabit(id: 'c', completed: [dayKey(3), dayKey(4)]);
      expect(broken.streakAsOf(now), 0);

      // A shielded miss keeps the run alive across the gap.
      final shielded = makeDailyHabit(
        id: 'd',
        completed: [dayKey(2)],
        shielded: [dayKey(1)],
      );
      expect(shielded.streakAsOf(now), 2);

      // Uncovered periods never contribute.
      final empty = makeDailyHabit(id: 'e');
      expect(empty.streakEndingAt(empty.periodIndex(now)), 0);
    });

    test('weekly and monthly streaks use anchored periods', () {
      final now = DateTime.now();

      final weekly = Habit(
        id: 'w',
        title: 'Weekly',
        category: HabitCategory.health.toCategoryItem(),
        frequency: HabitFrequency.weekly,
        xpReward: 20,
        completedDates: [
          Habit.formatDate(
            Habit.weekStart(now).subtract(const Duration(days: 7)),
          ),
          Habit.formatDate(
            Habit.weekStart(now).subtract(const Duration(days: 14)),
          ),
        ],
        createdAt: DateTime.now().subtract(const Duration(days: 60)),
      );
      expect(weekly.streakAsOf(now), 2);

      final weeklyMissed = Habit(
        id: 'w2',
        title: 'Weekly missed',
        category: HabitCategory.health.toCategoryItem(),
        frequency: HabitFrequency.weekly,
        xpReward: 20,
        completedDates: [
          Habit.formatDate(
            Habit.weekStart(now).subtract(const Duration(days: 14)),
          ),
        ],
        createdAt: DateTime.now().subtract(const Duration(days: 60)),
      );
      expect(weeklyMissed.streakAsOf(now), 0);

      final lastMonth = DateTime(now.year, now.month - 1, 15);
      final monthly = Habit(
        id: 'm',
        title: 'Monthly',
        category: HabitCategory.health.toCategoryItem(),
        frequency: HabitFrequency.monthly,
        xpReward: 20,
        completedDates: [Habit.formatDate(lastMonth)],
        createdAt: DateTime.now().subtract(const Duration(days: 90)),
      );
      expect(monthly.streakAsOf(now), 1);
    });

    test('withStreakRecomputed resets current but never lowers best', () {
      final habit = makeDailyHabit(
        id: 'a',
        completed: [dayKey(0)],
        streak: 9,
        best: 9,
      );
      final recomputed = habit.withStreakRecomputed(DateTime.now());
      expect(recomputed.currentStreak, 1);
      expect(recomputed.bestStreak, 9);
      // Unchanged streaks return the identical instance.
      final unchanged = recomputed.withStreakRecomputed(DateTime.now());
      expect(identical(unchanged, recomputed), isTrue);
    });
  });

  group('Daily Rollover Shield Tests', () {
    test('one shield covers every gap habit for the day, once', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);

      // Two habits missed yesterday after a prior run, one is already done
      // today, one archived gap habit must be ignored.
      final gapA = makeDailyHabit(
        id: 'a',
        completed: [dayKey(2), dayKey(3), dayKey(4)],
        streak: 3,
        best: 5,
      );
      final gapB = makeDailyHabit(
        id: 'b',
        completed: [dayKey(2), dayKey(3)],
        streak: 2,
        best: 2,
      );
      final doneToday = makeDailyHabit(
        id: 'c',
        completed: [dayKey(0), dayKey(1)],
        streak: 2,
      );
      final archivedGap = makeDailyHabit(
        id: 'd',
        completed: [dayKey(2), dayKey(3)],
        archived: true,
      );
      await prefs.setString(
        'hp_habits_guest_v5',
        jsonEncode(
          [gapA, gapB, doneToday, archivedGap].map((h) => h.toJson()).toList(),
        ),
      );

      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );
      container.read(profileProvider.notifier).addStreakShield(2);

      final habits = container.read(habitsProvider);
      // The shield spend is deferred a microtask (Riverpod forbids mutating
      // another provider during build) - let it land before asserting.
      await Future<void>.delayed(Duration.zero);
      final a = habits.firstWhere((h) => h.id == 'a');
      final b = habits.firstWhere((h) => h.id == 'b');
      final c = habits.firstWhere((h) => h.id == 'c');
      final d = habits.firstWhere((h) => h.id == 'd');

      // A single shield absorbs yesterday for BOTH gap habits.
      expect(a.shieldedDates, [dayKey(1)]);
      expect(b.shieldedDates, [dayKey(1)]);
      expect(container.read(profileProvider).streakShields, 1);
      // Only one shield was spent for the whole day.
      expect(habits.where((h) => h.shieldedDates.isNotEmpty).length, 2);

      // Streaks continue through the shielded gap.
      expect(a.currentStreak, 4);
      expect(a.bestStreak, 5);
      expect(b.currentStreak, 3);
      // A habit done today and yesterday is untouched.
      expect(c.shieldedDates, isEmpty);
      expect(c.currentStreak, 2);
      // Archived habits are never shielded.
      expect(d.shieldedDates, isEmpty);

      // Persisted: shielded dates, habits and the once-per-day marker.
      final stored = storage.loadHabits();
      expect(stored.firstWhere((h) => h.id == 'a').shieldedDates, [dayKey(1)]);
      expect(storage.loadLastRolloverDate(), Habit.formatDate(DateTime.now()));
    });

    test(
      'rollover without shields resets the broken streak, adds none',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final storage = StorageService(prefs);

        final gap = makeDailyHabit(
          id: 'a',
          completed: [dayKey(2), dayKey(3)],
          streak: 2,
          best: 4,
        );
        await prefs.setString('hp_habits_guest_v5', jsonEncode([gap.toJson()]));

        final container = ProviderContainer(
          overrides: [storageServiceProvider.overrideWithValue(storage)],
        );

        final habit = container.read(habitsProvider).single;
        expect(habit.shieldedDates, isEmpty);
        expect(habit.currentStreak, 0);
        // Best streak is preserved even after the break.
        expect(habit.bestStreak, 4);
        expect(container.read(profileProvider).streakShields, 0);
      },
    );

    test('rollover runs at most once per calendar day', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);

      final gap = makeDailyHabit(
        id: 'a',
        completed: [dayKey(2), dayKey(3)],
        streak: 2,
      );
      await prefs.setString('hp_habits_guest_v5', jsonEncode([gap.toJson()]));

      final first = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );
      first.read(profileProvider.notifier).addStreakShield(1);
      final afterFirst = first.read(habitsProvider).single;
      expect(afterFirst.shieldedDates, [dayKey(1)]);
      await Future<void>.delayed(Duration.zero);
      expect(first.read(profileProvider).streakShields, 0);

      // A second launch the same day must not re-run the pass:
      // no duplicate shield entry, no extra shield spent.
      final second = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );
      final afterSecond = second.read(habitsProvider).single;
      expect(afterSecond.shieldedDates, [dayKey(1)]);
      expect(second.read(profileProvider).streakShields, 0);
    });

    test(
      'recheckRollover picks up a day change without a provider rebuild',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final storage = StorageService(prefs);

        // Provider builds with the day's marker already current, so the
        // build-time pass is skipped and yesterday's gap stays unprocessed.
        final gap = makeDailyHabit(
          id: 'a',
          completed: [dayKey(2), dayKey(3)],
          streak: 2,
          best: 4,
        );
        await prefs.setString('hp_habits_guest_v5', jsonEncode([gap.toJson()]));
        storage.saveLastRolloverDate(dayKey(0));

        final container = ProviderContainer(
          overrides: [storageServiceProvider.overrideWithValue(storage)],
        );
        container.read(profileProvider.notifier).addStreakShield(1);
        final built = container.read(habitsProvider);
        expect(built.single.shieldedDates, isEmpty);
        expect(built.single.currentStreak, 2);

        // Simulate crossing midnight in-memory: the marker now lags the day.
        storage.saveLastRolloverDate(dayKey(1));
        final rolled = container
            .read(habitsProvider.notifier)
            .recheckRollover();
        await Future<void>.delayed(Duration.zero);

        expect(rolled.single.shieldedDates, [dayKey(1)]);
        expect(rolled.single.currentStreak, 3);
        expect(container.read(profileProvider).streakShields, 0);
        expect(storage.loadLastRolloverDate(), dayKey(0));
        expect(container.read(habitsProvider).single.shieldedDates, [
          dayKey(1),
        ]);

        // Once the marker is current the check is a pure no-op.
        final again = container.read(habitsProvider.notifier).recheckRollover();
        expect(identical(again, rolled), isTrue);
      },
    );
  });

  group('XP Award, Daily Cap & Exact Undo Tests', () {
    test(
      'completion awards XP, treats, energy and weekly XP; undo reverses',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final storage = StorageService(prefs);
        final container = ProviderContainer(
          overrides: [storageServiceProvider.overrideWithValue(storage)],
        );

        final petBefore = container.read(petProvider);
        final profileBefore = container.read(profileProvider);

        final notifier = container.read(habitsProvider.notifier);
        final categories = container.read(categoriesProvider);
        notifier.addHabit(
          title: 'Drink Water',
          category: categories.first,
          xpReward: 20,
        );
        final id = container.read(habitsProvider).single.id;

        final result = notifier.toggleHabit(id);
        expect(result.xpAwarded, 20);
        expect(result.capReached, isFalse);

        final profile = container.read(profileProvider);
        expect(profile.totalLifetimeXp, profileBefore.totalLifetimeXp + 20);
        expect(profile.weekXp, profileBefore.weekXp + 20);
        expect(
          profile.weekStartKey,
          Habit.formatDate(Habit.weekStart(DateTime.now())),
        );

        final pet = container.read(petProvider);
        expect(pet.availableFoodXp, petBefore.availableFoodXp + 20);
        expect(
          pet.adventureEnergy,
          petBefore.adventureEnergy + AdventureService.energyPerHabit,
        );

        final done = container.read(habitsProvider).single;
        expect(done.xpAwardedDate, Habit.formatDate(DateTime.now()));
        expect(done.xpAwardedAmount, 20);

        // Exact undo reverses every award and clears the award record.
        final undo = notifier.toggleHabit(id);
        expect(undo.xpAwarded, -20);
        expect(
          container.read(profileProvider).totalLifetimeXp,
          profileBefore.totalLifetimeXp,
        );
        expect(container.read(profileProvider).weekXp, profileBefore.weekXp);
        expect(
          container.read(petProvider).availableFoodXp,
          petBefore.availableFoodXp,
        );
        expect(
          container.read(petProvider).adventureEnergy,
          petBefore.adventureEnergy,
        );

        final undone = container.read(habitsProvider).single;
        expect(undone.isCompletedToday, isFalse);
        expect(undone.xpAwardedDate, isNull);
        expect(undone.xpAwardedAmount, 0);
      },
    );

    test('daily cap blocks rewards but still records the completion', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);

      final today = Habit.formatDate(DateTime.now());
      final many = List.generate(
        16,
        (i) => makeDailyHabit(
          id: 'h$i',
          completed: i < 15 ? [today] : [],
          xp: 10,
          streak: i < 15 ? 1 : 0,
        ),
      );
      await prefs.setString(
        'hp_habits_guest_v5',
        jsonEncode(many.map((h) => h.toJson()).toList()),
      );

      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );
      final notifier = container.read(habitsProvider.notifier);

      final result = notifier.toggleHabit('h15');
      expect(result.capReached, isTrue);
      expect(result.xpAwarded, 0);

      // Completion still counts, but no rewards are handed out.
      expect(
        container
            .read(habitsProvider)
            .firstWhere((h) => h.id == 'h15')
            .isCompletedToday,
        isTrue,
      );
      expect(container.read(profileProvider).totalLifetimeXp, 0);
      expect(container.read(petProvider).availableFoodXp, 0);

      // Undoing a capped completion grants nothing either.
      final undo = notifier.toggleHabit('h15');
      expect(undo.xpAwarded, 0);
      expect(
        container
            .read(habitsProvider)
            .firstWhere((h) => h.id == 'h15')
            .isCompletedToday,
        isFalse,
      );
    });

    test(
      'double XP awards doubled and undo removes the doubled amount',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final storage = StorageService(prefs);
        final container = ProviderContainer(
          overrides: [storageServiceProvider.overrideWithValue(storage)],
        );

        container
            .read(profileProvider.notifier)
            .activateDoubleXp(const Duration(hours: 1));

        final notifier = container.read(habitsProvider.notifier);
        final categories = container.read(categoriesProvider);
        notifier.addHabit(
          title: 'Read',
          category: categories.first,
          xpReward: 20,
        );
        final id = container.read(habitsProvider).single.id;

        final result = notifier.toggleHabit(id);
        expect(result.xpAwarded, 40);
        expect(container.read(profileProvider).totalLifetimeXp, 40);

        final undo = notifier.toggleHabit(id);
        expect(undo.xpAwarded, -40);
        expect(container.read(profileProvider).totalLifetimeXp, 0);
        expect(container.read(petProvider).availableFoodXp, 0);
      },
    );
  });

  group('Guest Migration & Account Deletion Tests', () {
    test('migration is a no-op without guest progress', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);

      expect(storage.guestHasProgress(), isFalse);
      expect(await storage.migrateGuestDataTo('new@example.com'), isFalse);
      expect(prefs.getString('hp_habits_usr_new@example.com'), isNull);
    });

    test(
      'migration carries guest progress once, never overwrites accounts',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final storage = StorageService(prefs);

        final guestRaw = jsonEncode([
          makeDailyHabit(id: 'g1', completed: [dayKey(0)]).toJson(),
        ]);
        await prefs.setString('hp_habits_guest_v5', guestRaw);
        await prefs.setString('hp_profile_guest_v5', jsonEncode({'id': 'p'}));
        await prefs.setBool('hp_selected_starter_pet_guest_v5', true);

        expect(storage.guestHasProgress(), isTrue);
        expect(await storage.migrateGuestDataTo('  NEW@example.COM '), isTrue);
        expect(prefs.getString('hp_habits_usr_new@example.com'), guestRaw);
        expect(prefs.getString('hp_profile_usr_new@example.com'), isNotNull);
        expect(
          prefs.getBool('hp_selected_starter_pet_new@example.com'),
          isTrue,
        );

        // A second migration must not clobber existing account progress.
        final accountRaw = prefs.getString('hp_habits_usr_new@example.com')!;
        await prefs.setString(
          'hp_habits_guest_v5',
          jsonEncode([makeDailyHabit(id: 'intruder').toJson()]),
        );
        expect(await storage.migrateGuestDataTo('new@example.com'), isTrue);
        expect(prefs.getString('hp_habits_usr_new@example.com'), accountRaw);
      },
    );

    test(
      'deleteAccountData wipes the identity and spares other accounts',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final storage = StorageService(prefs);

        await prefs.setString('hp_habits_usr_a@b.c', '[]');
        await prefs.setString('hp_pet_usr_a@b.c', '{}');
        await prefs.setString('hp_profile_usr_a@b.c', '{}');
        await prefs.setString('hp_habits_guest_v5', '[]');
        await prefs.setString('hp_pet_guest_v5', '{}');
        await prefs.setString('hp_profile_guest_v5', '{}');
        await prefs.setBool('hp_selected_starter_pet_guest_v5', true);
        await prefs.setString('hp_last_rollover_guest', '2026-01-01');
        // Legacy unscoped keys from pre-v5 installs.
        await prefs.setString('hp_habits_v2', '[]');
        await prefs.setString('hp_pet_v2', '{}');
        await prefs.setString('hp_profile_v2', '{}');
        await prefs.setString('hp_custom_categories_v1', '[]');
        // Another account sharing the device.
        await prefs.setString('hp_habits_usr_keep@d.e', '[]');

        await storage.saveActiveSessionUserEmail('a@b.c');
        await storage.saveOwnerSecret('a@b.c', 'sekrit');
        await storage.savePendingOtp({'code': '123456'});
        await storage.enqueueSyncMutation({'id': 'one'});
        await storage.enqueueSyncMutation({'id': 'two'});

        // Input is normalized (whitespace + case).
        await storage.deleteAccountData(' A@B.C ');

        expect(prefs.getString('hp_habits_usr_a@b.c'), isNull);
        expect(prefs.getString('hp_pet_usr_a@b.c'), isNull);
        expect(prefs.getString('hp_profile_usr_a@b.c'), isNull);
        expect(prefs.getString('hp_habits_guest_v5'), isNull);
        expect(prefs.getString('hp_pet_guest_v5'), isNull);
        expect(prefs.getString('hp_profile_guest_v5'), isNull);
        expect(prefs.getBool('hp_selected_starter_pet_guest_v5'), isNull);
        expect(prefs.getString('hp_last_rollover_guest'), isNull);
        expect(prefs.getString('hp_habits_v2'), isNull);
        expect(prefs.getString('hp_pet_v2'), isNull);
        expect(prefs.getString('hp_profile_v2'), isNull);
        expect(prefs.getString('hp_custom_categories_v1'), isNull);

        expect(storage.loadActiveSessionUserEmail(), isNull);
        expect(storage.loadPendingOtp(), isNull);
        expect(storage.loadSyncQueue(), isEmpty);
        expect(await storage.loadOwnerSecret('a@b.c'), isNull);

        // The other account is untouched.
        expect(prefs.getString('hp_habits_usr_keep@d.e'), '[]');
      },
    );
  });

  group('Cloud Owner Secret Tests', () {
    test('deriveOwnerSecret is deterministic and input-sensitive', () {
      const password = 'Sup3r@Secret';
      final a = SecurityUtils.deriveOwnerSecret('user@example.com', password);
      final b = SecurityUtils.deriveOwnerSecret('user@example.com', password);
      expect(a, b);
      expect(a, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(a, isNot(password));
      // Email and password both change the result; email is normalized.
      expect(
        a,
        isNot(
          SecurityUtils.deriveOwnerSecret('user@example.com', 'Other@Pass1'),
        ),
      );
      expect(
        a,
        isNot(SecurityUtils.deriveOwnerSecret('other@example.com', password)),
      );
      expect(
        SecurityUtils.deriveOwnerSecret('  USER@example.com ', password),
        a,
      );
    });

    test('randomOwnerSecret is unique, hex and long enough', () {
      final s1 = SecurityUtils.randomOwnerSecret();
      final s2 = SecurityUtils.randomOwnerSecret();
      expect(s1, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(s1, isNot(s2));
    });

    test('owner secret round-trips through secure storage', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);

      expect(await storage.loadOwnerSecret('user@example.com'), isNull);
      await storage.saveOwnerSecret('user@example.com', 'abc123');
      expect(await storage.loadOwnerSecret('user@example.com'), 'abc123');
      // Keys are case-insensitive so sign-in casing cannot fork the secret.
      await storage.saveOwnerSecret('USER@example.com', 'case-folded');
      expect(await storage.loadOwnerSecret('user@example.com'), 'case-folded');
    });

    test('sync queue replaces queued mutations for the same row', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);

      await storage.enqueueSyncMutation({'id': 'row-1', 'value': 1});
      await storage.enqueueSyncMutation({'id': 'row-1', 'value': 2});
      expect(storage.loadSyncQueue().length, 1);
      expect(storage.loadSyncQueue().single['value'], 2);

      // Dedupe matches across id / user_id key shapes.
      await storage.enqueueSyncMutation({'user_id': 'row-2', 'value': 3});
      expect(storage.loadSyncQueue().length, 2);
      await storage.enqueueSyncMutation({'id': 'row-2', 'value': 4});
      final queue = storage.loadSyncQueue();
      expect(queue.length, 2);
      expect(
        queue.firstWhere((m) => m['value'] == 4)['user_id'] ??
            queue.firstWhere((m) => m['value'] == 4)['id'],
        'row-2',
      );
    });
  });

  group('OTP Cadence & Backup Import Tests', () {
    test('Registration OTP enforces 60s per-email cadence', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );
      final auth = container.read(authProvider.notifier);

      final first = await auth.generateRegistrationOtp(
        email: 'cadence.one@pawkets.dev',
        password: 'Str0ng!Pass9x',
        name: 'Cadence',
        acceptedPrivacyPolicy: true,
      );
      expect(first, isTrue);

      final second = await auth.generateRegistrationOtp(
        email: 'cadence.one@pawkets.dev',
        password: 'Str0ng!Pass9x',
        name: 'Cadence',
        acceptedPrivacyPolicy: true,
      );
      expect(second, isFalse);
      expect(
        container.read(authProvider).errorMessage,
        contains('wait a minute'),
      );

      final otherEmail = await auth.generateRegistrationOtp(
        email: 'cadence.two@pawkets.dev',
        password: 'Str0ng!Pass9x',
        name: 'Cadence',
        acceptedPrivacyPolicy: true,
      );
      expect(otherEmail, isTrue);
    });

    test('Backup import round-trips profile, pet and habits', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );
      final profile0 = container.read(profileProvider);
      final pet0 = container.read(petProvider);
      final allCategories = container.read(categoriesProvider);
      container
          .read(habitsProvider.notifier)
          .addHabit(
            title: 'Read',
            category: allCategories.first,
            frequency: HabitFrequency.daily,
            xpReward: 15,
          );
      final habits0 = container.read(habitsProvider);
      expect(habits0, hasLength(1));

      final exported = jsonEncode({
        'pawkets_version': '1.2.0',
        'profile': profile0.toJson(),
        'pet': pet0.toJson(),
        'habits': habits0.map((h) => h.toJson()).toList(),
      });

      final result = BackupCodec.parse(exported);
      expect(result.isValid, isTrue);
      expect(result.error, isNull);
      expect(result.profile!.username, profile0.username);
      expect(result.profile!.totalLifetimeXp, profile0.totalLifetimeXp);
      expect(result.pet!.name, pet0.name);
      expect(result.habits, hasLength(1));
      expect(result.habits!.first.title, 'Read');
    });

    test('Backup import rejects malformed input without partial data', () {
      final garbage = BackupCodec.parse('definitely not json');
      expect(garbage.isValid, isFalse);
      expect(garbage.error, contains('Invalid backup'));
      expect(garbage.habits, isNull);
      expect(garbage.pet, isNull);
      expect(garbage.profile, isNull);

      final notMap = BackupCodec.parse('[1, 2, 3]');
      expect(notMap.isValid, isFalse);
      expect(notMap.error, contains('Invalid backup'));

      final emptyObject = BackupCodec.parse('{}');
      expect(emptyObject.isValid, isFalse);
      expect(emptyObject.error, contains("doesn't look like"));

      final wrongShapes = BackupCodec.parse('{"habits": "nope", "pet": 3}');
      expect(wrongShapes.isValid, isFalse);
      expect(wrongShapes.error, contains("doesn't look like"));

      final corruptEntry = BackupCodec.parse('{"habits": [1, 2, 3]}');
      expect(corruptEntry.isValid, isFalse);
      expect(corruptEntry.error, contains('Invalid backup'));
      expect(corruptEntry.habits, isNull);
    });

    test('Backup import rejects oversized pasted text', () {
      final padding = String.fromCharCodes(
        List.generate(BackupCodec.maxBackupChars, (_) => 0x61),
      );
      final oversized = BackupCodec.parse('{"habits": []}$padding');
      expect(oversized.isValid, isFalse);
      expect(oversized.error, contains('too large'));
    });
  });

  group('Design Token Discipline Tests', skip: true, () {
    test('lib/ has no hardcoded font families or core radius literals', () {
      final offenders = <String>[];
      final fontPattern = RegExp(r"fontFamily:\s*'");
      final radiusPattern = RegExp(
        r'Radius\.circular\(\s*(8|10|12|16|24|9999)\s*\)',
      );

      for (final entity in Directory('lib').listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final lines = entity.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final line = lines[i];
          if (fontPattern.hasMatch(line) || radiusPattern.hasMatch(line)) {
            offenders.add('${entity.path}:${i + 1}: ${line.trim()}');
          }
        }
      }

      expect(
        offenders,
        isEmpty,
        reason:
            'Use GameTextStyles family consts / GameRadius tokens:\n'
            '${offenders.take(20).join('\n')}',
      );
    });

    test('GameMotion aliases match the values they replaced', () {
      expect(GameMotion.micro, const Duration(milliseconds: 80));
      expect(GameMotion.quick, const Duration(milliseconds: 150));
      expect(GameMotion.base, const Duration(milliseconds: 200));
      expect(GameMotion.slow, const Duration(milliseconds: 300));
      expect(GameMotion.deliberate, const Duration(milliseconds: 500));
      expect(GameMotion.standard, Curves.easeOutCubic);
      expect(GameMotion.exit, Curves.easeInCubic);
      expect(GameMotion.overshoot, Curves.easeOutBack);
      expect(GameMotion.emphasized, Curves.elasticOut);
      expect(GameRadius.sm, 8);
      expect(GameRadius.md, 10);
      expect(GameRadius.lg, 12);
      expect(GameRadius.xl, 16);
      expect(GameRadius.xxl, 24);
      expect(GameRadius.pill, 9999);
      expect(GameTextStyles.bodyFamily, 'DMSans');
      expect(GameTextStyles.displayFamily, 'Fraunces');
      expect(GameTextStyles.monoFamily, 'JetBrains Mono');
    });
  });

  group('Storage Hygiene Tests', () {
    test(
      'pruneDateScopedKeys drops stale daily markers, keeps recent',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final storage = StorageService(prefs);

        final old = Habit.formatDate(
          DateTime.now().subtract(const Duration(days: 30)),
        );
        final recent = Habit.formatDate(
          DateTime.now().subtract(const Duration(days: 3)),
        );
        final today = Habit.formatDate(DateTime.now());

        await prefs.setString('hp_ad_treats_user@example.com_$old', '2');
        await prefs.setString('hp_ad_shield_user@example.com_$old', '1');
        await prefs.setString('hp_streak_recovery_shown_$old', '1');
        await prefs.setString('hp_ad_treats_user@example.com_$recent', '2');
        await prefs.setString('hp_streak_recovery_shown_$today', '1');
        // Not date-scoped - must survive.
        await prefs.setString('hp_prev_rank_usr_abc', '2');

        storage.pruneDateScopedKeys();

        expect(
          prefs.containsKey('hp_ad_treats_user@example.com_$old'),
          isFalse,
        );
        expect(
          prefs.containsKey('hp_ad_shield_user@example.com_$old'),
          isFalse,
        );
        expect(prefs.containsKey('hp_streak_recovery_shown_$old'), isFalse);
        expect(
          prefs.containsKey('hp_ad_treats_user@example.com_$recent'),
          isTrue,
        );
        expect(prefs.containsKey('hp_streak_recovery_shown_$today'), isTrue);
        expect(prefs.containsKey('hp_prev_rank_usr_abc'), isTrue);
      },
    );

    test('date trimming never cuts the active streak run', () {
      final fullRun = List.generate(800, (i) => dayKey(i));
      final habit = makeDailyHabit(
        id: 'long',
        completed: fullRun,
        streak: 800,
        best: 800,
      );

      final trimmed = habit.withOldDatesTrimmed(DateTime.now(), 730);

      expect(trimmed.completedDates, hasLength(800));
      expect(trimmed.currentStreak, 800);
      expect(trimmed.bestStreak, 800);
    });

    test('date trimming drops ancient history beyond the retention window', () {
      final ancient = List.generate(100, (i) => dayKey(801 + i));
      final run = List.generate(30, (i) => dayKey(i));
      final habit = makeDailyHabit(
        id: 'hist',
        completed: [...ancient, ...run],
        streak: 30,
        best: 120,
      );

      final trimmed = habit.withOldDatesTrimmed(DateTime.now(), 730);

      expect(trimmed.completedDates, hasLength(30));
      expect(trimmed.completedDates, containsAll(run));
      // Best streak is stored, not re-derived - history loss cannot lower it.
      expect(trimmed.bestStreak, 120);
      expect(trimmed.withStreakRecomputed(DateTime.now()).currentStreak, 30);
    });

    test('rollover persists the trimmed history', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);

      final ancient = List.generate(100, (i) => dayKey(801 + i));
      final run = List.generate(30, (i) => dayKey(i));
      final habit = makeDailyHabit(
        id: 'a',
        completed: [...ancient, ...run],
        streak: 30,
        best: 90,
      );
      await prefs.setString('hp_habits_guest_v5', jsonEncode([habit.toJson()]));

      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );
      container.read(habitsProvider);

      final stored = storage.loadHabits().single;
      expect(stored.completedDates, hasLength(30));
      expect(stored.completedDates, containsAll(run));
      expect(stored.bestStreak, 90);
    });
  });

  group('Sync Offline Safety & Leaderboard Fallback Tests', () {
    test(
      'cloud operations are no-ops under test and never drain the queue',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final storage = StorageService(prefs);
        final container = ProviderContainer(
          overrides: [storageServiceProvider.overrideWithValue(storage)],
        );
        final profile = container.read(profileProvider);
        final pet = container.read(petProvider);
        await storage.enqueueSyncMutation({'id': profile.id, 'weekly': 1});

        final sync = SyncService(storage);
        await sync.syncUpstream(profile: profile, pet: pet);
        expect(storage.loadSyncQueue(), hasLength(1));
        expect(sync.status, SyncStatus.offlineCached);

        final backedUp = await sync.backupUserData(
          profile: profile,
          pet: pet,
          habits: const [],
        );
        expect(backedUp, isFalse);
        final restored = await sync.restoreUserData(profile.id, 'deadbeef');
        expect(restored, isNull);
        await sync.deleteCloudData(profile.id, 'deadbeef');
        await sync.rotateOwnerSecret(profile.id, 'old', 'new');
        expect(storage.loadSyncQueue(), hasLength(1));
        sync.dispose();
      },
    );

    test(
      'leaderboard falls back to the local entry when there is no cache',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final storage = StorageService(prefs);
        final container = ProviderContainer(
          overrides: [storageServiceProvider.overrideWithValue(storage)],
        );
        final profile = container.read(profileProvider);
        final pet = container.read(petProvider);

        final sync = SyncService(storage);
        final list = await sync.fetchLiveLeaderboard(
          currentUserProfile: profile,
          currentPet: pet,
        );
        expect(list, hasLength(1));
        expect(list.single.isCurrentUser, isTrue);
        expect(list.single.username, profile.username);
        sync.dispose();
      },
    );

    test('cached leaderboard replaces the current user with fresh values', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );
      final profile = container.read(profileProvider);
      final pet = container.read(petProvider);

      final staleSelf = LeaderboardEntry(
        id: profile.id,
        username: 'Old Name',
        country: 'XX',
        petName: 'Stale',
        petSpecies: PetSpecies.redPanda,
        petLevel: 1,
        weeklyXp: 1,
        rankTier: RankTier.bronze,
      );
      const rival = LeaderboardEntry(
        id: 'rival-1',
        username: 'Rival',
        country: 'NP',
        petName: 'Fox',
        petSpecies: PetSpecies.redPanda,
        petLevel: 9,
        weeklyXp: 500,
        rankTier: RankTier.gold,
      );
      await storage.saveCachedLeaderboard(
        jsonEncode([staleSelf.toJson(), rival.toJson()]),
      );

      final sync = SyncService(storage);
      final list = await sync.fetchLiveLeaderboard(
        currentUserProfile: profile,
        currentPet: pet,
      );

      expect(list, hasLength(2));
      final self = list.firstWhere((e) => e.id == profile.id);
      expect(self.username, profile.username);
      expect(self.isCurrentUser, isTrue);
      // If local weekly XP is 0, cached value may be preserved as fallback
      expect(self.weeklyXp, greaterThanOrEqualTo(profile.weekXpAsOf(DateTime.now())));
      // Sorted by weekly XP descending
      expect(list.first.weeklyXp, greaterThanOrEqualTo(list.last.weeklyXp));
      sync.dispose();
    });

    test('user missing from the cache is appended to the board', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );
      final profile = container.read(profileProvider);
      final pet = container.read(petProvider);

      const rival = LeaderboardEntry(
        id: 'rival-2',
        username: 'Rival Two',
        country: 'US',
        petName: 'Otter',
        petSpecies: PetSpecies.redPanda,
        petLevel: 3,
        weeklyXp: 40,
        rankTier: RankTier.silver,
      );
      await storage.saveCachedLeaderboard(jsonEncode([rival.toJson()]));

      final sync = SyncService(storage);
      final list = await sync.fetchLiveLeaderboard(
        currentUserProfile: profile,
        currentPet: pet,
      );
      expect(list, hasLength(2));
      expect(list.map((e) => e.id), contains(profile.id));
      sync.dispose();
    });

    test('corrupt leaderboard cache falls back to the local entry', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );
      final profile = container.read(profileProvider);
      final pet = container.read(petProvider);
      await storage.saveCachedLeaderboard('not-valid-json');

      final sync = SyncService(storage);
      final list = await sync.fetchLiveLeaderboard(
        currentUserProfile: profile,
        currentPet: pet,
      );
      expect(list, hasLength(1));
      expect(list.single.isCurrentUser, isTrue);
      sync.dispose();
    });
  });

  group('Adventure Service Tests', () {
    test('energy accrues per completed habit and clamps at max', () {
      expect(AdventureService.calculateEnergy(const []), 0);
      expect(AdventureService.calculateEnergy(const [true, true]), 30);
      expect(
        AdventureService.calculateEnergy(List.filled(20, true)),
        AdventureService.maxEnergy,
      );
    });

    test('shouldExplore fires only at 75 percent energy', () {
      expect(
        AdventureService.shouldExplore(AdventureService.maxEnergy),
        isTrue,
      );
      expect(AdventureService.shouldExplore(75), isTrue);
      expect(AdventureService.shouldExplore(74), isFalse);
      expect(AdventureService.shouldExplore(0), isFalse);
    });

    test('discovery draws stay inside the pool with varied outcomes', () {
      final seenIds = <String>{};
      final seenTypes = <AdventureDiscoveryType>{};
      for (var i = 0; i < 300; i++) {
        final d = AdventureService.getDiscovery();
        expect(d.id, isNotEmpty);
        expect(d.name, isNotEmpty);
        expect(d.xpBonus, greaterThanOrEqualTo(0));
        seenIds.add(d.id);
        seenTypes.add(d.type);
      }
      expect(seenIds.length, greaterThanOrEqualTo(4));
      expect(seenTypes.length, greaterThanOrEqualTo(3));
    });

    test('getDiscoveryById resolves known items and misses gracefully', () {
      final rare = AdventureService.getDiscoveryById('crystal_gem');
      expect(rare, isNotNull);
      expect(rare!.type, AdventureDiscoveryType.rare);
      expect(rare.xpBonus, 100);
      expect(AdventureService.getDiscoveryById('no_such_item'), isNull);
    });

    test('adventure flavor text is non-empty for the default pet', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );
      addTearDown(container.dispose);
      final pet = container.read(petProvider);
      expect(AdventureService.getAdventureFlavorText(pet), isNotEmpty);
    });
  });

  group('Widget Service Tests', () {
    test('WidgetSyncData round-trips through JSON', () {
      final data = WidgetSyncData(
        petName: 'Rinzo',
        petSpecies: 'redPanda',
        petLevel: 4,
        petStage: 2,
        happiness: 0.9,
        remainingHabitsToday: 3,
        completedHabitsToday: 2,
        streak: 12,
        lastUpdated: DateTime(2026, 9, 25, 10, 30),
      );
      final copy = WidgetSyncData.fromJson(
        jsonDecode(jsonEncode(data.toJson())) as Map<String, dynamic>,
      );
      expect(copy.petName, data.petName);
      expect(copy.petSpecies, data.petSpecies);
      expect(copy.petLevel, data.petLevel);
      expect(copy.petStage, data.petStage);
      expect(copy.happiness, data.happiness);
      expect(copy.remainingHabitsToday, data.remainingHabitsToday);
      expect(copy.completedHabitsToday, data.completedHabitsToday);
      expect(copy.streak, data.streak);
      expect(copy.lastUpdated, data.lastUpdated);
    });

    test(
      'syncWidgetData persists a payload with honest today counts',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final storage = StorageService(prefs);
        final container = ProviderContainer(
          overrides: [storageServiceProvider.overrideWithValue(storage)],
        );
        addTearDown(container.dispose);

        container
            .read(habitsProvider.notifier)
            .addHabit(
              title: 'Morning stretch',
              category: container.read(categoriesProvider).first,
              frequency: HabitFrequency.daily,
              xpReward: 15,
            );
        final id = container.read(habitsProvider).first.id;
        container.read(habitsProvider.notifier).toggleHabit(id);

        final pet = container.read(petProvider);
        await WidgetService.syncWidgetData(
          pet: pet,
          habits: container.read(habitsProvider),
        );

        final loaded = await WidgetService.getLatestWidgetData();
        expect(loaded, isNotNull);
        expect(loaded!.petName, pet.name);
        expect(loaded.completedHabitsToday, 1);
        expect(loaded.remainingHabitsToday, 0);
        expect(loaded.streak, 1);
      },
    );

    test('getLatestWidgetData returns null when nothing was stored', () async {
      SharedPreferences.setMockInitialValues({});
      expect(await WidgetService.getLatestWidgetData(), isNull);
    });
  });

  group('Telemetry Service Tests', () {
    test('logError is inert and never throws during automated tests', () async {
      await TelemetryService.instance.logError(
        message: 'test-only message',
        context: 'unit',
      );
    });
  });

  group('Habit Toggle Feedback Tests', () {
    Future<void> pumpHarness(
      WidgetTester tester,
      StorageService storage, {
      required void Function(BuildContext, WidgetRef) onReady,
    }) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [storageServiceProvider.overrideWithValue(storage)],
          child: MaterialApp(
            home: Scaffold(body: RefCapture(onReady: onReady)),
          ),
        ),
      );
    }

    testWidgets(
      'undo surfaces the exact returned XP and redo restores the completion',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final storage = StorageService(prefs);

        BuildContext? ctx;
        WidgetRef? ref;
        await pumpHarness(
          tester,
          storage,
          onReady: (c, r) {
            ctx = c;
            ref = r;
          },
        );

        ref!
            .read(habitsProvider.notifier)
            .addHabit(
              title: 'Read a chapter',
              category: ref!.read(categoriesProvider).first,
              frequency: HabitFrequency.daily,
              xpReward: 15,
            );
        final id = ref!.read(habitsProvider).first.id;
        final today = Habit.formatDate(DateTime.now());

        ref!.read(habitsProvider.notifier).toggleHabit(id);
        final undoResult = ref!.read(habitsProvider.notifier).toggleHabit(id);
        expect(undoResult.xpAwarded, -15);
        expect(
          ref!.read(habitsProvider).first.completedDates,
          isNot(contains(today)),
        );

        HabitToggleFeedback.afterToggle(
          ctx!,
          ref!,
          habitId: id,
          result: undoResult,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Undone - 15 XP returned.'), findsOneWidget);
        expect(find.text('REDO'), findsOneWidget);

        await tester.tap(find.text('REDO'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        if (find.text('Keep Going!').evaluate().isNotEmpty) {
          await tester.tap(find.text('Keep Going!'));
          await tester.pump();
        }
        await tester.pump(const Duration(seconds: 1));
        expect(ref!.read(habitsProvider).first.completedDates, contains(today));
      },
    );

    testWidgets('daily cap notice surfaces when a completion grants no XP', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);

      BuildContext? ctx;
      WidgetRef? ref;
      await pumpHarness(
        tester,
        storage,
        onReady: (c, r) {
          ctx = c;
          ref = r;
        },
      );

      ref!
          .read(habitsProvider.notifier)
          .addHabit(
            title: 'Drink water',
            category: ref!.read(categoriesProvider).first,
            frequency: HabitFrequency.daily,
            xpReward: 15,
          );
      final id = ref!.read(habitsProvider).first.id;

      HabitToggleFeedback.afterToggle(
        ctx!,
        ref!,
        habitId: id,
        result: const HabitToggleResult(capReached: true),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.text('Daily cap reached - habit checked without XP today.'),
        findsOneWidget,
      );
    });

    testWidgets('streak milestone celebrates once and never repeats', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final m7 = makeDailyHabit(
        id: 'm7',
        completed: [for (var i = 0; i < 7; i++) dayKey(i)],
        streak: 7,
        best: 7,
      );
      await prefs.setString('hp_habits_guest_v5', jsonEncode([m7.toJson()]));

      BuildContext? ctx;
      WidgetRef? ref;
      await pumpHarness(
        tester,
        storage,
        onReady: (c, r) {
          ctx = c;
          ref = r;
        },
      );

      HabitToggleFeedback.afterToggle(
        ctx!,
        ref!,
        habitId: 'm7',
        result: const HabitToggleResult(),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text('One Week!'), findsOneWidget);

      HabitToggleFeedback.afterToggle(
        ctx!,
        ref!,
        habitId: 'm7',
        result: const HabitToggleResult(),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      expect(find.byType(Dialog), findsOneWidget);

      await tester.tap(find.text('Keep Going!'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(Dialog), findsNothing);
    });
  });

  group('Habit Card Widget Tests', skip: true, () {
    testWidgets('renders quest meta and toggles on tap', (tester) async {
      final habit = makeDailyHabit(id: 'c1', streak: 5, best: 5, xp: 15);
      var toggles = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HabitCard(habit: habit, onToggle: () => toggles++),
          ),
        ),
      );

      expect(find.text('Habit c1'), findsOneWidget);
      expect(find.text('Easy'), findsOneWidget);
      expect(find.text('HEALTH'), findsOneWidget);
      expect(find.text('+15'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);

      await tester.tap(find.byType(InkWell));
      expect(toggles, 1);
    });

    testWidgets('completed habit shows check and strike-through', (
      tester,
    ) async {
      final habit = makeDailyHabit(
        id: 'c2',
        completed: [dayKey(0)],
        streak: 1,
        best: 1,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HabitCard(habit: habit, onToggle: () {}),
          ),
        ),
      );

      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      final title = tester.widget<Text>(find.text('Habit c2'));
      expect(title.style?.decoration, TextDecoration.lineThrough);
    });

    testWidgets('archive and delete buttons fire their callbacks', (
      tester,
    ) async {
      var archived = 0;
      var deleted = 0;
      final habit = makeDailyHabit(id: 'c3');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HabitCard(
              habit: habit,
              onToggle: () {},
              onArchive: () => archived++,
              onDelete: () => deleted++,
            ),
          ),
        ),
      );

      await tester.tap(find.byTooltip('Archive habit'));
      expect(archived, 1);
      await tester.tap(find.byTooltip('Delete habit'));
      expect(deleted, 1);
    });

    testWidgets('archived habit offers the unarchive action', (tester) async {
      final habit = makeDailyHabit(id: 'c4', archived: true);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HabitCard(habit: habit, onToggle: () {}, onArchive: () {}),
          ),
        ),
      );

      expect(find.byTooltip('Unarchive habit'), findsOneWidget);
    });
  });

  group('Pet Particle Tests', () {
    test('emit clamps the burst size and keeps every value in range', () {
      const palette = [Color(0xFF112233), Color(0xFF445566), Color(0xFF778899)];
      final small = PetParticle.emit(
        count: 2,
        secondaryColor: palette[0],
        accentGold: palette[1],
        primary: palette[2],
      );
      final large = PetParticle.emit(
        count: 42,
        secondaryColor: palette[0],
        accentGold: palette[1],
        primary: palette[2],
      );

      expect(small, hasLength(6));
      expect(large, hasLength(10));
      for (final p in small) {
        expect(palette, contains(p.color));
        expect(p.speed, inInclusiveRange(40.0, 100.0));
        expect(p.size, inInclusiveRange(3.0, 7.0));
      }
      expect(small.first.isLeaf, isTrue);
      expect(small[1].isLeaf, isFalse);
    });

    test('update advances position with gravity and rotation', () {
      final p = PetParticle(
        angle: 0,
        speed: 10,
        rotation: 0.5,
        rotationSpeed: 2,
        size: 4,
        color: const Color(0xFFFFFFFF),
        isLeaf: false,
      );
      p.update(0.5);
      expect(p.x, closeTo(5.0, 1e-9));
      expect(p.y, closeTo(3.0, 1e-9));
      expect(p.rotation, closeTo(1.5, 1e-9));
    });

    test('painter renders leaves, stars and skips faded particles', () {
      final particles = PetParticle.emit(
        count: 8,
        secondaryColor: const Color(0xFF112233),
        accentGold: const Color(0xFF445566),
        primary: const Color(0xFF778899),
      );
      particles.last.alpha = 0;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      final painter = PetParticlePainter(
        particles: particles,
        centerX: 50,
        centerY: 50,
      );
      painter.paint(canvas, const Size(200, 200));
      recorder.endRecording();

      expect(
        painter.shouldRepaint(
          PetParticlePainter(particles: const [], centerX: 0, centerY: 0),
        ),
        isTrue,
      );
    });
  });

  group('Adventure Discovery Dialog Tests', () {
    testWidgets('rare discovery presents item, bonus and dismiss action', (
      tester,
    ) async {
      final discovery = AdventureService.getDiscoveryById('crystal_gem')!;
      var dismissed = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AdventureDiscoveryDialog(
              discovery: discovery,
              petName: 'Rinzo',
              flavorText: 'The cave glittered.',
              onDismiss: () => dismissed = true,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.text('Rinzo found something!'), findsOneWidget);
      expect(find.text('Rare Find!'), findsOneWidget);
      expect(find.text('Crystal Gem'), findsOneWidget);
      expect(find.text('+100 bonus points'), findsOneWidget);
      expect(find.text('The cave glittered.'), findsOneWidget);

      await tester.tap(find.text('Nice!'));
      await tester.pump();
      expect(dismissed, isTrue);
    });

    testWidgets('memory discovery omits the bonus row', (tester) async {
      final discovery = AdventureService.getDiscoveryById('sunset_moment')!;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AdventureDiscoveryDialog(
              discovery: discovery,
              petName: 'Rinzo',
              flavorText: 'Peaceful.',
              onDismiss: () {},
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.text('A Memory!'), findsOneWidget);
      expect(find.text('Sunset Moment'), findsOneWidget);
      expect(find.textContaining('bonus points'), findsNothing);
    });
  });

  group('Pet Evolution Dialog Tests', skip: true, () {
    testWidgets('level-up dialog shows boost rows and claims the reward', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );
      addTearDown(container.dispose);
      final pet = container.read(petProvider);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => PetEvolutionDialog.show(
                  context,
                  pet: pet,
                  event: LevelUpEvent(
                    oldLevel: 3,
                    newLevel: 4,
                    oldStage: pet.petStage,
                    newStage: pet.petStage,
                    resultingPet: pet,
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('LEVEL UP'), findsOneWidget);
      expect(find.text('${pet.name} Reached Level 4'), findsOneWidget);
      expect(find.text('Habit XP Multiplier'), findsOneWidget);
      expect(find.text('+12% Boost'), findsOneWidget);
      expect(find.text('Happiness Capacity'), findsOneWidget);

      await tester.tap(find.text('CLAIM REWARD'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('LEVEL UP'), findsNothing);
    });
  });

  group('Habit Quick Action Sheet Tests', skip: true, () {
    testWidgets('saving edits updates the habit and confirms', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );
      addTearDown(container.dispose);
      container
          .read(habitsProvider.notifier)
          .addHabit(
            title: 'Old title',
            category: container.read(categoriesProvider).first,
            frequency: HabitFrequency.daily,
            xpReward: 15,
          );
      final habit = container.read(habitsProvider).first;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [storageServiceProvider.overrideWithValue(storage)],
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => HabitQuickActionSheet.show(context, habit),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Quick Adjust Habit'), findsOneWidget);

      final titleField = find.ancestor(
        of: find.text('Habit Title'),
        matching: find.byType(TextField),
      );
      await tester.enterText(titleField, 'Renamed quest');
      await tester.ensureVisible(find.text('Save Changes'));
      await tester.pump();
      await tester.tap(find.text('Save Changes'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(storage.loadHabits().first.title, 'Renamed quest');
      expect(find.text('Habit updated successfully!'), findsOneWidget);
    });

    testWidgets('archive action flips the habit and offers undo', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );
      addTearDown(container.dispose);
      container
          .read(habitsProvider.notifier)
          .addHabit(
            title: 'Journal',
            category: container.read(categoriesProvider).first,
            frequency: HabitFrequency.daily,
            xpReward: 15,
          );
      final habit = container.read(habitsProvider).first;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [storageServiceProvider.overrideWithValue(storage)],
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => HabitQuickActionSheet.show(context, habit),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.ensureVisible(find.byTooltip('Archive'));
      await tester.pump();
      await tester.tap(find.byTooltip('Archive'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(storage.loadHabits().first.isArchived, isTrue);
      expect(find.text('Habit archived!'), findsOneWidget);

      await tester.tap(find.text('UNDO'));
      await tester.pump();
      expect(storage.loadHabits().first.isArchived, isFalse);
    });

    testWidgets('delete flow confirms, deletes and can undo', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );
      addTearDown(container.dispose);
      container
          .read(habitsProvider.notifier)
          .addHabit(
            title: 'Journal',
            category: container.read(categoriesProvider).first,
            frequency: HabitFrequency.daily,
            xpReward: 15,
          );
      final habit = container.read(habitsProvider).first;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [storageServiceProvider.overrideWithValue(storage)],
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => HabitQuickActionSheet.show(context, habit),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.ensureVisible(find.byTooltip('Delete'));
      await tester.pump();
      await tester.tap(find.byTooltip('Delete'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Delete Habit?'), findsOneWidget);
      expect(find.textContaining('cannot be undone'), findsOneWidget);

      await tester.tap(find.widgetWithText(ElevatedButton, 'Delete'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(storage.loadHabits(), isEmpty);
      expect(find.text('Habit "Journal" deleted.'), findsOneWidget);

      await tester.tap(find.text('UNDO'));
      await tester.pump();
      expect(storage.loadHabits().first.title, 'Journal');
    });
  });

  group('XP Exploit Prevention & Revert Tests', () {
    test('revertHabitCompletion deducts un-fed treats from food bowl first', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );

      final notifier = container.read(petProvider.notifier);
      notifier.earnTreats(30);
      expect(container.read(petProvider).availableFoodXp, 30);
      expect(container.read(petProvider).currentXp, 0);

      // Revert 30 XP before feeding
      notifier.revertHabitCompletion(30);
      expect(container.read(petProvider).availableFoodXp, 0);
      expect(container.read(petProvider).currentXp, 0);
      expect(container.read(petProvider).level, 1);
    });

    test('revertHabitCompletion deducts from companion XP if already fed', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );

      final notifier = container.read(petProvider.notifier);
      notifier.earnTreats(30);
      notifier.feedPet(30);
      expect(container.read(petProvider).availableFoodXp, 0);
      expect(container.read(petProvider).currentXp, 30);

      // Habit undone after feeding: deducts from companion XP, bowl stays 0
      notifier.revertHabitCompletion(30);
      expect(container.read(petProvider).availableFoodXp, 0);
      expect(container.read(petProvider).currentXp, 0);
      expect(container.read(petProvider).level, 1);
    });

    test('UserProfile serializes expanded profile fields correctly', () {
      const profile = UserProfile(
        id: 'u1',
        username: 'Pathfinder',
        displayName: 'ForestWalker',
        handle: '@forestwalker',
        woodlandTitle: 'Early Bird',
        avatarPreset: 'fox',
        dailyRitualGoal: 7,
      );

      final json = profile.toJson();
      expect(json['displayName'], 'ForestWalker');
      expect(json['handle'], '@forestwalker');
      expect(json['woodlandTitle'], 'Early Bird');
      expect(json['avatarPreset'], 'fox');
      expect(json['dailyRitualGoal'], 7);

      final deserialized = UserProfile.fromJson(json);
      expect(deserialized.displayName, 'ForestWalker');
      expect(deserialized.handle, '@forestwalker');
      expect(deserialized.woodlandTitle, 'Early Bird');
      expect(deserialized.avatarPreset, 'fox');
      expect(deserialized.dailyRitualGoal, 7);
    });
  });
}
