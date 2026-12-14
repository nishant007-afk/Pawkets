import 'dart:convert';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/game_theme.dart';
import 'core/constants/game_constants.dart';
import 'services/storage_service.dart';
import 'services/feedback_service.dart';
import 'services/ad_service.dart';
import 'services/notification_service.dart';
import 'services/cloud_messaging_service.dart';
import 'services/adventure_service.dart';
import 'models/habit.dart';
import 'models/pet.dart';
import 'models/leaderboard_entry.dart';
import 'providers/app_providers.dart';
import 'ui/screens/splash_screen.dart';
import 'ui/screens/onboarding_flow.dart';
import 'ui/screens/auth_page.dart';
import 'ui/screens/main_navigation_screen.dart';
import 'ui/screens/pet_garden_screen.dart';
import 'ui/screens/create_habit_page.dart';
import 'ui/screens/account_details_screen.dart';
import 'ui/screens/contact_page.dart';
import 'ui/screens/privacy_policy_page.dart';
import 'ui/screens/terms_of_service_page.dart';
import 'ui/screens/settings_screen.dart';
import 'ui/dialogs/adventure_discovery_dialog.dart';
import 'ui/dialogs/milestone_celebration.dart';
import 'ui/widgets/pet_evolution_dialog.dart';
import 'ui/widgets/rewarded_ad_dialog.dart';
import 'ui/widgets/habit_quick_action_sheet.dart';

/// Global navigator key for notification action navigation.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('Flutter Error: ${details.exceptionAsString()}');
  };

  late final StorageService storageService;
  try {
    storageService = await StorageService.initialize();
  } catch (e, st) {
    debugPrint('Storage initialization fallback: $e\n$st');
    final prefs = await SharedPreferences.getInstance();
    storageService = StorageService(prefs);
  }

  // Note: StorageService.initialize() already hydrates from encrypted
  // storage; awaiting it a second time here only delayed first frame.

  // Only seed demo data for the screenshot runner in debug builds when
  // launched with a ?page= preview parameter.
  final launchUri = Uri.base;
  final hasPreviewPage =
      kDebugMode &&
      ((launchUri.queryParameters['page']?.isNotEmpty ?? false) ||
          launchUri.fragment.replaceFirst('/', '').isNotEmpty);
  if (hasPreviewPage) {
    await _seedDemoData(storageService);
  }

  FeedbackService.isHapticsEnabled = storageService.loadHapticFeedback();
  FeedbackService.isAudioEnabled = storageService.loadSoundFx();

  // Initialize ad service in background (non-blocking)
  AdService.initialize().catchError((e) => debugPrint('Ad init error: $e'));

  // Initialize notifications in background (non-blocking)
  NotificationService.initialize()
      .then(
        (_) => NotificationService.refreshDailyReminder(
          remindersEnabled: storageService.loadDailyReminders(),
          reminderTime: storageService.loadDailyReminderTime(),
          habits: storageService.loadHabits(),
        ),
      )
      .catchError((e) => debugPrint('Notification init error: $e'));

  // Initialize Firebase Cloud Messaging for global broadcast and personal user push notifications
  CloudMessagingService.initialize()
      .then((_) async {
        final profile = storageService.loadProfile();
        await CloudMessagingService.registerUserTopic(
          username: profile.username,
          userId: profile.id,
        );
      })
      .catchError((e) => debugPrint('FCM init error: $e'));

  runApp(
    ProviderScope(
      overrides: [storageServiceProvider.overrideWithValue(storageService)],
      child: PawketsApp(navigatorKey: appNavigatorKey),
    ),
  );
}

Future<void> _seedDemoData(StorageService storage) async {
  final habits = storage.loadHabits();
  if (habits.isEmpty) {
    final now = DateTime.now();
    final today = Habit.formatDate(now);
    final yesterday = Habit.formatDate(now.subtract(const Duration(days: 1)));
    final dayBefore = Habit.formatDate(now.subtract(const Duration(days: 2)));

    final sampleHabits = [
      Habit(
        id: 'seed_water',
        title: 'Drink 500ml water',
        description: 'Morning hydration before caffeine',
        category: const CategoryItem(
          id: 'health',
          name: 'Health',
          color: Color(0xFF2D6A4F),
        ),
        frequency: HabitFrequency.daily,
        timeOfDay: HabitTimeOfDay.morning,
        xpReward: 15,
        currentStreak: 5,
        bestStreak: 12,
        completedDates: [today, yesterday, dayBefore],
        createdAt: now.subtract(const Duration(days: 10)),
      ),
      Habit(
        id: 'seed_walk',
        title: '15-minute nature walk',
        description: 'Brisk walk around the neighborhood',
        category: const CategoryItem(
          id: 'fitness',
          name: 'Fitness',
          color: Color(0xFFEF4444),
        ),
        frequency: HabitFrequency.daily,
        timeOfDay: HabitTimeOfDay.afternoon,
        xpReward: 20,
        currentStreak: 3,
        bestStreak: 8,
        completedDates: [today, yesterday],
        createdAt: now.subtract(const Duration(days: 6)),
      ),
      Habit(
        id: 'seed_read',
        title: 'Read 10 pages of a book',
        description: 'Mindful reading session',
        category: const CategoryItem(
          id: 'focus',
          name: 'Focus',
          color: Color(0xFF6366F1),
        ),
        frequency: HabitFrequency.daily,
        timeOfDay: HabitTimeOfDay.evening,
        xpReward: 25,
        currentStreak: 7,
        bestStreak: 14,
        completedDates: [yesterday],
        createdAt: now.subtract(const Duration(days: 14)),
      ),
      Habit(
        id: 'seed_meditate',
        title: '5 minutes mindful breathing',
        description: 'Clear mind and center thoughts',
        category: const CategoryItem(
          id: 'mind',
          name: 'Mind',
          color: Color(0xFF8B5CF6),
        ),
        frequency: HabitFrequency.daily,
        timeOfDay: HabitTimeOfDay.morning,
        xpReward: 15,
        currentStreak: 4,
        bestStreak: 6,
        completedDates: [today, yesterday],
        createdAt: now.subtract(const Duration(days: 8)),
      ),
    ];
    await storage.saveHabits(sampleHabits);

    final pet = storage.loadPet();
    await storage.savePet(
      pet.copyWith(
        name: 'Luna',
        species: PetSpecies.redPanda,
        level: 4,
        currentXp: 160,
        availableFoodXp: 40,
        happiness: 0.95,
        stage: 3,
      ),
    );

    final profile = storage.loadProfile();
    await storage.saveProfile(
      profile.copyWith(
        id: 'user_local_1',
        username: 'Pathfinder',
        countryCode: 'NP',
        totalLifetimeXp: 520,
        weekXp: 520,
        weekStartKey: Habit.formatDate(Habit.weekStart(now)),
        streakShields: 1,
      ),
    );

    final demoLeaderboard = [
      const LeaderboardEntry(
        id: 'user_1',
        username: 'Aria Sky',
        country: 'US',
        petName: 'Nova',
        petSpecies: PetSpecies.forestFox,
        petLevel: 8,
        weeklyXp: 840,
        rankTier: RankTier.gold,
      ),
      const LeaderboardEntry(
        id: 'user_2',
        username: 'Kaelen Frost',
        country: 'CA',
        petName: 'Mochi',
        petSpecies: PetSpecies.snowLeopard,
        petLevel: 6,
        weeklyXp: 710,
        rankTier: RankTier.silver,
      ),
      const LeaderboardEntry(
        id: 'user_local_1',
        username: 'Pathfinder',
        country: 'NP',
        petName: 'Luna',
        petSpecies: PetSpecies.redPanda,
        petLevel: 4,
        weeklyXp: 520,
        rankTier: RankTier.bronze,
        isCurrentUser: true,
      ),
      const LeaderboardEntry(
        id: 'user_4',
        username: 'Maya Lin',
        country: 'JP',
        petName: 'Kona',
        petSpecies: PetSpecies.redPanda,
        petLevel: 4,
        weeklyXp: 490,
        rankTier: RankTier.bronze,
      ),
      const LeaderboardEntry(
        id: 'user_5',
        username: 'Leo Vance',
        country: 'GB',
        petName: 'Shadow',
        petSpecies: PetSpecies.ironBear,
        petLevel: 3,
        weeklyXp: 380,
        rankTier: RankTier.bronze,
      ),
    ];
    await storage.saveCachedLeaderboard(
      jsonEncode(demoLeaderboard.map((e) => e.toJson()).toList()),
    );
  }
}

class PawketsApp extends ConsumerWidget {
  final GlobalKey<NavigatorState>? navigatorKey;
  const PawketsApp({super.key, this.navigatorKey});

  static Widget resolvePage(String? pageParam) {
    // Preview/screenshot routes exist only in debug builds; release
    // builds always enter through the normal splash flow.
    if (!kDebugMode) return const SplashScreen();
    switch (pageParam) {
      case 'onboarding':
        return const OnboardingFlow();
      case 'auth':
      case 'auth-login':
        return const AuthPage(initialSignUp: false);
      case 'auth-register':
        return const AuthPage(initialSignUp: true);
      case 'dashboard':
        return const MainNavigationScreen(initialIndex: 0);
      case 'habits':
        return const MainNavigationScreen(initialIndex: 1);
      case 'create-habit':
        return const CreateHabitPage();
      case 'garden':
        return const PetGardenScreen();
      case 'leaderboard':
        return const MainNavigationScreen(initialIndex: 2);
      case 'profile':
        return const MainNavigationScreen(initialIndex: 3);
      case 'settings':
        return const SettingsScreen();
      case 'account':
        return const AccountDetailsScreen();
      case 'contact':
        return const ContactPage();
      case 'privacy':
        return const PrivacyPolicyPage();
      case 'terms':
        return const TermsOfServicePage();
      case 'dialog-adventure':
        return Scaffold(
          backgroundColor: const Color(0xFF1E293B),
          body: Center(
            child: AdventureDiscoveryDialog(
              discovery: const AdventureDiscovery(
                id: 'whispering_gem',
                name: 'Whispering Crystal',
                description: 'A glowing gem found deep in the ancient woods.',
                type: AdventureDiscoveryType.rare,
                xpBonus: 60,
                icon: Icons.diamond_rounded,
              ),
              petName: 'Luna',
              flavorText:
                  'Luna returns with eyes sparkling and a rare treasure!',
              onDismiss: () {},
            ),
          ),
        );
      case 'dialog-milestone':
        return Scaffold(
          backgroundColor: const Color(0xFF1E293B),
          body: Center(
            child: MilestoneCelebration(
              streakDays: 30,
              petName: 'Luna',
              onDismiss: () {},
            ),
          ),
        );
      case 'dialog-evolution':
        const demoPet = Pet(
          id: 'demo_pet',
          name: 'Luna',
          species: PetSpecies.redPanda,
          level: 3,
          currentXp: 120,
          availableFoodXp: 20,
          happiness: 1.0,
          stage: 2,
        );
        return const Scaffold(
          backgroundColor: Color(0xFF1E293B),
          body: Center(
            child: PetEvolutionDialog(
              pet: demoPet,
              event: LevelUpEvent(
                oldLevel: 2,
                newLevel: 3,
                oldStage: PetStage.egg,
                newStage: PetStage.hatchling,
                resultingPet: demoPet,
              ),
            ),
          ),
        );
      case 'dialog-rewarded-ad':
        return const Scaffold(
          backgroundColor: Color(0x99000000),
          body: Center(child: RewardedAdDialog()),
        );
      case 'sheet-quick-action':
        return Scaffold(
          backgroundColor: const Color(0x99000000),
          body: Align(
            alignment: Alignment.bottomCenter,
            child: HabitQuickActionSheet(
              habit: Habit(
                id: 'seed_water',
                title: 'Drink 500ml water',
                description: 'Morning hydration before caffeine',
                category: const CategoryItem(
                  id: 'health',
                  name: 'Health',
                  color: Color(0xFF2D6A4F),
                ),
                frequency: HabitFrequency.daily,
                timeOfDay: HabitTimeOfDay.morning,
                xpReward: 15,
                currentStreak: 5,
                bestStreak: 12,
                completedDates: [Habit.formatDate(DateTime.now())],
                createdAt: DateTime.now().subtract(const Duration(days: 10)),
              ),
            ),
          ),
        );
      case 'splash':
        return const SplashScreen(autoNavigate: false);
      default:
        return const SplashScreen();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    final uri = Uri.base;
    String? pageParam = uri.queryParameters['page'];
    if (pageParam == null || pageParam.isEmpty) {
      final fragment = uri.fragment;
      if (fragment.isNotEmpty) {
        pageParam = fragment.startsWith('/') ? fragment.substring(1) : fragment;
      }
    }

    final targetPage = resolvePage(pageParam);

    return MaterialApp(
      title: 'Pawkets',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey ?? appNavigatorKey,
      theme: GameTheme.lightTheme,
      darkTheme: GameTheme.darkTheme,
      themeMode: themeMode,
      home: targetPage,
    );
  }
}
