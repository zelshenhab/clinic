# Design system and motion

The patient app and the dashboard share one identity: the Manrope typeface (OFL, bundled in `apps/mobile/assets/fonts` and `apps/dashboard/public/fonts`), a blue-to-teal gradient, and glossy gradient icon tiles (`AppIconTile` is vivid — gradient, white icon, top sheen, coloured shadow — at 40px and up, and a soft tint below 40px so dense lists stay calm; pass `vivid:` to override).

## Mobile (Flutter)

- Tokens: `lib/core/theme/app_theme.dart` (`AppColors`, `AppTone`, `AppRadius`, the theme) and `lib/core/theme/medical_icons.dart` (Phosphor duotone icons and tones for specialties and services).
- Shared widgets: `lib/core/widgets/app_components.dart` (`AppCard`, `AppIconTile`, `AppBadge`, `AppMeta`, `AppSectionHeader`, `AppButton`, empty and error states) and `lib/core/widgets/schedule_pickers.dart` (day strip and time chips used by booking and rescheduling).
- Motion (`lib/core/widgets/motion.dart`):
  - `AppEntrance`: fades and lifts content in; staggered by `index` in lists.
  - `AppPressScale`: press feedback on tappable cards.
  - `AppStateSwitcher`: cross-fades between loading, error and content.
  - `AppPopIn`: the booking success mark.
  - Durations and curves live in `AppMotion`. Every effect is skipped when the device requests reduced motion.
- Launcher icons are generated from `assets/icon/background.svg` and `assets/icon/symbol.svg` for iOS, plus Android legacy and adaptive sizes.

## Dashboard (React)

- CSS variables in `src/style.css` (`--blue`, `--teal`, `--ink`, `--gradient`, …). Status and chart colours come from `src/utils/chartColors.js`, so a status has the same colour on chips and charts.
- Motion: page fade on navigation, dialog and toast entrances, and hover feedback on the board. All animation is disabled under `prefers-reduced-motion`.

## Light and dark mode

- The patient picks **System / Light / Dark** in Settings → «Оформление»; the choice is saved in preferences (`ThemeCubit`, key `theme`) like the app language.
- Brand colours that never change live in `AppColors` (`blue`, `teal`, `danger`, `success`, `heroGradient`). Everything that depends on the theme — background, card surface, text, secondary text, borders, link/accent blue, shadows — comes from `context.palette` (`AppPalette.light` / `AppPalette.dark`). Do not hard-code `Colors.white` for surfaces.
- Tones (`AppTone.blue`, `AppTone.rose`, …) adapt automatically: use `tone.bg(context)` and `tone.fg(context)`; `tone.gradient` is the vivid icon-tile fill in both themes.
- Status-bar icons follow the theme via `overlayStyleFor`.

## Specialty icons

`specialtyVisual(iconKey, name)` uses the stored icon key first; when a specialty has no key (for example when synced from 1C) it picks an icon and colour from the specialty name (кардио → heart, невро → brain, педиатр → baby, стомат → tooth, УЗИ/МРТ → scan, ЛОР → ear, …), falling back to the stethoscope.

## iPhone: Liquid Glass (iOS 26 style)

On iOS only (`context.useGlass`), the app follows Apple's iOS 26 design. Android keeps the Material look above.

- **Navigation layer is glass** (`lib/core/widgets/liquid_glass.dart`): `LiquidGlass` = backdrop blur + saturation boost + translucent fill + a light-catching rim (`GlassRimPainter`) and top sheen. Used by the floating tab bar (content scrolls underneath it), the round header buttons (`GlassIconButton`) and the back button on every `AppScaffold` page. The main header is frosted so content blurs as it scrolls under it.
- **Content stays solid**, as Apple recommends: cards are flat white cells on the iOS grouped background (`AppPalette.iosLight` / `iosDark`), with no borders or shadows.
- **Buttons are capsules**: primary buttons are tinted "prominent glass" (rim + sheen over the brand blue), outlined buttons are clear glass, and chips and snack bars are capsules.
- **System font**: iPhone uses SF Pro (`CupertinoSystemText`); Android keeps Manrope.
- Lists inside the tab shell use `scrollInsets(context, …)` so they start below the frosted header and end above the glass tab bar.
