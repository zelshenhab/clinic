import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/app_components.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/catalog_format.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/medical_icons.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../../core/widgets/motion.dart';
import '../../domain/entities/medical_service.dart';

class ServiceCard extends StatelessWidget {
  const ServiceCard({super.key, required this.service, this.doctorId});
  final MedicalService service;
  final String? doctorId;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!,
        locale = Localizations.localeOf(context).languageCode;
    final visual = serviceVisual(service.categoryKey),
        details = Uri(
          path: '/services/${service.id}',
          queryParameters: {'doctorId': ?doctorId},
        ).toString();
    return AppPressScale(
      child: AppCard(
        padding: const EdgeInsets.all(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => context.push(details),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppIconTile(icon: visual.icon, tone: visual.tone, size: 46),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          localized(service.category, locale).toUpperCase(),
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: visual.tone.fg(context)),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          localized(service.name, locale),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          localized(service.description, locale),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Divider(),
              ),
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          rub(service.price, locale),
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: context.palette.text,
                          ),
                        ),
                        AppMeta(
                          icon: PhosphorIconsBold.clock,
                          label: t.serviceDuration(service.duration),
                        ),
                      ],
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: t.moreDetails,
                    child: Icon(
                      PhosphorIconsBold.caretRight,
                      size: 18,
                      color: context.palette.secondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
