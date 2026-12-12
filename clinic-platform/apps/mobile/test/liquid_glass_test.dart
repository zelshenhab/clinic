import 'package:clinic_mobile/core/localization/app_localizations.dart';
import 'package:clinic_mobile/core/theme/app_theme.dart';
import 'package:clinic_mobile/core/widgets/app_bottom_bar.dart';
import 'package:clinic_mobile/core/widgets/app_components.dart';
import 'package:clinic_mobile/core/widgets/liquid_glass.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const items = [
  AppBottomBarItem(icon: Icons.home, selectedIcon: Icons.home, label: 'Home'),
  AppBottomBarItem(icon: Icons.person, selectedIcon: Icons.person, label: 'Me'),
];

Widget app(Widget home) => MaterialApp(
  theme: clinicTheme(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

Widget bar() => Scaffold(
  bottomNavigationBar: AppBottomBar(
    items: items,
    selected: 0,
    onSelect: (_) {},
  ),
);

void main() {
  testWidgets(
    'iPhone tab bar is Liquid Glass',
    (tester) async {
      await tester.pumpWidget(app(bar()));
      expect(find.byType(LiquidGlass), findsOneWidget);
      expect(find.byType(BackdropFilter), findsWidgets);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'Android keeps the solid tab bar',
    (tester) async {
      await tester.pumpWidget(app(bar()));
      expect(find.byType(LiquidGlass), findsNothing);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'iPhone pages get a glass back button that pops',
    (tester) async {
      await tester.pumpWidget(
        app(
          Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        const AppScaffold(title: 'Inner', child: Text('inner')),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.byType(GlassIconButton), findsOneWidget);
      await tester.tap(find.byType(GlassIconButton));
      await tester.pumpAndSettle();
      expect(find.text('inner'), findsNothing);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'iPhone uses the system font and iOS grouped colours',
    (tester) async {
      late ThemeData theme;
      await tester.pumpWidget(
        app(
          Builder(
            builder: (context) {
              theme = Theme.of(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(theme.textTheme.bodyLarge?.fontFamily, 'CupertinoSystemText');
      expect(theme.extension<AppPalette>(), AppPalette.iosLight);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}
