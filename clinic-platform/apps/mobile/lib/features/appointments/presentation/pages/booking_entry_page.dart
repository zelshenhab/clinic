import 'booking_slots.dart';
import '../../domain/repositories/patient_tools_repository.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/catalog/catalog_query.dart';
import '../../../../core/widgets/catalog_detail_page.dart';
import '../../../../core/widgets/app_components.dart';
import '../../../../core/widgets/contact_button.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/catalog_format.dart';
import '../../domain/entities/booking_context.dart';
import '../bloc/booking_entry_cubit.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/medical_icons.dart';
import '../../../../core/widgets/catalog_image.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../family/domain/repositories/family_repository.dart';

class BookingEntryPage extends StatelessWidget {
  const BookingEntryPage({
    super.key,
    required this.clinicId,
    this.query = const CatalogQuery(),
    this.tools,
    this.family,
    this.initialDate,
  });
  final FamilyRepository? family;
  final String clinicId;
  final CatalogQuery query;
  final PatientToolsRepository? tools;
  final String? initialDate;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!,
        locale = Localizations.localeOf(context).languageCode;
    return CatalogDetailPage<BookingContext, BookingEntryCubit>(
      clinicId: clinicId,
      title: '',
      load: (c, l) => c.get(clinicId, query.copy(locale: l)),
      content: (data) {
        void chooseDoctor() => context.go(
          CatalogQuery(
            specialtyId: query.specialtyId,
            serviceId: query.serviceId,
          ).path('/doctors'),
        );
        void chooseService() => context.push(
          CatalogQuery(
            specialtyId: query.specialtyId,
            doctorId: query.doctorId,
          ).path('/services'),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t.bookingEntryTitle,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(t.bookingEntryBody),
            const SizedBox(height: 20),
            AppCard(
              padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.appointmentDetails.toUpperCase(),
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  const SizedBox(height: 12),
                  _DetailRow(
                    leading: const AppIconTile(
                      icon: PhosphorIconsDuotone.hospital,
                      tone: AppTone.teal,
                      size: 44,
                    ),
                    label: t.clinic,
                    title: localized(data.clinic.name, locale),
                    subtitle: localized(data.clinic.address, locale),
                  ),
                  if (data.specialty != null)
                    _DetailRow(
                      leading: AppIconTile(
                        icon: specialtyVisual(
                          data.specialty!.icon,
                          data.specialty!.name,
                        ).icon,
                        tone: specialtyVisual(
                          data.specialty!.icon,
                          data.specialty!.name,
                        ).tone,
                        size: 44,
                      ),
                      label: t.specialties,
                      title: localized(data.specialty!.name, locale),
                    ),
                  _DetailRow(
                    leading: data.doctor == null
                        ? const AppIconTile(
                            icon: PhosphorIconsDuotone.stethoscope,
                            tone: AppTone.slate,
                            size: 44,
                          )
                        : CatalogImage(
                            url: data.doctor!.photoUrl,
                            asset: 'assets/images/doctor.svg',
                            label: t.demoAvatar,
                            height: 44,
                            width: 44,
                          ),
                    label: t.doctor,
                    title: data.doctor == null
                        ? t.doctorNotSelected
                        : localized(data.doctor!.name, locale),
                    muted: data.doctor == null,
                    action: data.doctor == null ? t.selectDoctor : t.change,
                    onAction: chooseDoctor,
                  ),
                  _DetailRow(
                    leading: const AppIconTile(
                      icon: PhosphorIconsDuotone.firstAidKit,
                      tone: AppTone.amber,
                      size: 44,
                    ),
                    label: t.service,
                    title: data.service == null
                        ? t.serviceNotSelected
                        : localized(data.service!.name, locale),
                    subtitle: data.service == null
                        ? null
                        : '${rub(data.service!.price, locale)} · ${t.serviceDuration(data.service!.duration)}',
                    muted: data.service == null,
                    action: data.service == null ? t.selectService : t.change,
                    onAction: chooseService,
                    last: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            if (data.doctor != null && data.service != null)
              BookingSlots(
                key: ValueKey(
                  '${data.clinic.id}:${data.doctor!.id}:${data.service!.id}',
                ),
                data: data,
                query: query,
                tools: tools,
                family: family,
                initialDate: initialDate,
              ),
            if (data.clinic.phone != null) ...[
              const SizedBox(height: 16),
              ContactButton(phone: data.clinic.phone!),
            ],
          ],
        );
      },
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.leading,
    required this.label,
    required this.title,
    this.subtitle,
    this.action,
    this.onAction,
    this.muted = false,
    this.last = false,
  });
  final Widget leading;
  final String label, title;
  final String? subtitle, action;
  final VoidCallback? onAction;
  final bool muted, last;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            leading,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: Theme.of(context).textTheme.bodySmall),
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: muted ? context.palette.secondary : null,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
            if (action != null && !muted)
              IconButton.filledTonal(
                tooltip: action,
                onPressed: onAction,
                visualDensity: VisualDensity.compact,
                style: IconButton.styleFrom(
                  backgroundColor: context.palette.primary.withValues(
                    alpha: .08,
                  ),
                  foregroundColor: context.palette.primary,
                ),
                icon: const PhosphorIcon(
                  PhosphorIconsBold.pencilSimple,
                  size: 18,
                ),
              )
            else if (action != null)
              TextButton(
                onPressed: onAction,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  minimumSize: const Size(0, 36),
                ),
                child: Text(action!),
              ),
          ],
        ),
      ),
      if (!last) const Divider(indent: 56),
    ],
  );
}
