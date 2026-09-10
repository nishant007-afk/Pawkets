import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/theme/game_theme.dart';
import 'services/storage_service.dart';
import 'services/feedback_service.dart';
import 'providers/app_providers.dart';
import 'ui/screens/splash_screen.dart';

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

  FeedbackService.isHapticsEnabled = storageService.loadHapticFeedback();
  FeedbackService.isAudioEnabled = storageService.loadSoundFx();

  runApp(
    ProviderScope(
      overrides: [
        storageServiceProvider.overrideWithValue(storageService),
      ],
      child: const PawketsApp(),
    ),
  );
}

class PawketsApp extends ConsumerWidget {
  const PawketsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'Pawkets',
      debugShowCheckedModeBanner: false,
      theme: GameTheme.lightTheme,
      darkTheme: GameTheme.darkTheme,
      themeMode: themeMode,
      home: const SplashScreen(),
    );
  }
}
