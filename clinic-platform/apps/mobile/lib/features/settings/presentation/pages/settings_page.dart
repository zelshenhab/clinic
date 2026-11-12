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
                        } on AppException catch (e) {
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
                      onPressed: () => context.go('/clinics'),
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
      ).textTheme.labelSmall?.copyWith(color: AppColors.secondary),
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
        color: selected ? AppColors.lightBlue : AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        code.toUpperCase(),
        style: TextStyle(
          fontWeight: FontWeight.w800,
          color: selected ? AppColors.blue : AppColors.secondary,
        ),
      ),
    ),
    title: Text(
      label,
      style: const TextStyle(
        color: AppColors.text,
        fontWeight: FontWeight.w600,
      ),
    ),
    trailing: Icon(
      selected ? PhosphorIconsFill.checkCircle : PhosphorIconsRegular.circle,
      color: selected ? AppColors.blue : AppColors.border,
    ),
  );
}
