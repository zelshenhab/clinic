import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/app_components.dart';
import '../../../../core/widgets/catalog_image.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/catalog_format.dart';
import '../../../../core/theme/app_theme.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../../core/widgets/motion.dart';
import '../../domain/entities/doctor.dart';

class DoctorCard extends StatelessWidget {
  const DoctorCard({super.key, required this.doctor, this.serviceId});
  final Doctor doctor;
  final String? serviceId;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!,
        locale = Localizations.localeOf(context).languageCode;
    final profile = Uri(
          path: '/doctors/${doctor.id}',
          queryParameters: {'serviceId': ?serviceId},
        ).toString(),
        booking = Uri(
          path: '/booking',
          queryParameters: {'doctorId': doctor.id, 'serviceId': ?serviceId},
        ).toString();
    return AppPressScale(
      child: AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => context.push(profile),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Hero(
                    tag: 'doctor-photo-${doctor.id}',
                    child: CatalogImage(
                      url: doctor.photoUrl,
                      asset: 'assets/images/doctor.svg',
                      label: t.demoAvatar,
                      height: 96,
                      width: 82,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          localized(doctor.name, locale),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final s in doctor.specialties)
                              AppBadge(
                                label: localized(s.name, locale),
                                tone: AppTone.blue,
                              ),
                          ],
                        ),
                        if (doctor.experienceYears != null) ...[
                          const SizedBox(height: 8),
                          AppMeta(
                            icon: PhosphorIconsBold.briefcase,
                            label: t.yearsExperience(doctor.experienceYears!),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (doctor.startingPrice != null) ...[
              const SizedBox(height: 14),
              Text(
                t.priceFrom(rub(doctor.startingPrice!, locale)),
                style: TextStyle(
                  fontSize: 17,
                  color: context.palette.text,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => context.push(booking),
                    icon: const Icon(PhosphorIconsBold.calendarPlus, size: 18),
                    label: Text(
                      t.bookAppointment,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Tooltip(
                  message: t.viewProfile,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(52, 52),
                    ),
                    onPressed: () => context.push(profile),
                    child: Semantics(
                      label: t.viewProfile,
                      child: const Icon(PhosphorIconsBold.userCircle, size: 22),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
