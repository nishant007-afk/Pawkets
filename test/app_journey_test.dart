import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:habit_pet/core/theme/game_theme.dart';
import 'package:habit_pet/providers/app_providers.dart';
import 'package:habit_pet/services/storage_service.dart';
import 'package:habit_pet/ui/screens/onboarding_flow.dart';
import 'package:habit_pet/ui/screens/pet_garden_screen.dart';
import 'package:habit_pet/ui/widgets/pet_canvas.dart';
import 'package:habit_pet/ui/widgets/tactile_widgets.dart';
import 'package:habit_pet/ui/widgets/typewriter_text.dart';

/// End-to-end journey through the real screens, in-process (no emulator):
/// onboarding with pet styling -> dashboard -> Pet Garden wardrobe ->
/// Routines and Profile tabs. Runs at a phone size, then re-checks the
/// dashboard at a small size for overflow.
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

  testWidgets('onboarding to dashboard to wardrobe to tabs', (tester) async {
    void expectNoErrors(String stage) {
      final e = tester.takeException();
      if (e != null) {
        final detail = e is FlutterError ? e.toStringDeep() : '$e';
        fail('$stage: $e\n$detail');
      }
    }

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
    await tester.pump(const Duration(milliseconds: 400));
    expectNoErrors('intro step');

    // Intro -> starter habits -> companion -> name & style.
    await tester.tap(find.text('Get Started'));
    await tester.pump(const Duration(milliseconds: 400));
    expectNoErrors('habits step');
    await tester.tap(find.text('Continue'));
    await tester.pump(const Duration(milliseconds: 400));
    expectNoErrors('companion step');
    await tester.tap(find.text('Continue'));
    await tester.pump(const Duration(milliseconds: 400));
    expectNoErrors('name step');

    // Style the pet: Starry Scarf, Berry tint, name Pippa.
    await tester.ensureVisible(find.text('Starry Scarf'));
    await tester.tap(find.text('Starry Scarf'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(find.text('Berry'));
    await tester.tap(find.text('Berry'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byType(TextField), 'Pippa');
    await tester.pump(const Duration(milliseconds: 300));

    final preview = tester.widget<PetCanvas>(find.byType(PetCanvas));
    expect(preview.pet.equippedAccessoryId, 'starry_scarf');
    expect(preview.pet.accentColorValue, 0xFFC95B8F);

    // Tapping the preview pet says hello (bounce + particles).
    await tester.tap(find.byType(PetCanvas));
    await tester.pump(const Duration(milliseconds: 500));
    expectNoErrors('preview pet tap');

    // Finish onboarding and land on the dashboard.
    await tester.ensureVisible(find.text('Enter Sanctuary'));
    await tester.tap(find.text('Enter Sanctuary'));
    await tester.pump(const Duration(milliseconds: 300));
    expectNoErrors('finish transition');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 1));
    expectNoErrors('dashboard');

    expect(find.text("Today's rituals"), findsWidgets);
    expect(find.text('Pippa'), findsWidgets);
    final saved = storage.loadPet();
    expect(saved.name, 'Pippa');
    expect(saved.equippedAccessoryId, 'starry_scarf');
    expect(saved.accentColorValue, 0xFFC95B8F);

    // Small-phone-size dashboard pass: no overflow exceptions.
    tester.view.physicalSize = const Size(320, 640);
    await tester.pump(const Duration(milliseconds: 500));
    expectNoErrors('dashboard at 320x640');
    tester.view.physicalSize = const Size(400, 1000);
    await tester.pump(const Duration(milliseconds: 300));

    // Dismiss the first-run tutorial spotlight, which covers the
    // dashboard pet name, before tapping through to the garden.
    final skip = find.text('Skip');
    if (skip.evaluate().isNotEmpty) {
      await tester.ensureVisible(skip);
      await tester.tap(skip);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 400));
      expectNoErrors('tutorial skipped');
    }

    // Pet name on the dashboard opens the Pet Garden.
    await tester.ensureVisible(find.text('Pippa').first);
    await tester.tap(find.text('Pippa').first);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expectNoErrors('pet garden open');
    expect(find.byType(PetGardenScreen, skipOffstage: false), findsOneWidget);

    // Wardrobe: unequip the worn scarf, then wear it again. It sits
    // below the fold in the garden scroll view, so include offstage
    // widgets in the finder and let ensureVisible scroll to it.
    await tester.ensureVisible(find.text('Wardrobe', skipOffstage: false));
    await tester.pump(const Duration(milliseconds: 300));
    expectNoErrors('wardrobe visible');

    await tester.ensureVisible(find.text('Starry Scarf'));
    await tester.tap(find.text('Starry Scarf'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(storage.loadPet().equippedAccessoryId, isNull);
    expectNoErrors('wardrobe unequip');

    await tester.tap(find.text('Starry Scarf'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(storage.loadPet().equippedAccessoryId, 'starry_scarf');
    expectNoErrors('wardrobe re-equip');

    // Back to the shell, then visit the other tabs.
    await tester.tap(find.byTooltip('Back'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expectNoErrors('back to dashboard');

    await tester.tap(find.bySemanticsLabel('Routines'));
    await tester.pump(const Duration(milliseconds: 600));
    expectNoErrors('routines tab');

    await tester.tap(find.bySemanticsLabel('Profile'));
    await tester.pump(const Duration(milliseconds: 600));
    expectNoErrors('profile tab');
    expect(find.text('Pippa'), findsWidgets);

    // Dispose the app shell so timers/controllers cancel cleanly.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('TactileButton shrink-wraps in unbounded width, fills bounded', (
    tester,
  ) async {
    // Inside a Row the button is measured with unbounded width: it must
    // shrink-wrap its content instead of forcing infinite constraints
    // (the tutorial overlay's Next button layout).
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              TactileButton(text: 'Next', onPressed: () {}),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    final rowWidth = tester.getSize(find.byType(TactileButton)).width;
    expect(rowWidth, greaterThan(0));
    expect(rowWidth, lessThan(400));

    // In a bounded parent the default width still fills the offered
    // width, as existing call sites rely on.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 300,
            child: TactileButton(text: 'Full', onPressed: () {}),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(TactileButton)).width, 300);
  });

  group('TypewriterText', () {
    testWidgets('reveals progressively, then renders the full plain text', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: TypewriterText('Hello Pip!'))),
      );
      await tester.pump();
      // Still typing: the plain full text is not there yet.
      expect(find.text('Hello Pip!'), findsNothing);

      // 10 chars x 32ms = 320ms to complete.
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Hello Pip!'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tapping while typing completes the text', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: TypewriterText('Alright, ready when you are!')),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Alright, ready when you are!'), findsNothing);

      await tester.tap(find.byType(TypewriterText));
      await tester.pump();
      expect(find.text('Alright, ready when you are!'), findsOneWidget);
    });

    testWidgets('reduced motion shows the full text immediately', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: const Scaffold(body: TypewriterText('Hey, I\'m Pip!')),
        ),
      );
      await tester.pump();
      expect(find.text("Hey, I'm Pip!"), findsOneWidget);
    });
  });
}
