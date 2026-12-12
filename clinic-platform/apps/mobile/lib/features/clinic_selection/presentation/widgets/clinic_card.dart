import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../core/widgets/app_components.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../../core/widgets/motion.dart';
import '../../domain/entities/clinic.dart';

class ClinicImage extends StatelessWidget {
  const ClinicImage({super.key, this.url});
  final String? url;
  @override
  Widget build(BuildContext context) {
    final fallback = SvgPicture.asset(
      'assets/images/clinic.svg',
      fit: BoxFit.cover,
      semanticsLabel: AppLocalizations.of(context)!.clinicIllustration,
    );
    return SizedBox(
      height: 150,
      width: double.infinity,
      child: url == null
          ? fallback
          : Image.network(
              url!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
            ),
    );
  }
}

class ClinicCard extends StatelessWidget {
  const ClinicCard({
    super.key,
    required this.clinic,
    required this.select,
    this.current = false,
  });
  final Clinic clinic;
  final VoidCallback select;
  final bool current;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).languageCode;
    final hours = [
      if (clinic.workingHours['weekdays'] != null)
        '${t.weekdays}: ${clinic.workingHours['weekdays']}',
      if (clinic.workingHours['saturday'] != null)
        '${t.saturday}: ${clinic.workingHours['saturday']}',
    ];
    return AppPressScale(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.card + 2),
          border: Border.all(
            color: current ? context.palette.primary : Colors.transparent,
            width: 2,
          ),
        ),
        child: AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppRadius.card),
                    ),
                    child: ClinicImage(url: clinic.imageUrl),
                  ),
                  Positioned(
                    left: 14,
                    top: 14,
                    child: Wrap(
                      spacing: 6,
                      children: [
                        if (current)
                          AppBadge(
                            label: t.currentClinic,
                            tone: AppTone(
                              context.palette.primary,
                              Colors.white,
                            ),
                          ),
                        AppBadge(
                          label: t.demoContent,
                          tone: AppTone(Colors.white, context.palette.primary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      clinic.text(clinic.name, locale),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      clinic.text(clinic.description, locale),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 14),
                    _Line(
                      icon: PhosphorIconsDuotone.mapPin,
                      tone: AppTone.rose,
                      text: clinic.text(clinic.address, locale),
                    ),
                    if (clinic.phone != null)
                      _Line(
                        icon: PhosphorIconsDuotone.phone,
                        tone: AppTone.green,
                        text: clinic.phone!,
                      ),
                    if (hours.isNotEmpty)
                      _Line(
                        icon: PhosphorIconsDuotone.clock,
                        tone: AppTone.blue,
                        text: hours.join('\n'),
                      ),
                    const SizedBox(height: 8),
                    AppButton(
                      label: t.clinicSelect,
                      icon: current
                          ? PhosphorIconsBold.checkCircle
                          : PhosphorIconsBold.arrowRight,
                      onPressed: select,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.tone, required this.text});
  final IconData icon;
  final AppTone tone;
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        AppIconTile(icon: icon, tone: tone, size: 32),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: context.palette.text,
              fontWeight: FontWeight.w600,
              fontSize: 13.5,
            ),
          ),
        ),
      ],
    ),
  );
}
