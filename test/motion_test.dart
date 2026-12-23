import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:habit_pet/ui/widgets/duo_progress_bar.dart';
import 'package:habit_pet/ui/widgets/tactile_widgets.dart';

/// Reduced-motion behavior for the app's shared animated widgets.
void main() {
  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    bool reduceMotion = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(disableAnimations: reduceMotion),
            child: Scaffold(body: Center(child: child)),
          ),
        ),
      ),
    );
  }

  TweenAnimationBuilder<double> tween(WidgetTester tester) =>
      tester.widget<TweenAnimationBuilder<double>>(
        find.byType(TweenAnimationBuilder<double>),
      );

  testWidgets('progress fill keeps its tween when motion is allowed', (
    tester,
  ) async {
    await pump(
      tester,
      const DuoProgressBar(value: 0.6, duration: Duration(milliseconds: 450)),
    );
    expect(tween(tester).duration, const Duration(milliseconds: 450));
  });

  testWidgets('progress fill jumps under reduced motion', (tester) async {
    await pump(
      tester,
      const DuoProgressBar(value: 0.6, duration: Duration(milliseconds: 450)),
      reduceMotion: true,
    );
    expect(tween(tester).duration, Duration.zero);
  });

  testWidgets('staggered entrance animates rows by default', (tester) async {
    await pump(tester, const StaggeredEntrance(index: 3, child: Text('row')));
    // 280ms base + 3 * 35ms stagger.
    expect(tween(tester).duration, const Duration(milliseconds: 385));
    expect(find.text('row'), findsOneWidget);
  });

  testWidgets('staggered entrance renders instantly under reduced motion', (
    tester,
  ) async {
    await pump(
      tester,
      const StaggeredEntrance(index: 3, child: Text('row')),
      reduceMotion: true,
    );
    expect(find.byType(TweenAnimationBuilder<double>), findsNothing);
    expect(find.text('row'), findsOneWidget);
  });
}
