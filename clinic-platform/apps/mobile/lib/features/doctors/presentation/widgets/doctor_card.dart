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
import 'doctor_extras.dart';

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
                        if (doctor.rating != null) ...[
                          const SizedBox(height: 6),
                          RatingBadge(
                            rating: doctor.rating,
                            count: doctor.reviewCount,
                          ),
                        ],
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
            const SizedBox(height: 14),
            // Price and the earliest free time side by side; wraps when narrow.
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (doctor.startingPrice != null)
                  Text(
                    t.priceFrom(rub(doctor.startingPrice!, locale)),
                    style: TextStyle(
                      fontSize: 17,
                      color: context.palette.text,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                NextSlotLabel(doctorId: doctor.id),
              ],
            ),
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

/// Compact doctor card for horizontal carousels (home page).
class DoctorTile extends StatelessWidget {
  const DoctorTile({super.key, required this.doctor, this.width = 272});
  final Doctor doctor;
  final double width;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!,
        locale = Localizations.localeOf(context).languageCode,
        specialty = doctor.specialties.isEmpty
            ? null
            : localized(doctor.specialties.first.name, locale);
    return SizedBox(
      width: width,
      child: AppPressScale(
        child: AppCard(
          padding: EdgeInsets.zero,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.card),
            onTap: () => context.push('/doctors/${doctor.id}'),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Hero(
                        tag: 'doctor-photo-${doctor.id}',
                        child: CatalogImage(
                          url: doctor.photoUrl,
                          asset: 'assets/images/doctor.svg',
                          label: t.demoAvatar,
                          height: 76,
                          width: 66,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              localized(doctor.name, locale),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(
                                context,
                              ).textTheme.titleSmall?.copyWith(height: 1.25),
                            ),
                            if (specialty != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                specialty,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: context.palette.primary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                            const SizedBox(height: 6),
                            if (doctor.rating != null)
                              RatingBadge(
                                rating: doctor.rating,
                                count: doctor.reviewCount,
                                compact: true,
                              )
                            else if (doctor.experienceYears != null)
                              AppMeta(
                                icon: PhosphorIconsBold.briefcase,
                                label: t.yearsExperience(
                                  doctor.experienceYears!,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Spacer(),
                  NextSlotLabel(doctorId: doctor.id),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      if (doctor.startingPrice != null)
                        Expanded(
                          child: Text(
                            t.priceFrom(rub(doctor.startingPrice!, locale)),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              color: context.palette.text,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        )
                      else
                        const Spacer(),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                        ),
                        onPressed: () => context.push(
                          Uri(
                            path: '/booking',
                            queryParameters: {'doctorId': doctor.id},
                          ).toString(),
                        ),
                        child: Text(t.book),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
