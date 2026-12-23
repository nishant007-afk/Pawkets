import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:habit_pet/core/theme/game_theme.dart';
import 'package:habit_pet/models/habit.dart';
import 'package:habit_pet/services/weekly_recap_service.dart';
import 'package:habit_pet/ui/widgets/pawkets_chip.dart';
import 'package:habit_pet/ui/widgets/weekly_recap_card.dart';

void main() {
  // A fixed Wednesday so weekday labels and week windows are deterministic.
  final now = DateTime(2026, 12, 23, 9, 30);
  final today = DateTime(now.year, now.month, now.day);
  DateTime daysAgo(int days) => today.subtract(Duration(days: days));

  Habit habit(String id, List<DateTime> completed, {bool archived = false}) =>
      Habit(
        id: id,
        title: 'Habit $id',
        category: HabitCategory.health.toCategoryItem(),
        frequency: HabitFrequency.daily,
        xpReward: 15,
        completedDates: completed.map(Habit.formatDate).toList(),
        createdAt: DateTime(2026, 1, 1),
        isArchived: archived,
      );

  group('WeeklyRecapService.compute', () {
    test('returns null when nothing was completed this week', () {
      final recap = WeeklyRecapService.compute([
        habit('h1', [daysAgo(8), daysAgo(10)]),
      ], now);
      expect(recap, isNull);
    });

    test('returns null with no habits at all', () {
      expect(WeeklyRecapService.compute(const [], now), isNull);
    });

    test('ignores archived habits', () {
      final recap = WeeklyRecapService.compute([
        habit('h1', [today], archived: true),
      ], now);
      expect(recap, isNull);
    });

    test('counts the week and picks the busiest day', () {
      final recap = WeeklyRecapService.compute([
        habit('h1', [daysAgo(6), daysAgo(1)]),
        habit('h2', [daysAgo(1)]),
      ], now)!;

      expect(recap.weekCompletions, 3);
      expect(recap.bestDay, daysAgo(1));
      expect(
        recap.bestDayLabel,
        WeeklyRecap.weekdayNames[daysAgo(1).weekday - 1],
      );
      expect(recap.bestDayCount, 2);
      expect(recap.bestDayCountLabel, '2\u00A0habits');
      expect(recap.todayCompletions, 0);
    });

    test('breaks a best-day tie toward the most recent day', () {
      final recap = WeeklyRecapService.compute([
        habit('h1', [daysAgo(6)]),
        habit('h2', [daysAgo(2)]),
      ], now)!;
      expect(recap.bestDay, daysAgo(2));
    });

    test('compares this week with the previous seven days', () {
      final recap = WeeklyRecapService.compute([
        habit('h1', [daysAgo(1), daysAgo(2), daysAgo(3)]),
        habit('h2', [daysAgo(9)]),
      ], now)!;

      expect(recap.weekCompletions, 3);
      expect(recap.previousWeekCompletions, 1);
      expect(recap.completionDelta, 2);
    });

    test('streak delta compares with the streak a week ago', () {
      // A five-day run last week (days 8-12 ago), then a fresh one-day run.
      final recap = WeeklyRecapService.compute([
        habit('h1', [daysAgo(1), for (var i = 8; i <= 12; i++) daysAgo(i)]),
      ], now)!;

      expect(recap.streak, 1);
      expect(recap.previousStreak, 5);
      expect(recap.streakDelta, -4);
      expect(recap.streakDeltaLabel, '▼ 4 days');
    });

    test('labels a held streak', () {
      final same = WeeklyRecapService.compute([
        habit('h1', [daysAgo(1), daysAgo(2), daysAgo(8), daysAgo(9)]),
      ], now)!;
      expect(same.streak, 2);
      expect(same.previousStreak, 2);
      expect(same.streakDelta, 0);
      expect(same.streakDeltaLabel, 'Held at 2');
    });

    test('labels a week with no active streak', () {
      final recap = WeeklyRecapService.compute([
        habit('h1', [daysAgo(4)]),
      ], now)!;
      expect(recap.streak, 0);
      expect(recap.previousStreak, 0);
      expect(recap.streakDeltaLabel, 'No active streak');
    });

    test('suggests protecting a live streak before celebrating', () {
      final recap = WeeklyRecapService.compute([
        habit('h1', [daysAgo(1), daysAgo(2)]),
      ], now)!;
      expect(recap.streak, 2);
      expect(recap.suggestion, contains('keeps your 2-day streak'));
    });

    test('keeps every suggestion short enough for 2x text', () {
      // Each scenario targets one branch: live streak, a dip, a strong best
      // day, growth, flat.
      final scenarios = [
        [
          habit('h1', [daysAgo(1), daysAgo(2)]),
        ],
        [
          habit('h1', [daysAgo(4)]),
          habit('h2', [daysAgo(8), daysAgo(9)]),
        ],
        [
          habit('h1', [today]),
          habit('h2', [today]),
          habit('h3', [today]),
        ],
        [
          habit('h1', [today]),
        ],
        [
          habit('h1', [daysAgo(3)]),
        ],
      ];
      for (final habits in scenarios) {
        final recap = WeeklyRecapService.compute(habits, now)!;
        expect(
          recap.suggestion.length,
          lessThanOrEqualTo(46),
          reason: recap.suggestion,
        );
      }
    });
  });

  group('WeeklyRecapCard', () {
    Future<void> pumpCard(
      WidgetTester tester,
      List<Habit> habits, {
      double scale = 1,
      bool reduceMotion = false,
      bool dark = false,
      bool settle = true,
      Size size = const Size(320, 640),
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: dark ? GameTheme.darkTheme : GameTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              disableAnimations: reduceMotion,
            ),
            child: child!,
          ),
          home: Scaffold(
            backgroundColor: GameTheme.canvasOf(dark),
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: WeeklyRecapCard(habits: habits, now: now),
            ),
          ),
        ),
      );
      if (settle) {
        await tester.pump(const Duration(milliseconds: 600));
      }
    }

    testWidgets('hides itself when there is nothing to recap', (tester) async {
      await pumpCard(tester, [
        habit('h1', [daysAgo(8)]),
      ]);

      expect(find.text('Weekly recap'), findsNothing);
      expect(find.byType(PawketsChip), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows best day, streak change and one suggestion', (
      tester,
    ) async {
      await pumpCard(tester, [
        habit('h1', [daysAgo(1), daysAgo(2)]),
        habit('h2', [daysAgo(1)]),
      ]);

      expect(find.text('Weekly recap'), findsOneWidget);
      expect(find.textContaining('Tuesday'), findsOneWidget);
      expect(find.textContaining('best\u00A0day'), findsOneWidget);
      // Count and noun stay glued so "habits" never orphans at 2x.
      expect(find.textContaining('2\u00A0habits'), findsOneWidget);
      expect(find.textContaining('▲ 2 days'), findsOneWidget);
      expect(find.text('streak vs last week'), findsOneWidget);
      expect(find.byType(PawketsChip), findsOneWidget);
      expect(
        tester.widget<PawketsChip>(find.byType(PawketsChip)).tone,
        PawketsChipTone.soft,
      );
      expect(
        find.bySemanticsLabel('Streak up 2 days versus last week'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('does not overflow at 320dp with 2x text', (tester) async {
      await pumpCard(tester, [
        habit('h1', [today, daysAgo(1), daysAgo(2), daysAgo(3)]),
        habit('h2', [today, daysAgo(1)]),
        habit('h3', [today]),
      ], scale: 2);

      expect(find.text('Weekly recap'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('skips the entrance animation under reduced motion', (
      tester,
    ) async {
      await pumpCard(tester, [
        habit('h1', [today]),
      ], reduceMotion: true);

      expect(find.byType(TweenAnimationBuilder<double>), findsNothing);
      expect(find.text('Weekly recap'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('fades the card in when motion is allowed', (tester) async {
      await pumpCard(tester, [
        habit('h1', [today]),
      ]);

      expect(find.byType(TweenAnimationBuilder<double>), findsOneWidget);
      final tween = tester.widget<TweenAnimationBuilder<double>>(
        find.byType(TweenAnimationBuilder<double>),
      );
      expect(tween.duration, GameMotion.deliberate);
    });

    testWidgets('animates opacity and lift from hidden to settled', (
      tester,
    ) async {
      await pumpCard(tester, [
        habit('h1', [today]),
      ], settle: false);

      Opacity opacity() => tester.widget<Opacity>(
        find.descendant(
          of: find.byType(WeeklyRecapCard),
          matching: find.byType(Opacity),
        ),
      );
      Transform lift() => tester.widget<Transform>(
        find.descendant(
          of: find.byType(WeeklyRecapCard),
          matching: find.byType(Transform),
        ),
      );

      expect(opacity().opacity, 0);
      expect(lift().transform.getTranslation().y, 8);

      await tester.pump(const Duration(milliseconds: 250));
      expect(opacity().opacity, inExclusiveRange(0, 1));

      await tester.pump(const Duration(milliseconds: 300));
      expect(opacity().opacity, 1);
      expect(lift().transform.getTranslation().y, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('quiets a streak dip instead of highlighting it', (
      tester,
    ) async {
      await pumpCard(tester, [
        habit('h1', [daysAgo(1), for (var i = 8; i <= 12; i++) daysAgo(i)]),
      ]);

      final chip = tester.widget<PawketsChip>(find.byType(PawketsChip));
      expect(chip.tone, PawketsChipTone.neutral);
      expect(find.textContaining('▼ 4 days'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Streak down 4 days versus last week'),
        findsOneWidget,
      );
    });

    testWidgets('keeps a held streak neutral and labelled', (tester) async {
      await pumpCard(tester, [
        habit('h1', [daysAgo(1), daysAgo(2), daysAgo(8), daysAgo(9)]),
      ]);

      final chip = tester.widget<PawketsChip>(find.byType(PawketsChip));
      expect(chip.tone, PawketsChipTone.neutral);
      expect(find.text('Held at 2'), findsOneWidget);
      expect(find.bySemanticsLabel('Streak held at 2'), findsOneWidget);
    });

    testWidgets('renders in dark mode without errors', (tester) async {
      await pumpCard(tester, [
        habit('h1', [today, daysAgo(1)]),
      ], dark: true);

      expect(find.text('Weekly recap'), findsOneWidget);
      expect(find.byType(PawketsChip), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('exposes the suggestion to screen readers', (tester) async {
      await pumpCard(tester, [
        habit('h1', [today]),
      ]);

      expect(
        find.bySemanticsLabel(RegExp(r'^Suggestion: ')),
        findsOneWidget,
      );
    });
  });
}
