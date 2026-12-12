import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/app_components.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/catalog_format.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/medical_icons.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../../core/widgets/motion.dart';
import '../../domain/entities/specialty.dart';

class SpecialtyCard extends StatelessWidget {
  const SpecialtyCard({super.key, required this.specialty});
  final Specialty specialty;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!,
        locale = Localizations.localeOf(context).languageCode;
    return AppPressScale(
      child: AppCard(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => context.push('/specialties/${specialty.id}'),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIconTile(
                icon: specialtyVisual(specialty.icon, specialty.name).icon,
                tone: specialtyVisual(specialty.icon, specialty.name).tone,
                size: 52,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      localized(specialty.name, locale),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      localized(specialty.description, locale),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          PhosphorIconsBold.stethoscope,
                          size: 14,
                          color: specialtyVisual(
                            specialty.icon,
                            specialty.name,
                          ).tone.fg(context),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            t.specialtyDoctorCount(specialty.doctorCount),
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: specialtyVisual(
                                    specialty.icon,
                                    specialty.name,
                                  ).tone.fg(context),
                                  letterSpacing: .2,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(
                PhosphorIconsBold.caretRight,
                size: 18,
                color: context.palette.secondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
