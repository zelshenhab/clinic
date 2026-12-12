import 'package:clinic_mobile/core/theme/app_theme.dart';
import 'package:clinic_mobile/core/theme/medical_icons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

void main() {
  test('stored icon key wins over the name', () {
    expect(specialtyVisual('heart', {'ru': 'Терапия'}).tone, AppTone.rose);
  });

  test('specialties synced without a key get an icon from their name', () {
    expect(
      specialtyVisual('', {'ru': 'Кардиология'}).icon,
      PhosphorIconsDuotone.heartbeat,
    );
    expect(
      specialtyVisual('', {'en': 'Pediatrics'}).icon,
      PhosphorIconsDuotone.baby,
    );
    expect(specialtyVisual('', {'ru': 'УЗИ-диагностика'}).tone, AppTone.indigo);
    expect(specialtyVisual('', {'ru': 'ЛОР'}).icon, PhosphorIconsDuotone.ear);
  });

  test('prefixes only match the start of a word', () {
    // "колоректальная" contains "лор" but is not ENT.
    expect(
      specialtyVisual('', {'ru': 'Колоректальная хирургия'}).icon,
      PhosphorIconsDuotone.firstAidKit,
    );
    expect(
      specialtyVisual('', {'ru': 'Неизвестное'}).icon,
      PhosphorIconsDuotone.stethoscope,
    );
  });

  test('tones adapt to dark mode', () {
    expect(AppPalette.dark.isDark, isTrue);
    expect(AppPalette.light.surface, isNot(AppPalette.dark.surface));
  });
}
