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
import '../../../../core/widgets/motion.dart';
import '../bloc/home_cubit.dart';
import '../widgets/next_appointment_card.dart';
import '../../../appointments/presentation/bloc/appointments_cubit.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.clinic, this.appointments});
  final Clinic clinic;
  // Creates the cubit behind the "next appointment" card; null hides the card.
  final AppointmentsCubit Function()? appointments;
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
        edgeOffset: MediaQuery.paddingOf(context).top,
        onRefresh: () =>
            context.read<HomeCubit>().get(widget.clinic.id, locale ?? 'ru'),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: scrollInsets(
            context,
            const EdgeInsets.fromLTRB(20, 12, 20, 24),
          ),
          children: [
            BlocBuilder<AuthCubit, AuthState>(
              builder: (context, auth) {
                final first = (auth.profile?.fullName ?? '')
                    .trim()
                    .split(RegExp(r'\s+'))
                    .first;
                return Text(
                  auth.profile?.complete == true && first.isNotEmpty
                      ? t.greeting(first)
                      : t.guestGreeting,
                  style: Theme.of(context).textTheme.headlineMedium,
                );
              },
            ),
            const SizedBox(height: 6),
            Text(t.welcomeSubtitle),
            const SizedBox(height: 20),
            AppEntrance(
              child: NextAppointmentSlot(
                clinic: widget.clinic,
                create: widget.appointments,
                fallback: const _HeroCard(),
              ),
            ),
            const SizedBox(height: 20),
            AppStateSwitcher(
              state:
                  state.clinicId != widget.clinic.id ||
                      state.status == CatalogStatus.initial ||
                      state.status == CatalogStatus.loading
                  ? 'loading'
                  : state.status == CatalogStatus.error
                  ? 'error'
                  : 'content',
              child:
                  state.clinicId != widget.clinic.id ||
                      state.status == CatalogStatus.initial ||
                      state.status == CatalogStatus.loading
                  ? const AppSkeleton()
                  : state.status == CatalogStatus.error
                  ? AppErrorView(
                      message: failureMessage(t, state.failure),
                      retry: () => context.read<HomeCubit>().get(
                        widget.clinic.id,
                        locale ?? 'ru',
                      ),
                    )
                  : state.data == null
                  ? const SizedBox.shrink()
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (i, part) in content(
                          context,
                          state.data!,
                          t,
                        ).indexed)
                          AppEntrance(index: i, child: part),
                      ],
                    ),
            ),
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
    const SizedBox(height: 4),
    AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final action in [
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
              t.documentsShort,
              '/documents',
            ),
          ])
            Expanded(
              child: _QuickAction(
                icon: action.$1,
                tone: action.$2,
                label: action.$3,
                onTap: () => ['/doctors', '/appointments'].contains(action.$4)
                    ? context.go(action.$4)
                    : context.push(action.$4),
              ),
            ),
        ],
      ),
    ),
    if (data.doctors.isNotEmpty) ...[
      section(context, t.featuredDoctors, '/doctors'),
      // Intrinsic height lets the cards grow with large text instead of
      // overflowing a fixed-height carousel.
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, d) in data.doctors.indexed) ...[
                if (i > 0) const SizedBox(width: 12),
                DoctorTile(
                  doctor: d,
                  // A single doctor fills the row instead of leaving a gap.
                  width: data.doctors.length == 1
                      ? MediaQuery.sizeOf(context).width - 40
                      : 272,
                ),
              ],
            ],
          ),
        ),
      ),
    ],
    if (data.specialties.isNotEmpty) ...[
      section(context, t.popularSpecialties, '/specialties'),
      SizedBox(
        height: 52,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          itemCount: data.specialties.length,
          separatorBuilder: (_, _) => const SizedBox(width: 10),
          itemBuilder: (context, i) {
            final s = data.specialties[i],
                visual = specialtyVisual(s.icon, s.name);
            return AppPressScale(
              child: Material(
                color: context.palette.surface,
                shape: const StadiumBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => context.push('/specialties/${s.id}'),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(6, 6, 16, 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppIconTile(
                          icon: visual.icon,
                          tone: visual.tone,
                          size: 40,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          localized(s.name, locale ?? 'ru'),
                          maxLines: 1,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ],
    if (data.promotions.isNotEmpty) ...[
      section(context, t.promotions, '/promotions'),
      PromotionCarousel(
        key: ValueKey(data.clinic.id),
        promotions: data.promotions,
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
    const SizedBox(height: 28),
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
            color: context.palette.primary.withValues(alpha: .28),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Soft light circles give depth without a clip-art icon.
          Positioned(right: -60, top: -70, child: _Glow(size: 200, alpha: .10)),
          Positioned(
            right: 30,
            bottom: -90,
            child: _Glow(size: 160, alpha: .07),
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
  Widget build(BuildContext context) => AppPressScale(
    scale: .94,
    child: Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          child: Column(
            children: [
              AppIconTile(icon: icon, tone: tone, size: 50),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.palette.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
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

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.alpha});
  final double size, alpha;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: alpha),
    ),
  );
}
