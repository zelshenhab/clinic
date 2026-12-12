import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../widgets/liquid_glass.dart';

/// Brand colours that look the same in light and dark mode.
abstract final class AppColors {
  static const blue = Color(0xFF1F66E5),
      darkBlue = Color(0xFF0B2B5B),
      teal = Color(0xFF0FA89A),
      success = Color(0xFF16A34A),
      danger = Color(0xFFE5484D);
  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1F66E5), Color(0xFF1189C9), Color(0xFF0FA89A)],
  );
}

/// Neutral surfaces and text that change with the theme. Read them with
/// `context.palette`.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.isDark,
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.text,
    required this.secondary,
    required this.border,
    required this.primary,
    required this.primarySoft,
    required this.shadow,
  });
  final bool isDark;
  final Color background,
      surface,
      surfaceMuted,
      text,
      secondary,
      border,
      primary,
      primarySoft,
      shadow;

  static const light = AppPalette(
    isDark: false,
    background: Color(0xFFF4F7FB),
    surface: Colors.white,
    surfaceMuted: Color(0xFFEDF1F7),
    text: Color(0xFF0F1D35),
    secondary: Color(0xFF5E6E87),
    border: Color(0xFFE3E9F2),
    primary: AppColors.blue,
    primarySoft: Color(0xFFEAF1FE),
    shadow: Color(0x140B2B5B),
  );

  static const dark = AppPalette(
    isDark: true,
    background: Color(0xFF0A111E),
    surface: Color(0xFF131C2C),
    surfaceMuted: Color(0xFF1B2638),
    text: Color(0xFFE9EEF7),
    secondary: Color(0xFF97A6BD),
    border: Color(0xFF233046),
    primary: Color(0xFF4A88F7),
    primarySoft: Color(0xFF1A2B4B),
    shadow: Color(0x66000000),
  );

  /// iPhone variants follow the iOS system grouped colours.
  static const iosLight = AppPalette(
    isDark: false,
    background: Color(0xFFF2F2F7),
    surface: Colors.white,
    surfaceMuted: Color(0xFFE9E9EE),
    text: Color(0xFF0B0B0F),
    secondary: Color(0xFF6C6C72),
    border: Color(0xFFE3E3E8),
    primary: AppColors.blue,
    primarySoft: Color(0xFFE8EFFD),
    shadow: Color(0x12000000),
  );

  static const iosDark = AppPalette(
    isDark: true,
    background: Colors.black,
    surface: Color(0xFF1C1C1E),
    surfaceMuted: Color(0xFF2C2C2E),
    text: Colors.white,
    secondary: Color(0xFF98989F),
    border: Color(0xFF38383A),
    primary: Color(0xFF4A88F7),
    primarySoft: Color(0xFF16284A),
    shadow: Color(0x80000000),
  );

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      isDark: t < .5 ? isDark : other.isDark,
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceMuted: mix(surfaceMuted, other.surfaceMuted),
      text: mix(text, other.text),
      secondary: mix(secondary, other.secondary),
      border: mix(border, other.border),
      primary: mix(primary, other.primary),
      primarySoft: mix(primarySoft, other.primarySoft),
      shadow: mix(shadow, other.shadow),
    );
  }
}

extension AppPaletteContext on BuildContext {
  /// iPhone gets the iOS 26 Liquid Glass navigation layer.
  bool get useGlass => Theme.of(this).platform == TargetPlatform.iOS;

  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}

/// A soft background with a saturated foreground, used for icon tiles and
/// badges. Use [bg] and [fg] so the tone adapts to dark mode.
class AppTone {
  const AppTone(this._soft, this.color);
  final Color _soft;

  /// The saturated brand colour of this tone (same in both themes).
  final Color color;

  Color _shift(double lightness, double saturation) {
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withLightness((hsl.lightness + lightness).clamp(0, 1))
        .withSaturation((hsl.saturation + saturation).clamp(0, 1))
        .toColor();
  }

  Color bg(BuildContext context) {
    final p = context.palette;
    return p.isDark
        ? Color.alphaBlend(color.withValues(alpha: .2), p.surface)
        : _soft;
  }

  Color fg(BuildContext context) =>
      context.palette.isDark ? _shift(.16, 0) : color;

  /// Vivid "app icon" gradient: lighter top-left, deeper bottom-right.
  LinearGradient get gradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [_shift(.14, .04), color, _shift(-.08, .02)],
    stops: const [0, .55, 1],
  );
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

/// Status-bar icons that stay readable on the current background.
SystemUiOverlayStyle overlayStyleFor(Brightness brightness) =>
    (brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark)
        .copyWith(statusBarColor: Colors.transparent);

abstract final class AppSpacing {
  static const double xs = 4, sm = 8, md = 16, lg = 24, xl = 32, xxl = 48;
}

abstract final class AppRadius {
  static const double card = 20, control = 14, tile = 14;
}

ThemeData clinicTheme([Brightness brightness = Brightness.light]) {
  final ios = defaultTargetPlatform == TargetPlatform.iOS;
  // iPhone uses the system font (SF Pro) so the app feels native there.
  final font = ios ? 'CupertinoSystemText' : 'Manrope';
  final dark = brightness == Brightness.dark;
  final p = ios
      ? (dark ? AppPalette.iosDark : AppPalette.iosLight)
      : (dark ? AppPalette.dark : AppPalette.light);
  final pill = ios
      ? const StadiumBorder()
      : RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
        );
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.blue,
    brightness: brightness,
    primary: dark ? const Color(0xFF3B7BF0) : AppColors.blue,
    onPrimary: Colors.white,
    secondary: AppColors.teal,
    surface: p.surface,
    onSurface: p.text,
    error: AppColors.danger,
  );
  final buttonText = TextStyle(
    fontFamily: font,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    letterSpacing: .1,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    extensions: [p],
    fontFamily: font,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.background,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
    textTheme: TextTheme(
      headlineLarge: TextStyle(
        fontSize: 30,
        fontWeight: FontWeight.w800,
        letterSpacing: -.8,
        height: 1.15,
        color: p.text,
      ),
      headlineMedium: TextStyle(
        fontSize: 25,
        fontWeight: FontWeight.w800,
        letterSpacing: -.5,
        height: 1.2,
        color: p.text,
      ),
      titleLarge: TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w800,
        letterSpacing: -.2,
        color: p.text,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: p.text,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: p.text,
      ),
      bodyLarge: TextStyle(fontSize: 16, height: 1.5, color: p.text),
      bodyMedium: TextStyle(fontSize: 14, height: 1.45, color: p.secondary),
      bodySmall: TextStyle(fontSize: 12.5, height: 1.4, color: p.secondary),
      labelLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      labelSmall: TextStyle(
        fontSize: 10.5,
        fontWeight: FontWeight.w800,
        letterSpacing: .8,
        color: p.primary,
      ),
    ),
    actionIconTheme: ActionIconThemeData(
      backButtonIconBuilder: (_) =>
          const Icon(PhosphorIconsBold.caretLeft, size: 22),
      closeButtonIconBuilder: (_) => const Icon(PhosphorIconsBold.x, size: 22),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: p.text),
    ),
    appBarTheme: AppBarTheme(
      systemOverlayStyle: overlayStyleFor(brightness),
      backgroundColor: p.background,
      surfaceTintColor: Colors.transparent,
      foregroundColor: p.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: ios,
      toolbarHeight: 60,
      titleSpacing: 20,
      titleTextStyle: TextStyle(
        fontFamily: font,
        fontSize: ios ? 17 : 18,
        fontWeight: ios ? FontWeight.w700 : FontWeight.w800,
        color: p.text,
      ),
    ),
    cardTheme: CardThemeData(
      color: p.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: ios ? BorderSide.none : BorderSide(color: p.border),
      ),
    ),
    dividerTheme: DividerThemeData(color: p.border, space: 1),
    listTileTheme: ListTileThemeData(
      iconColor: p.text,
      titleTextStyle: TextStyle(
        fontFamily: font,
        fontSize: 15.5,
        fontWeight: FontWeight.w600,
        color: p.text,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surface,
      labelStyle: TextStyle(color: p.secondary),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        borderSide: BorderSide(color: p.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        borderSide: ios ? BorderSide.none : BorderSide(color: p.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        borderSide: const BorderSide(color: AppColors.blue, width: 1.6),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: p.primarySoft,
      height: 68,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 24,
          color: states.contains(WidgetState.selected)
              ? p.primary
              : p.secondary,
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
              ? p.primary
              : p.secondary,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: pill,
        textStyle: buttonText,
        elevation: 0,
        // Prominent glass on iPhone: a light rim and sheen over the tint.
        backgroundBuilder: ios
            // Clipped to the capsule so the sheen never shows past the
            // rounded ends as a grey rectangle.
            ? (context, states, child) => ClipPath(
                clipper: const ShapeBorderClipper(shape: StadiumBorder()),
                child: CustomPaint(
                  foregroundPainter: states.contains(WidgetState.disabled)
                      ? null
                      : GlassRimPainter(radius: 999, dark: dark, tinted: true),
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      shape: const StadiumBorder(),
                      gradient: states.contains(WidgetState.disabled)
                          ? null
                          : glassSheen(dark: dark, tinted: true),
                    ),
                    child: child,
                  ),
                ),
              )
            : null,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: pill,
        foregroundColor: p.text,
        side: ios ? BorderSide.none : BorderSide(color: p.border, width: 1.4),
        // iPhone: the iOS grey "bordered" capsule, which stays visible on
        // white cards (clear glass would disappear there).
        backgroundColor: ios ? p.surfaceMuted : null,
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: p.primary,
        textStyle: buttonText.copyWith(fontSize: 14),
        shape: pill,
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: p.surface,
      selectedColor: AppColors.blue,
      checkmarkColor: Colors.white,
      side: ios ? BorderSide.none : BorderSide(color: p.border),
      shape: ios
          ? const StadiumBorder()
          : RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      labelStyle: TextStyle(
        fontFamily: font,
        fontWeight: FontWeight.w700,
        color: p.text,
      ),
      secondaryLabelStyle: TextStyle(
        fontFamily: font,
        fontWeight: FontWeight.w700,
        color: Colors.white,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ios ? 32 : 26),
      ),
      titleTextStyle: TextStyle(
        fontFamily: font,
        fontSize: 20,
        fontWeight: FontWeight.w800,
        color: p.text,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(ios ? 36 : 28),
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? p.surfaceMuted : AppColors.darkBlue,
      contentTextStyle: TextStyle(
        fontFamily: font,
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
      shape: ios
          ? const StadiumBorder()
          : RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: p.primary,
      linearTrackColor: p.primarySoft,
    ),
  );
}
