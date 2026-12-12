import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/catalog_detail_page.dart';
import '../../../../core/widgets/app_components.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/catalog_format.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/service_detail.dart';
import '../bloc/service_detail_cubit.dart';
import '../../../../core/theme/medical_icons.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../doctors/presentation/widgets/doctor_card.dart';

class ServiceDetailPage extends StatelessWidget {
  const ServiceDetailPage({
    super.key,
    required this.clinicId,
    required this.id,
    this.doctorId,
  });
  final String clinicId, id;
  final String? doctorId;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!,
        locale = Localizations.localeOf(context).languageCode;
    return CatalogDetailPage<ServiceDetail, ServiceDetailCubit>(
      clinicId: clinicId,
      title: t.serviceDetails,
      load: (c, l) => c.get(clinicId, id, l),
      content: (data) {
        final visual = serviceVisual(data.service.categoryKey),
            booking = Uri(
              path: '/booking',
              queryParameters: {'serviceId': id, 'doctorId': ?doctorId},
            ).toString();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      AppIconTile(
                        icon: visual.icon,
                        tone: visual.tone,
                        size: 56,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppBadge(
                              label: localized(data.service.category, locale),
                              tone: visual.tone,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              localized(data.service.name, locale),
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(localized(data.service.description, locale)),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _Fact(
                        icon: PhosphorIconsDuotone.wallet,
                        tone: AppTone.amber,
                        label: t.price,
                        value: rub(data.service.price, locale),
                      ),
                      const SizedBox(width: 10),
                      _Fact(
                        icon: PhosphorIconsDuotone.clock,
                        tone: AppTone.blue,
                        label: t.duration,
                        value: t.serviceDuration(data.service.duration),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => context.push(
                      '/specialties/${data.service.specialtyId}',
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Icon(
                            PhosphorIconsBold.stethoscope,
                            size: 16,
                            color: context.palette.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              localized(data.service.specialtyName, locale),
                              style: TextStyle(
                                color: context.palette.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Icon(
                            PhosphorIconsBold.caretRight,
                            size: 14,
                            color: context.palette.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppButton(
                    label: t.bookAppointment,
                    icon: PhosphorIconsBold.calendarPlus,
                    onPressed: () => context.push(booking),
                  ),
                ],
              ),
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
              title: t.doctorsOffering,
              action: t.seeAll,
              onAction: () => context.go('/doctors?serviceId=$id'),
            ),
            if (data.doctors.items.isEmpty)
              AppEmptyState(
                title: t.noDoctors,
                icon: PhosphorIconsDuotone.stethoscope,
                tone: AppTone.green,
              )
            else
              ...data.doctors.items.map(
                (d) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: DoctorCard(doctor: d, serviceId: id),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({
    required this.icon,
    required this.tone,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final AppTone tone;
  final String label, value;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tone.bg(context),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PhosphorIcon(
            icon,
            color: tone.fg(context),
            duotoneSecondaryColor: tone.fg(context),
            duotoneSecondaryOpacity: .3,
            size: 22,
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              label,
              maxLines: 1,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: context.palette.text,
            ),
          ),
        ],
      ),
    ),
  );
}
