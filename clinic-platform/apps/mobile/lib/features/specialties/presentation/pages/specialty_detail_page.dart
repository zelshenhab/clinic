import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/catalog_detail_page.dart';
import '../../../../core/widgets/app_components.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/catalog_format.dart';
import '../../../../core/theme/medical_icons.dart';
import '../../../../core/theme/app_theme.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../domain/entities/specialty_detail.dart';
import '../bloc/specialty_detail_cubit.dart';
import '../../../doctors/presentation/widgets/doctor_card.dart';
import '../../../services/presentation/widgets/service_card.dart';

class SpecialtyDetailPage extends StatelessWidget {
  const SpecialtyDetailPage({
    super.key,
    required this.clinicId,
    required this.id,
  });
  final String clinicId, id;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!,
        locale = Localizations.localeOf(context).languageCode;
    return CatalogDetailPage<SpecialtyDetail, SpecialtyDetailCubit>(
      clinicId: clinicId,
      title: t.specialties,
      load: (c, l) => c.get(clinicId, id, l),
      content: (data) {
        final visual = specialtyVisual(data.specialty.icon);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: visual.tone.background,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppIconTile(
                    icon: visual.icon,
                    tone: AppTone(Colors.white, visual.tone.foreground),
                    size: 64,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    localized(data.specialty.name, locale),
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    localized(data.specialty.description, locale),
                    style: const TextStyle(color: AppColors.text, height: 1.45),
                  ),
                  const SizedBox(height: 16),
                  AppButton(
                    label: t.bookAppointment,
                    icon: PhosphorIconsBold.calendarPlus,
                    onPressed: () => context.push('/booking?specialtyId=$id'),
                  ),
                ],
              ),
            ),
            AppSectionHeader(
              title: t.relatedDoctors,
              action: t.seeAll,
              onAction: () => context.go('/doctors?specialtyId=$id'),
            ),
            if (data.doctors.items.isEmpty)
              AppEmptyState(
                title: t.noDoctors,
                icon: PhosphorIconsDuotone.stethoscope,
              )
            else
              ...data.doctors.items.map(
                (d) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: DoctorCard(doctor: d),
                ),
              ),
            AppSectionHeader(
              title: t.relatedServices,
              action: t.seeAll,
              onAction: () => context.push('/services?specialtyId=$id'),
            ),
            if (data.services.items.isEmpty)
              AppEmptyState(title: t.noSearchResults)
            else
              ...data.services.items.map(
                (s) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: ServiceCard(service: s),
                ),
              ),
          ],
        );
      },
    );
  }
}
