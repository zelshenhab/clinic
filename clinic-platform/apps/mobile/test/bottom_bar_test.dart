import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:clinic_mobile/core/widgets/app_bottom_bar.dart';

const items = [
  AppBottomBarItem(
    icon: Icons.home_outlined,
    selectedIcon: Icons.home,
    label: 'Home',
  ),
  AppBottomBarItem(
    icon: Icons.search,
    selectedIcon: Icons.saved_search,
    label: 'Doctors',
  ),
  AppBottomBarItem(
    icon: Icons.event_outlined,
    selectedIcon: Icons.event,
    label: 'Visits',
  ),
  AppBottomBarItem(
    icon: Icons.person_outline,
    selectedIcon: Icons.person,
    label: 'Profile',
  ),
];

Widget host(int selected, ValueChanged<int> onSelect, {bool reduce = false}) =>
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduce),
        child: Scaffold(
          bottomNavigationBar: AppBottomBar(
            items: items,
            selected: selected,
            onSelect: onSelect,
          ),
        ),
      ),
    );

double indicatorLeft(WidgetTester tester) =>
    tester.getTopLeft(find.byKey(const ValueKey('bottom-bar-indicator'))).dx;

void main() {
  testWidgets('selected tab shows its filled icon and taps report the index', (
    tester,
  ) async {
    final taps = <int>[];
    await tester.pumpWidget(host(0, taps.add));
    expect(find.byIcon(Icons.home), findsOneWidget);
    expect(find.byIcon(Icons.event_outlined), findsOneWidget);
    await tester.tap(find.text('Visits'));
    await tester.tap(find.text('Home'));
    expect(taps, [2]);
    expect(
      tester.getSemantics(find.text('Home')),
      isSemantics(label: 'Home', isButton: true, isSelected: true),
    );
  });

  testWidgets('the indicator slides to the newly selected tab', (tester) async {
    await tester.pumpWidget(host(0, (_) {}));
    final start = indicatorLeft(tester);
    await tester.pumpWidget(host(3, (_) {}));
    await tester.pump(const Duration(milliseconds: 100));
    final moving = indicatorLeft(tester);
    await tester.pumpAndSettle();
    final end = indicatorLeft(tester);
    expect(moving, greaterThan(start));
    expect(end, greaterThan(moving));
    expect(find.byIcon(Icons.person), findsOneWidget);
    expect(find.byIcon(Icons.home_outlined), findsOneWidget);
  });

  testWidgets('reduced motion moves the indicator immediately', (tester) async {
    await tester.pumpWidget(host(0, (_) {}, reduce: true));
    await tester.pumpWidget(host(2, (_) {}, reduce: true));
    await tester.pump();
    final now = indicatorLeft(tester);
    await tester.pumpAndSettle();
    expect(indicatorLeft(tester), now);
  });
}
