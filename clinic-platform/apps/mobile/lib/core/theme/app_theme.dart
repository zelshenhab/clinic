import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

abstract final class AppColors {
  static const blue = Color(0xFF1F66E5),
      darkBlue = Color(0xFF0B2B5B),
      lightBlue = Color(0xFFEAF1FE),
      teal = Color(0xFF0FA89A),
      background = Color(0xFFF4F7FB),
      text = Color(0xFF0F1D35),
      secondary = Color(0xFF5E6E87),
      border = Color(0xFFE3E9F2),
      success = Color(0xFF16A34A),
      danger = Color(0xFFE5484D);
  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1F66E5), Color(0xFF1189C9), Color(0xFF0FA89A)],
  );
}

// A soft background with a saturated foreground, used for icon tiles and badges.
class AppTone {
  const AppTone(this.background, this.foreground);
  final Color background, foreground;
  static const blue = AppTone(Color(0xFFEAF1FE), Color(0xFF1F66E5)),
      teal = AppTone(Color(0xFFE3F6F3), Color(0xFF0E9586)),
      rose = AppTone(Color(0xFFFDECEE), Color(0xFFE0465A)),
      violet = AppTone(Color(0xFFF1ECFE), Color(0xFF7448D8)),
      amber = AppTone(Color(0xFFFFF3E2), Color(0xFFD9770F)),
      sky = AppTone(Color(0xFFE6F4FC), Color(0xFF1784C7)),
      pink = AppTone(Color(0xFFFDEDF5), Color(0xFFD1437F)),
      slate = AppTone(Color(0xFFEEF1F6), Color(0xFF4A5A75)),
      indigo = AppTone(Color(0xFFECEEFE), Color(0xFF4652E0)),
      green = AppTone(Color(0xFFE6F6EC), Color(0xFF17924A));
}

abstract final class AppSpacing {
  static const double xs = 4, sm = 8, md = 16, lg = 24, xl = 32, xxl = 48;
}

abstract final class AppRadius {
  static const double card = 20, control = 14, tile = 14;
}

ThemeData clinicTheme() {
  const font = 'Manrope';
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.blue,
    primary: AppColors.blue,
    secondary: AppColors.teal,
    surface: Colors.white,
    error: AppColors.danger,
  );
  final control = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadius.control),
  );
  const buttonText = TextStyle(
    fontFamily: font,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    letterSpacing: .1,
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: font,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    textTheme: const TextTheme(
      headlineLarge: TextStyle(
        fontSize: 30,
        fontWeight: FontWeight.w800,
        letterSpacing: -.8,
        height: 1.15,
        color: AppColors.text,
      ),
      headlineMedium: TextStyle(
        fontSize: 25,
        fontWeight: FontWeight.w800,
        letterSpacing: -.5,
        height: 1.2,
        color: AppColors.text,
      ),
      titleLarge: TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w800,
        letterSpacing: -.2,
        color: AppColors.text,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: AppColors.text,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: AppColors.text,
      ),
      bodyLarge: TextStyle(fontSize: 16, height: 1.5, color: AppColors.text),
      bodyMedium: TextStyle(
        fontSize: 14,
        height: 1.45,
        color: AppColors.secondary,
      ),
      bodySmall: TextStyle(
        fontSize: 12.5,
        height: 1.4,
        color: AppColors.secondary,
      ),
      labelLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      labelSmall: TextStyle(
        fontSize: 10.5,
        fontWeight: FontWeight.w800,
        letterSpacing: .8,
        color: AppColors.blue,
      ),
    ),
    actionIconTheme: ActionIconThemeData(
      backButtonIconBuilder: (_) =>
          const Icon(PhosphorIconsBold.caretLeft, size: 22),
      closeButtonIconBuilder: (_) => const Icon(PhosphorIconsBold.x, size: 22),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: AppColors.text),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      foregroundColor: AppColors.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      toolbarHeight: 60,
      titleSpacing: 20,
      titleTextStyle: TextStyle(
        fontFamily: font,
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: AppColors.text,
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.border, space: 1),
    listTileTheme: const ListTileThemeData(
      iconColor: AppColors.text,
      titleTextStyle: TextStyle(
        fontFamily: font,
        fontSize: 15.5,
        fontWeight: FontWeight.w600,
        color: AppColors.text,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      labelStyle: const TextStyle(color: AppColors.secondary),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        borderSide: const BorderSide(color: AppColors.blue, width: 1.6),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.lightBlue,
      height: 68,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 24,
          color: states.contains(WidgetState.selected)
              ? AppColors.blue
              : AppColors.secondary,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: font,
          fontSize: 11.5,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w600,
          color: states.contains(WidgetState.selected)
              ? AppColors.blue
              : AppColors.secondary,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: control,
        textStyle: buttonText,
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: control,
        foregroundColor: AppColors.text,
        side: const BorderSide(color: AppColors.border, width: 1.4),
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.blue,
        textStyle: buttonText.copyWith(fontSize: 14),
        shape: control,
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: AppColors.blue,
      checkmarkColor: Colors.white,
      side: const BorderSide(color: AppColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      labelStyle: const TextStyle(
        fontFamily: font,
        fontWeight: FontWeight.w700,
        color: AppColors.text,
      ),
      secondaryLabelStyle: const TextStyle(
        fontFamily: font,
        fontWeight: FontWeight.w700,
        color: Colors.white,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      titleTextStyle: const TextStyle(
        fontFamily: font,
        fontSize: 20,
        fontWeight: FontWeight.w800,
        color: AppColors.text,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.darkBlue,
      contentTextStyle: const TextStyle(
        fontFamily: font,
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.blue,
      linearTrackColor: AppColors.lightBlue,
    ),
  );
}
