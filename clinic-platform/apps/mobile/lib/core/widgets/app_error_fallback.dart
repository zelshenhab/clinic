import 'package:flutter/material.dart';

/// Shown in place of a widget that failed to build in release builds, instead
/// of Flutter's grey box. Kept dependency-free so it can never fail itself.
class AppErrorFallback extends StatelessWidget {
  const AppErrorFallback({super.key});
  @override
  Widget build(BuildContext context) {
    final ru = Localizations.maybeLocaleOf(context)?.languageCode != 'en';
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: Text(
            ru
                ? 'Не удалось показать этот раздел.\nПотяните вниз или откройте экран снова.'
                : 'This section could not be shown.\nPull to refresh or reopen the screen.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: Color(0xFF6C6C72)),
          ),
        ),
      ),
    );
  }
}
