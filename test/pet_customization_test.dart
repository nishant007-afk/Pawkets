import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:habit_pet/core/constants/game_constants.dart';
import 'package:habit_pet/core/theme/game_theme.dart';
import 'package:habit_pet/models/pet.dart';
import 'package:habit_pet/providers/app_providers.dart';
import 'package:habit_pet/services/adventure_service.dart';
import 'package:habit_pet/services/storage_service.dart';
import 'package:habit_pet/ui/screens/onboarding_flow.dart';
import 'package:habit_pet/ui/widgets/pet_canvas.dart';
import 'package:habit_pet/ui/widgets/pet_painter.dart';

Pet _pet({int level = 1, String? accessoryId, int? accentColorValue}) {
  return Pet(
    id: 'test_pet',
    name: 'Pippa',
    species: PetSpecies.redPanda,
    level: level,
    stage: PetStage.fromLevel(level).stageNumber,
    equippedAccessoryId: accessoryId,
    accentColorValue: accentColorValue,
    ownedCosmetics: accessoryId == null ? const [] : [accessoryId],
  );
}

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

  group('Pet customization model', () {
    test('accessory and accent round-trip through JSON', () {
      final pet = _pet(
        level: 3,
        accessoryId: 'starry_scarf',
        accentColorValue: 0xFFC95B8F,
      );

      final decoded = Pet.fromJson(
        jsonDecode(jsonEncode(pet.toJson())) as Map<String, dynamic>,
      );

      expect(decoded.equippedAccessoryId, 'starry_scarf');
      expect(decoded.accentColorValue, 0xFFC95B8F);
      expect(decoded.ownedCosmetics, ['starry_scarf']);
    });

    test('legacy JSON without customization keys loads as nulls', () {
      final legacy = _pet(level: 2).toJson()
        ..remove('equippedAccessoryId')
        ..remove('accentColorValue');

      final decoded = Pet.fromJson(legacy);

      expect(decoded.equippedAccessoryId, isNull);
      expect(decoded.accentColorValue, isNull);
    });

    test('duplicate owned cosmetics in a save are deduped on load', () {
      final json = _pet(accessoryId: 'moss_hat').toJson()
        ..['ownedCosmetics'] = [
          'moss_hat',
          'moss_hat',
          'starry_scarf',
          'moss_hat',
        ];

      final decoded = Pet.fromJson(json);

      expect(decoded.ownedCosmetics, ['moss_hat', 'starry_scarf']);
    });

    test('copyWith clear flags reset accessory and accent', () {
      final pet = _pet(accessoryId: 'moss_hat', accentColorValue: 0xFF5D926C);

      final cleared = pet.copyWith(
        clearEquippedAccessory: true,
        clearAccentColor: true,
      );

      expect(cleared.equippedAccessoryId, isNull);
      expect(cleared.accentColorValue, isNull);
    });
  });

  group('PetCanvas accessory rendering', () {
    final combos = <(String, int, int?)>[
      ('starry_scarf', 1, null), // egg: accessory rests in the nest
      ('moss_hat', 2, null), // hatchling
      ('flower_crown', 8, 0xFFD97706), // young + explicit accent
      ('starry_scarf', 20, 0xFF3B8EA5), // adult
      ('moss_hat', 40, null), // ascended
      ('feather_badge', 1, null), // egg: badge rests in the nest
      ('feather_badge', 8, 0xFFD97706), // young + explicit accent
    ];

    for (final (accessoryId, level, accent) in combos) {
      testWidgets('renders $accessoryId at level $level without errors', (
        tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: PetCanvas(
                pet: _pet(
                  level: level,
                  accessoryId: accessoryId,
                  accentColorValue: accent,
                ),
                size: 160,
                showAmbientGlow: false,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(PetCanvas), findsOneWidget);
        // Rendering without errors is not enough: the canvas must
        // actually forward the style to the painter.
        final painters = tester
            .widgetList<CustomPaint>(
              find.descendant(
                of: find.byType(PetCanvas),
                matching: find.byType(CustomPaint),
              ),
            )
            .map((w) => w.painter)
            .whereType<PetPainter>();
        expect(painters, hasLength(1));
        expect(painters.single.accessoryId, accessoryId);
        expect(painters.single.accentColorValue, accent);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Pet wardrobe notifier', () {
    test('equipAccessory only equips owned accessories and persists', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      await storage.savePet(_pet(level: 3, accessoryId: 'moss_hat'));

      final container = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
      );
      addTearDown(container.dispose);
      final notifier = container.read(petProvider.notifier);

      expect(container.read(petProvider).equippedAccessoryId, 'moss_hat');

      // Unowned accessories cannot be conjured by equipping.
      notifier.equipAccessory('starry_scarf');
      expect(container.read(petProvider).equippedAccessoryId, 'moss_hat');

      notifier.equipAccessory(null);
      expect(container.read(petProvider).equippedAccessoryId, isNull);
      await Future<void>.delayed(Duration.zero);
      expect(storage.loadPet().equippedAccessoryId, isNull);

      // Re-equipping an owned accessory wears it again and persists.
      notifier.equipAccessory('moss_hat');
      expect(container.read(petProvider).equippedAccessoryId, 'moss_hat');
      await Future<void>.delayed(Duration.zero);
      expect(storage.loadPet().equippedAccessoryId, 'moss_hat');

      notifier.setAccentColor(0xFFC95B8F);
      expect(container.read(petProvider).accentColorValue, 0xFFC95B8F);
      await Future<void>.delayed(Duration.zero);
      expect(storage.loadPet().accentColorValue, 0xFFC95B8F);

      notifier.setAccentColor(null);
      expect(container.read(petProvider).accentColorValue, isNull);
    });

    test('claimDiscovery auto-equips a cosmetic find', () async {
      var claimedCosmetic = false;

      // Discovery draws are random (30% cosmetic); retry with a fresh
      // exploring pet until a cosmetic find comes home. Bounded loop —
      // all cosmetic finds are drawable, so any hit must auto-equip.
      for (var attempt = 0; attempt < 40 && !claimedCosmetic; attempt++) {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final storage = StorageService(prefs);
        await storage.savePet(
          Pet(
            id: 'test_pet',
            name: 'Pippa',
            species: PetSpecies.redPanda,
            level: 5,
            adventureStatus: AdventureStatus.exploring,
            adventureStartedAt: DateTime.now().subtract(
              const Duration(hours: 7),
            ),
          ),
        );

        final container = ProviderContainer(
          overrides: [storageServiceProvider.overrideWithValue(storage)],
        );
        final discovery = container.read(petProvider.notifier).claimDiscovery();

        if (discovery != null &&
            discovery.type == AdventureDiscoveryType.cosmetic) {
          claimedCosmetic = true;
          final pet = container.read(petProvider);
          expect(pet.ownedCosmetics, contains(discovery.id));
          expect(pet.equippedAccessoryId, discovery.id);
        }
        container.dispose();
      }

      expect(claimedCosmetic, isTrue);
    });
  });

  group('PetFaceAvatar accessory', () {
    testWidgets('forwards accessory and accent to the painter', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PetFaceAvatar(
              species: PetSpecies.forestFox,
              size: 48,
              accessoryId: 'flower_crown',
              accentColorValue: 0xFF3B8EA5,
            ),
          ),
        ),
      );

      final paint = tester.widget<CustomPaint>(
        find.descendant(
          of: find.byType(PetFaceAvatar),
          matching: find.byType(CustomPaint),
        ),
      );
      final painter = paint.painter! as PetPainter;
      expect(painter.accessoryId, 'flower_crown');
      expect(painter.accentColorValue, 0xFF3B8EA5);
      expect(painter.species, PetSpecies.forestFox);
      expect(tester.takeException(), isNull);
    });

    testWidgets('defaults to no accessory (previous look)', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: PetFaceAvatar(species: PetSpecies.redPanda)),
        ),
      );

      final paint = tester.widget<CustomPaint>(
        find.descendant(
          of: find.byType(PetFaceAvatar),
          matching: find.byType(CustomPaint),
        ),
      );
      final painter = paint.painter! as PetPainter;
      expect(painter.accessoryId, isNull);
      expect(painter.accentColorValue, isNull);
    });
  });

  group('Onboarding customization', () {
    testWidgets('style choices are saved on the finished pet', (tester) async {
      void expectNoErrors(String stage) {
        final e = tester.takeException();
        if (e != null) {
          final detail = e is FlutterError ? e.toStringDeep() : '$e';
          fail('$stage: $e\n$detail');
        }
      }

      tester.view.physicalSize = const Size(400, 1100);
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

      // Step 0 (intro) -> Step 1 (starter habits) -> Step 2 (companion).
      await tester.tap(find.text('Get Started'));
      await tester.pump(const Duration(milliseconds: 400));
      expectNoErrors('habits step');
      await tester.tap(find.text('Continue'));
      await tester.pump(const Duration(milliseconds: 400));
      expectNoErrors('companion step');
      await tester.tap(find.text('Continue'));
      await tester.pump(const Duration(milliseconds: 400));
      expectNoErrors('name step');

      // Step 3 (name & style): pick an accessory + accent, rename the pet.
      expect(find.text('Accessory'), findsOneWidget);
      expect(find.text('Accessory Color'), findsOneWidget);

      await tester.ensureVisible(find.text('Starry Scarf'));
      await tester.tap(find.text('Starry Scarf'));
      await tester.pump(const Duration(milliseconds: 300));

      await tester.ensureVisible(find.text('Berry'));
      await tester.tap(find.text('Berry'));
      await tester.pump(const Duration(milliseconds: 300));

      await tester.enterText(find.byType(TextField), 'Pippa');
      await tester.pump(const Duration(milliseconds: 300));

      // The live preview carries the choices before finishing.
      final preview = tester.widget<PetCanvas>(find.byType(PetCanvas));
      expect(preview.pet.equippedAccessoryId, 'starry_scarf');
      expect(preview.pet.accentColorValue, 0xFFC95B8F);
      expect(preview.pet.name, 'Pippa');

      await tester.ensureVisible(find.text('Enter Sanctuary'));
      await tester.tap(find.text('Enter Sanctuary'));
      await tester.pump(const Duration(milliseconds: 300));
      expectNoErrors('finish transition');
      await tester.pump(const Duration(milliseconds: 500));
      expectNoErrors('dashboard after finish');

      final saved = storage.loadPet();
      expect(saved.name, 'Pippa');
      expect(saved.equippedAccessoryId, 'starry_scarf');
      expect(saved.accentColorValue, 0xFFC95B8F);
      expect(saved.ownedCosmetics, contains('starry_scarf'));
      expect(saved.level, 1);

      // Dispose the landed app shell so its timers/controllers cancel,
      // then flush anything scheduled during the transition.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(minutes: 2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('accent without an accessory is not persisted', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 1100);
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

      await tester.tap(find.text('Get Started'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Continue'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Continue'));
      await tester.pump(const Duration(milliseconds: 400));

      // Pick a tint but leave the accessory on None.
      await tester.ensureVisible(find.text('Berry'));
      await tester.tap(find.text('Berry'));
      await tester.pump(const Duration(milliseconds: 300));

      await tester.ensureVisible(find.text('Enter Sanctuary'));
      await tester.tap(find.text('Enter Sanctuary'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 500));

      final saved = storage.loadPet();
      expect(saved.equippedAccessoryId, isNull);
      expect(saved.accentColorValue, isNull);
      expect(saved.ownedCosmetics, isEmpty);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(minutes: 2));
      expect(tester.takeException(), isNull);
    });
  });
}
