import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_pet/ui/widgets/pawkets_nav_bar.dart';

void main() {
  testWidgets('PawketsNavBar has bounded height and renders all items', (tester) async {
    int tappedIndex = -1;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: const Center(child: Text('Dashboard Body Content')),
          bottomNavigationBar: PawketsNavBar(
            index: 0,
            items: const [
              PawketsNavItem(
                icon: Icons.home_outlined,
                activeIcon: Icons.home_rounded,
                label: 'Home',
              ),
              PawketsNavItem(
                icon: Icons.calendar_today_outlined,
                activeIcon: Icons.calendar_today_rounded,
                label: 'Routines',
              ),
              PawketsNavItem(
                icon: Icons.storefront_outlined,
                activeIcon: Icons.storefront_rounded,
                label: 'Shop',
              ),
              PawketsNavItem(
                icon: Icons.leaderboard_outlined,
                activeIcon: Icons.leaderboard_rounded,
                label: 'Leaderboard',
              ),
              PawketsNavItem(
                icon: Icons.person_outline_rounded,
                activeIcon: Icons.person_rounded,
                label: 'Profile',
              ),
            ],
            onTap: (i) => tappedIndex = i,
          ),
        ),
      ),
    );

    // Body content must be visible and not squished to zero
    expect(find.text('Dashboard Body Content'), findsOneWidget);

    final navBarFinder = find.byType(PawketsNavBar);
    expect(navBarFinder, findsOneWidget);

    // Height must be bounded (58dp, strictly less than 100dp)
    final size = tester.getSize(navBarFinder);
    expect(size.height, lessThanOrEqualTo(100.0));
    expect(size.height, greaterThanOrEqualTo(50.0));

    // Tap second tab
    await tester.tap(find.byIcon(Icons.calendar_today_outlined));
    await tester.pump();
    expect(tappedIndex, 1);
  });
}
