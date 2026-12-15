import 'package:flutter/material.dart';
import '../widgets/doctor_extras.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/catalog_detail_page.dart';
import '../../../../core/widgets/app_components.dart';
import '../../../../core/widgets/catalog_image.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/catalog_format.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/doctor_detail.dart';
import '../bloc/doctor_detail_cubit.dart';
import '../../../services/presentation/widgets/service_card.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

class DoctorDetailPage extends StatelessWidget {
  const DoctorDetailPage({
    super.key,
    required this.clinicId,
    required this.id,
    this.serviceId,
  });
  final String clinicId, id;
  final String? serviceId;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!,
        locale = Localizations.localeOf(context).languageCode;
    return CatalogDetailPage<DoctorDetail, DoctorDetailCubit>(
      clinicId: clinicId,
      title: t.viewProfile,
      load: (c, l) => c.get(clinicId, id, l),
      bottomBar: (data) => Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Scale down rather than truncate on narrow screens.
                if (data.doctor.startingPrice != null)
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      t.priceFrom(rub(data.doctor.startingPrice!, locale)),
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: context.palette.text,
                      ),
                    ),
                  ),
                const SizedBox(height: 4),
                // Not in a FittedBox: the label's Flexible needs a bounded width.
                NextSlotLabel(doctorId: id, short: true),
              ],
            ),
          ),
          const SizedBox(width: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
            onPressed: () => context.push(
              Uri(
                path: '/booking',
                queryParameters: {'doctorId': id, 'serviceId': ?serviceId},
              ).toString(),
            ),
            icon: const Icon(PhosphorIconsBold.calendarPlus, size: 18),
            label: Text(t.book),
          ),
        ],
      ),
      content: (data) {
        final languages = data.languages
            .map(
              (code) => switch (code) {
                'ru' => t.russian,
                'en' => t.english,
                _ => code,
              },
            )
            .join(', ');
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Hero(
                        tag: 'doctor-photo-${data.doctor.id}',
                        child: CatalogImage(
                          url: data.doctor.photoUrl,
                          asset: 'assets/images/doctor.svg',
                          label: t.demoAvatar,
                          height: 124,
                          width: 104,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              localized(data.doctor.name, locale),
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              localized(data.doctor.title, locale),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            if (data.doctor.rating != null) ...[
                              const SizedBox(height: 8),
                              RatingBadge(
                                rating: data.doctor.rating,
                                count: data.doctor.reviewCount,
                              ),
                            ],
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final s in data.doctor.specialties)
                                  InkWell(
                                    borderRadius: BorderRadius.circular(999),
                                    onTap: () =>
                                        context.push('/specialties/${s.id}'),
                                    child: AppBadge(
                                      label: localized(s.name, locale),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (data.doctor.experienceYears != null)
                        _Stat(
                          icon: PhosphorIconsDuotone.briefcase,
                          tone: AppTone.blue,
                          text: t.yearsExperience(data.doctor.experienceYears!),
                        ),
                      if (data.doctor.startingPrice != null)
                        _Stat(
                          icon: PhosphorIconsDuotone.wallet,
                          tone: AppTone.amber,
                          text: t.priceFrom(
                            rub(data.doctor.startingPrice!, locale),
                          ),
                        ),
                    ],
                  ),
                  if (languages.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    AppMeta(
                      icon: PhosphorIconsBold.translate,
                      label: languages,
                    ),
                  ],
                ],
              ),
            ),
            // One grouped "about" card instead of three separate boxes.
            Builder(
              builder: (context) {
                final sections = [
                  (
                    t.biography,
                    PhosphorIconsDuotone.identificationCard,
                    AppTone.teal,
                    localized(data.biography, locale),
                  ),
                  (
                    t.education,
                    PhosphorIconsDuotone.graduationCap,
                    AppTone.indigo,
                    localized(data.education, locale),
                  ),
                  (
                    t.qualifications,
                    PhosphorIconsDuotone.certificate,
                    AppTone.amber,
                    localized(data.qualifications, locale),
                  ),
                ].where((s) => s.$4.isNotEmpty).toList();
                if (sections.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 6,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final (i, (title, icon, tone, text))
                            in sections.indexed) ...[
                          if (i > 0) const Divider(indent: 46),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppIconTile(icon: icon, tone: tone, size: 34),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        title,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodySmall,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        text,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyLarge
                                            ?.copyWith(height: 1.35),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 14),
            AppCard(
              child: Row(
                children: [
                  const AppIconTile(
                    icon: PhosphorIconsDuotone.hospital,
                    tone: AppTone.teal,
                    size: 44,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          localized(data.clinic.name, locale),
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 2),
                        AppMeta(
                          icon: PhosphorIconsBold.mapPin,
                          label: localized(data.clinic.address, locale),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            AppSectionHeader(
              title: t.doctorServices,
              action: t.seeAll,
              onAction: () => context.push('/services?doctorId=$id'),
            ),
            if (data.services.items.isEmpty)
              AppEmptyState(title: t.noSearchResults)
            else
              ...data.services.items.map(
                (s) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: ServiceCard(service: s, doctorId: id),
                ),
              ),
            AppSectionHeader(title: t.scheduleOverview),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (data.schedules.isEmpty)
                    Text(t.noSchedule)
                  else
                    for (final (i, s) in data.schedules.indexed) ...[
                      if (i > 0) const Divider(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              toBeginningOfSentenceCase(
                                scheduleDay(s.weekday, locale),
                                locale,
                              ),
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                          AppBadge(
                            label:
                                '${s.start.substring(0, 5)}–${s.end.substring(0, 5)}',
                            tone: AppTone.teal,
                          ),
                        ],
                      ),
                    ],
                  const SizedBox(height: 14),
                  AppMeta(
                    icon: PhosphorIconsBold.info,
                    label: t.scheduleDisclaimer,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        );
      },
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.tone, required this.text});
  final IconData icon;
  final AppTone tone;
  final String text;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: tone.bg(context),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PhosphorIcon(
              icon,
              size: 20,
              color: tone.fg(context),
              duotoneSecondaryColor: tone.fg(context),
              duotoneSecondaryOpacity: .3,
            ),
            const SizedBox(height: 6),
            Text(
              text,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: context.palette.text,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
