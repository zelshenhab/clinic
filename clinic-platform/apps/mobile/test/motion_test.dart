import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:clinic_mobile/core/widgets/motion.dart';

Widget host(Widget child, {bool reduce = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduce),
    child: Scaffold(body: child),
  ),
);

double opacityOf(WidgetTester tester, Finder finder) => tester
    .widget<Opacity>(
      find.ancestor(of: finder, matching: find.byType(Opacity)).first,
    )
    .opacity;

void main() {
  testWidgets('entrance fades in, staggers later items and settles opaque', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const Column(
          children: [
            AppEntrance(child: Text('first')),
            AppEntrance(index: 4, child: Text('fifth')),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
    expect(opacityOf(tester, find.text('first')), greaterThan(0));
    expect(
      opacityOf(tester, find.text('fifth')),
      lessThan(opacityOf(tester, find.text('first'))),
    );
    await tester.pumpAndSettle();
    expect(opacityOf(tester, find.text('first')), 1);
    expect(opacityOf(tester, find.text('fifth')), 1);
  });

  testWidgets('reduced motion shows content immediately without wrappers', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const Column(
          children: [
            AppEntrance(child: Text('entry')),
            AppPopIn(child: Text('pop')),
          ],
        ),
        reduce: true,
      ),
    );
    expect(find.byType(Opacity), findsNothing);
    expect(find.text('entry'), findsOneWidget);
    expect(find.text('pop'), findsOneWidget);
  });

  testWidgets('press feedback scales down while held and still delivers taps', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      host(
        Center(
          child: AppPressScale(
            child: TextButton(onPressed: () => taps++, child: const Text('go')),
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('go')),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
      lessThan(1),
    );
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
    expect(taps, 1);
  });

  testWidgets('state switcher cross-fades to the new state at full width', (
    tester,
  ) async {
    Widget view(String state) => host(
      ListView(
        children: [
          AppStateSwitcher(
            state: state,
            child: Container(
              key: ValueKey(state),
              height: 40,
              color: Colors.blue,
            ),
          ),
        ],
      ),
    );
    await tester.pumpWidget(view('loading'));
    await tester.pumpWidget(view('content'));
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.byKey(const ValueKey('loading')), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('loading')), findsNothing);
    expect(
      tester.getSize(find.byKey(const ValueKey('content'))).width,
      tester.getSize(find.byType(ListView)).width,
    );
  });
}
