import 'package:clinic_mobile/core/theme/app_theme.dart';
import 'package:clinic_mobile/features/settings/presentation/bloc/theme_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

void main() {
  test('theme choice defaults to system and is remembered', () async {
    final preferences = MemoryPreferences();
    final cubit = ThemeCubit(preferences);
    expect(cubit.state, ThemeMode.system);

    await cubit.select(ThemeMode.dark);
    expect(cubit.state, ThemeMode.dark);
    expect(ThemeCubit(preferences).state, ThemeMode.dark);

    await cubit.select(ThemeMode.light);
    expect(ThemeCubit(preferences).state, ThemeMode.light);
    await cubit.close();
  });

  testWidgets('palette and tones follow the active theme', (tester) async {
    late AppPalette palette;
    late Color toneBg;
    Widget app(Brightness b) => MaterialApp(
      theme: clinicTheme(b),
      home: Builder(
        builder: (context) {
          palette = context.palette;
          toneBg = AppTone.blue.bg(context);
          return const SizedBox();
        },
      ),
    );

    await tester.pumpWidget(app(Brightness.light));
    expect(palette.isDark, isFalse);
    final lightBg = toneBg;

    await tester.pumpWidget(app(Brightness.dark));
    await tester.pumpAndSettle();
    expect(palette.isDark, isTrue);
    expect(palette.surface, AppPalette.dark.surface);
    expect(toneBg, isNot(lightBg));
  });
}
