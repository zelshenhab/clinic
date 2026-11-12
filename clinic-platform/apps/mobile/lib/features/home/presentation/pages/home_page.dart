import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/app_components.dart';
import '../../../../core/widgets/app_skeleton.dart';
import '../../../../core/widgets/contact_button.dart';
import '../../../../core/catalog/scoped_resource_cubit.dart';
import '../../../../core/catalog/catalog_list_cubit.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/failure_message.dart';
import '../../../../core/localization/catalog_format.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/medical_icons.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../clinic_selection/domain/entities/clinic.dart';
import '../../../authentication/presentation/bloc/auth_cubit.dart';
import '../../../doctors/presentation/widgets/doctor_card.dart';
import '../../../services/presentation/widgets/service_card.dart';
import '../../../promotions/presentation/widgets/promotion_banner.dart';
import '../../domain/entities/home_catalog.dart';
import '../bloc/home_cubit.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.clinic});
  final Clinic clinic;
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String? locale;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final value = Localizations.localeOf(context).languageCode;
    if (locale != value) {
      locale = value;
      context.read<HomeCubit>().get(widget.clinic.id, value);
    }
  }

  @override
  void didUpdateWidget(covariant HomePage old) {
    super.didUpdateWidget(old);
    if (old.clinic.id != widget.clinic.id) {
      context.read<HomeCubit>().get(widget.clinic.id, locale ?? 'ru');
    }
  }

  Widget section(BuildContext context, String title, String route) =>
      AppSectionHeader(
        title: title,
        action: AppLocalizations.of(context)!.seeAll,
        onAction: () =>
            route == '/doctors' ? context.go(route) : context.push(route),
      );
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return BlocBuilder<HomeCubit, ResourceState<HomeCatalog>>(
      builder: (context, state) => RefreshIndicator(
        onRefresh: () =>
            context.read<HomeCubit>().get(widget.clinic.id, locale ?? 'ru'),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            BlocBuilder<AuthCubit, AuthState>(
              builder: (context, auth) => Text(
                auth.profile?.complete == true
                    ? t.greeting(auth.profile!.fullName)
                    : t.guestGreeting,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            const SizedBox(height: 6),
            Text(t.welcomeSubtitle),
            const SizedBox(height: 20),
            const _HeroCard(),
            const SizedBox(height: 20),
            if (state.clinicId != widget.clinic.id ||
                state.status == CatalogStatus.initial ||
                state.status == CatalogStatus.loading)
              const AppSkeleton()
            else if (state.status == CatalogStatus.error)
              AppErrorView(
                message: failureMessage(t, state.failure),
                retry: () => context.read<HomeCubit>().get(
                  widget.clinic.id,
                  locale ?? 'ru',
                ),
              )
            else if (state.data != null)
              ...content(context, state.data!, t),
          ],
        ),
      ),
    );
  }

  List<Widget> content(
    BuildContext context,
    HomeCatalog data,
    AppLocalizations t,
  ) => [
    const SizedBox(height: 8),
    LayoutBuilder(
      builder: (context, constraints) => Wrap(
        spacing: 12,
        runSpacing: 12,
        children:
            [
                  (
                    PhosphorIconsDuotone.stethoscope,
                    AppTone.teal,
                    t.doctors,
                    '/doctors',
                  ),
                  (
                    PhosphorIconsDuotone.firstAidKit,
                    AppTone.amber,
                    t.services,
                    '/services',
                  ),
                  (
                    PhosphorIconsDuotone.calendarCheck,
                    AppTone.violet,
                    t.appointments,
                    '/appointments',
                  ),
                  (
                    PhosphorIconsDuotone.fileText,
                    AppTone.blue,
                    t.medicalDocuments,
                    '/documents',
                  ),
                ]
                .map(
                  (action) => SizedBox(
                    width: (constraints.maxWidth - 12) / 2,
                    child: _QuickAction(
                      icon: action.$1,
                      tone: action.$2,
                      label: action.$3,
                      onTap: () =>
                          ['/doctors', '/appointments'].contains(action.$4)
                          ? context.go(action.$4)
                          : context.push(action.$4),
                    ),
                  ),
                )
                .toList(),
      ),
    ),
    if (data.promotions.isNotEmpty) ...[
      const SizedBox(height: 24),
      PromotionCarousel(
        key: ValueKey(data.clinic.id),
        promotions: data.promotions,
      ),
    ],
    if (data.specialties.isNotEmpty) ...[
      section(context, t.popularSpecialties, '/specialties'),
      SizedBox(
        height: 132,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          itemCount: data.specialties.length,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (context, i) {
            final s = data.specialties[i], visual = specialtyVisual(s.icon);
            return SizedBox(
              width: 140,
              child: AppCard(
                padding: const EdgeInsets.all(14),
                child: InkWell(
                  onTap: () => context.push('/specialties/${s.id}'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppIconTile(
                        icon: visual.icon,
                        tone: visual.tone,
                        size: 44,
                      ),
                      const Spacer(),
                      Text(
                        localized(s.name, locale ?? 'ru'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ],
    if (data.doctors.isNotEmpty) ...[
      section(context, t.featuredDoctors, '/doctors'),
      ...data.doctors.map(
        (d) => Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: DoctorCard(doctor: d),
        ),
      ),
    ],
    if (data.services.isNotEmpty) ...[
      section(context, t.popularServices, '/services'),
      ...data.services.map(
        (s) => Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: ServiceCard(service: s),
        ),
      ),
    ],
    section(context, t.promotions, '/promotions'),
    Text(t.clinicInformation, style: Theme.of(context).textTheme.titleLarge),
    const SizedBox(height: 12),
    AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            localized(data.clinic.name, locale ?? 'ru'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(localized(data.clinic.description, locale ?? 'ru')),
          const SizedBox(height: 18),
          _InfoRow(
            icon: PhosphorIconsDuotone.mapPin,
            tone: AppTone.rose,
            child: Text(
              localized(data.clinic.address, locale ?? 'ru'),
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
          if (data.clinic.phone != null)
            _InfoRow(
              icon: PhosphorIconsDuotone.phone,
              tone: AppTone.green,
              child: SelectableText(
                data.clinic.phone!,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          _InfoRow(
            icon: PhosphorIconsDuotone.clock,
            tone: AppTone.blue,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.workingHours,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                if (data.clinic.workingHours['weekdays'] != null)
                  Text(
                    '${t.weekdays}: ${data.clinic.workingHours['weekdays']}',
                  ),
                if (data.clinic.workingHours['saturday'] != null)
                  Text(
                    '${t.saturday}: ${data.clinic.workingHours['saturday']}',
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (data.clinic.phone != null)
            ContactButton(phone: data.clinic.phone!),
        ],
      ),
    ),
    const SizedBox(height: 24),
  ];
}

class _HeroCard extends StatelessWidget {
  const _HeroCard();
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.blue.withValues(alpha: .28),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -28,
            top: -22,
            child: Icon(
              PhosphorIconsDuotone.heartbeat,
              size: 150,
              color: Colors.white.withValues(alpha: .12),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.heroTitle,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 6),
                Text(
                  t.heroBody,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .88),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.blue,
                        minimumSize: const Size(0, 46),
                      ),
                      onPressed: () => context.push('/booking'),
                      icon: const Icon(
                        PhosphorIconsBold.calendarPlus,
                        size: 18,
                      ),
                      label: Text(t.bookAppointment),
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 46),
                        backgroundColor: Colors.white.withValues(alpha: .14),
                      ),
                      onPressed: () => context.push('/next-available'),
                      icon: const Icon(PhosphorIconsBold.lightning, size: 18),
                      label: Text(t.nearestAvailable),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.tone,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final AppTone tone;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => AppCard(
    padding: EdgeInsets.zero,
    child: InkWell(
      borderRadius: BorderRadius.circular(AppRadius.card),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppIconTile(icon: icon, tone: tone, size: 44),
            const SizedBox(height: 12),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ],
        ),
      ),
    ),
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.tone, required this.child});
  final IconData icon;
  final AppTone tone;
  final Widget child;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppIconTile(icon: icon, tone: tone, size: 38),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(padding: const EdgeInsets.only(top: 8), child: child),
        ),
      ],
    ),
  );
}
