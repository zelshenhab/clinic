import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../../core/widgets/app_components.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/failure_message.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../clinic_selection/domain/entities/clinic.dart';
import '../bloc/locale_cubit.dart';
import '../bloc/theme_cubit.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, this.clinic});
  final Clinic? clinic;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!,
        clinic = this.clinic,
        locale = Localizations.localeOf(context).languageCode;
    return AppScaffold(
      title: t.settings,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          _SectionLabel(t.themeTitle),
          BlocBuilder<ThemeCubit, ThemeMode>(
            builder: (context, mode) => AppCard(
              padding: const EdgeInsets.all(6),
              child: Row(
                children: [
                  for (final (value, icon, label) in [
                    (
                      ThemeMode.system,
                      PhosphorIconsDuotone.deviceMobile,
                      t.themeSystem,
                    ),
                    (ThemeMode.light, PhosphorIconsDuotone.sun, t.themeLight),
                    (ThemeMode.dark, PhosphorIconsDuotone.moon, t.themeDark),
                  ])
                    Expanded(
                      child: _ThemeOption(
                        icon: icon,
                        label: label,
                        selected: mode == value,
                        onTap: () => context.read<ThemeCubit>().select(value),
                      ),
                    ),
                ],
              ),
            ),
          ),
          _SectionLabel(t.appearanceAndLanguage),
          BlocBuilder<LocaleCubit, String>(
            builder: (context, selected) => AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Column(
                children: [
                  for (final (code, label) in [
                    ('ru', t.russian),
                    ('en', t.english),
                  ]) ...[
                    _LanguageOption(
                      code: code,
                      label: label,
                      selected: selected == code,
                      onTap: () async {
                        try {
                          await context.read<LocaleCubit>().select(code);
                        } catch (error) {
                          final e = AppException.from(error);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(failureMessage(t, e.kind)),
                              ),
                            );
                          }
                        }
                      },
                    ),
                    if (code == 'ru') const Divider(indent: 56),
                  ],
                ],
              ),
            ),
          ),
          if (clinic != null) ...[
            _SectionLabel(t.currentClinic),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const AppIconTile(
                        icon: PhosphorIconsDuotone.hospital,
                        tone: AppTone.teal,
                        size: 48,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              clinic.text(clinic.name, locale),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            AppMeta(
                              icon: PhosphorIconsBold.mapPin,
                              label: clinic.text(clinic.address, locale),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 46),
                      ),
                      onPressed: () => context.push('/clinics'),
                      icon: const Icon(
                        PhosphorIconsBold.arrowsLeftRight,
                        size: 18,
                      ),
                      label: Text(t.switchClinic),
                    ),
                  ),
                ],
              ),
            ),
          ],
          _SectionLabel(t.aboutApp),
          AppCard(
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: AppColors.heroGradient,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(
                    PhosphorIconsBold.heartbeat,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.appTitle,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        t.aboutAppBody,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
    child: Text(
      text.toUpperCase(),
      style: Theme.of(
        context,
      ).textTheme.labelSmall?.copyWith(color: context.palette.secondary),
    ),
  );
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    required this.code,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String code, label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    selected: selected,
    onTap: onTap,
    leading: Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected
            ? context.palette.primarySoft
            : context.palette.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        code.toUpperCase(),
        style: TextStyle(
          fontWeight: FontWeight.w800,
          color: selected ? context.palette.primary : context.palette.secondary,
        ),
      ),
    ),
    title: Text(
      label,
      style: TextStyle(
        color: context.palette.text,
        fontWeight: FontWeight.w600,
      ),
    ),
    trailing: Icon(
      selected ? PhosphorIconsFill.checkCircle : PhosphorIconsRegular.circle,
      color: selected ? context.palette.primary : context.palette.border,
    ),
  );
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.all(2),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          decoration: BoxDecoration(
            color: selected ? p.primarySoft : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? p.primary.withValues(alpha: .45)
                  : Colors.transparent,
            ),
          ),
          child: Column(
            children: [
              PhosphorIcon(
                icon,
                size: 24,
                color: selected ? p.primary : p.secondary,
                duotoneSecondaryColor: selected ? p.primary : p.secondary,
                duotoneSecondaryOpacity: .3,
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? p.primary : p.secondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
