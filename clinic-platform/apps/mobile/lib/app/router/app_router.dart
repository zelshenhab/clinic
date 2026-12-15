import 'dart:ui' show ImageFilter;
import '../../features/appointments/presentation/bloc/booking_flow_cubit.dart';
import '../../features/appointments/domain/repositories/patient_tools_repository.dart';
import '../../features/appointments/domain/repositories/booking_repository.dart';
import '../../features/appointments/presentation/pages/patient_tools_pages.dart';
import '../../features/clinic_selection/domain/entities/clinic.dart';
import '../../core/catalog/catalog_query.dart';
import '../../core/widgets/catalog_image.dart';
import '../../features/home/presentation/bloc/home_cubit.dart';
import '../../features/doctors/presentation/bloc/doctor_detail_cubit.dart';
import '../../features/doctors/presentation/pages/doctor_detail_page.dart';
import '../../features/specialties/presentation/bloc/specialty_detail_cubit.dart';
import '../../features/specialties/presentation/pages/specialty_detail_page.dart';
import '../../features/services/presentation/bloc/services_cubit.dart';
import '../../features/services/presentation/pages/services_page.dart';
import '../../features/services/presentation/bloc/service_detail_cubit.dart';
import '../../features/services/presentation/pages/service_detail_page.dart';
import '../../features/promotions/presentation/bloc/promotions_cubit.dart';
import '../../features/promotions/presentation/pages/promotions_page.dart';
import '../../features/appointments/presentation/bloc/booking_entry_cubit.dart';
import '../../features/appointments/presentation/pages/booking_entry_page.dart';
import '../../features/notifications/presentation/bloc/notifications_cubit.dart';
import '../../features/notifications/presentation/pages/notifications_page.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/widgets/brand_mark.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/widgets/app_components.dart';
import '../../core/widgets/liquid_glass.dart';
import '../../features/clinic_selection/presentation/bloc/clinic_cubit.dart';
import '../../features/clinic_selection/presentation/pages/clinic_selection_page.dart';
import '../../features/authentication/presentation/bloc/auth_cubit.dart';
import '../../features/authentication/presentation/pages/login_page.dart';
import '../../features/authentication/presentation/pages/otp_page.dart';
import '../../features/authentication/presentation/pages/profile_completion_page.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/doctors/presentation/bloc/doctors_cubit.dart';
import '../../features/doctors/presentation/pages/doctors_page.dart';
import '../../features/specialties/presentation/bloc/specialties_cubit.dart';
import '../../features/specialties/presentation/pages/specialties_page.dart';
import '../../features/appointments/presentation/bloc/appointments_cubit.dart';
import '../../features/appointments/presentation/pages/appointments_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import 'route_guard.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../features/family/domain/repositories/family_repository.dart';
import '../../features/family/presentation/pages/family_page.dart';
import '../../features/documents/domain/repositories/documents_repository.dart';
import '../../core/widgets/motion.dart';
import '../../core/widgets/app_bottom_bar.dart';
import '../../features/documents/presentation/pages/documents_page.dart';

class RouterRefresh extends ChangeNotifier {
  RouterRefresh(ClinicCubit clinic, AuthCubit auth) {
    subscriptions = [
      clinic.stream.listen((_) => notifyListeners()),
      auth.stream.listen((_) => notifyListeners()),
    ];
  }
  late final List<StreamSubscription<dynamic>> subscriptions;
  @override
  void dispose() {
    for (final sub in subscriptions) {
      sub.cancel();
    }
    super.dispose();
  }
}

GoRouter createRouter(GetIt di, RouterRefresh refresh) => GoRouter(
  initialLocation: '/splash',
  refreshListenable: refresh,
  errorBuilder: (context, state) => AppScaffold(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: AppErrorView(
        message: AppLocalizations.of(context)!.notFoundError,
        retry: () => context.go('/home'),
      ),
    ),
  ),
  redirect: (context, state) {
    if (di<AuthCubit>().state.status == AuthStatus.authenticated &&
        state.uri.queryParameters['from'] == 'booking') {
      final params = Map<String, String>.from(state.uri.queryParameters)
        ..remove('from');
      return Uri(path: '/booking', queryParameters: params).toString();
    }
    if (di<AuthCubit>().state.status == AuthStatus.authenticated &&
        const [
          'appointments',
          'notifications',
          'waitlist',
          'family',
          'documents',
        ].contains(state.uri.queryParameters['from'])) {
      return '/${state.uri.queryParameters['from']}';
    }
    final redirect = guardRoute(
      path: state.uri.path,
      ready: di<ClinicCubit>().state.restored && di<AuthCubit>().ready,
      clinicSelected: di<ClinicCubit>().state.selected != null,
      auth: di<AuthCubit>().state,
    );
    if (redirect == '/profile-completion' &&
        state.uri.queryParameters['from'] == 'booking') {
      return Uri(
        path: '/profile-completion',
        queryParameters: state.uri.queryParameters,
      ).toString();
    }
    if (redirect == '/profile-completion' &&
        const [
          'appointments',
          'notifications',
          'waitlist',
          'family',
          'documents',
        ].contains(state.uri.queryParameters['from'])) {
      return '/profile-completion?from=${state.uri.queryParameters['from']}';
    }
    return redirect;
  },
  routes: [
    GoRoute(
      path: '/next-available',
      builder: (_, _) => clinicRoute(
        (clinic) => NearestPage(
          clinicId: clinic.id,
          timezone: clinic.timezone,
          tools: di<PatientToolsRepository>(),
        ),
      ),
    ),
    GoRoute(
      path: '/waitlist',
      builder: (_, _) => clinicRoute(
        (clinic) => WaitlistPage(
          clinicId: clinic.id,
          tools: di<PatientToolsRepository>(),
        ),
      ),
    ),
    GoRoute(path: '/splash', builder: (_, _) => const SplashPage()),
    GoRoute(path: '/clinics', builder: (_, _) => const ClinicSelectionPage()),
    GoRoute(
      path: '/login',
      builder: (_, _) => LoginPage(config: di<AppConfig>()),
    ),
    GoRoute(path: '/otp', builder: (_, _) => const OtpPage()),
    GoRoute(
      path: '/profile-completion',
      builder: (_, _) => const ProfileCompletionPage(),
    ),
    GoRoute(
      path: '/profile/edit',
      builder: (_, _) => const ProfileCompletionPage(editing: true),
    ),
    GoRoute(
      path: '/settings',
      builder: (_, _) => SettingsPage(clinic: di<ClinicCubit>().state.selected),
    ),
    GoRoute(
      path: '/documents',
      builder: (_, _) => clinicRoute(
        (clinic) => DocumentsPage(
          key: ValueKey(clinic.id),
          clinicId: clinic.id,
          timezone: clinic.timezone,
          documents: di<DocumentsRepository>(),
        ),
      ),
    ),
    GoRoute(
      path: '/family',
      builder: (_, _) => FamilyPage(family: di<FamilyRepository>()),
    ),
    GoRoute(
      path: '/specialties',
      builder: (_, _) => clinicRoute(
        (clinic) => BlocProvider(
          create: (_) => di<SpecialtiesCubit>(),
          child: SpecialtiesPage(clinicId: clinic.id),
        ),
      ),
    ),
    GoRoute(
      path: '/doctors/:id',
      builder: (_, state) => clinicRoute(
        (clinic) => BlocProvider(
          create: (_) => di<DoctorDetailCubit>(),
          child: DoctorDetailPage(
            key: ValueKey(state.uri.toString()),
            clinicId: clinic.id,
            id: state.pathParameters['id']!,
            serviceId: state.uri.queryParameters['serviceId'],
          ),
        ),
      ),
    ),
    GoRoute(
      path: '/specialties/:id',
      builder: (_, state) => clinicRoute(
        (clinic) => BlocProvider(
          create: (_) => di<SpecialtyDetailCubit>(),
          child: SpecialtyDetailPage(
            key: ValueKey(state.uri.toString()),
            clinicId: clinic.id,
            id: state.pathParameters['id']!,
          ),
        ),
      ),
    ),
    GoRoute(
      path: '/services/:id',
      builder: (_, state) => clinicRoute(
        (clinic) => BlocProvider(
          create: (_) => di<ServiceDetailCubit>(),
          child: ServiceDetailPage(
            key: ValueKey(state.uri.toString()),
            clinicId: clinic.id,
            id: state.pathParameters['id']!,
            doctorId: state.uri.queryParameters['doctorId'],
          ),
        ),
      ),
    ),
    GoRoute(
      path: '/services',
      builder: (_, state) => clinicRoute(
        (clinic) => MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => di<ServicesCubit>()),
            BlocProvider(create: (_) => di<SpecialtiesCubit>()),
          ],
          child: ServicesPage(clinicId: clinic.id, query: routeQuery(state)),
        ),
      ),
    ),
    GoRoute(
      path: '/promotions',
      builder: (_, _) => clinicRoute(
        (clinic) => BlocProvider(
          create: (_) => di<PromotionsCubit>(),
          child: PromotionsPage(clinicId: clinic.id),
        ),
      ),
    ),
    GoRoute(
      path: '/notifications',
      builder: (_, _) => clinicRoute(
        (clinic) => BlocProvider(
          create: (_) => di<NotificationsCubit>(),
          child: NotificationsPage(
            clinicId: clinic.id,
            tools: di<PatientToolsRepository>(),
          ),
        ),
      ),
    ),
    GoRoute(
      path: '/booking',
      builder: (_, state) => clinicRoute(
        (clinic) => BlocProvider(
          create: (_) => di<BookingEntryCubit>(),
          child: BlocProvider(
            create: (_) => di<BookingFlowCubit>(),
            child: BookingEntryPage(
              key: ValueKey(state.uri.toString()),
              clinicId: clinic.id,
              query: routeQuery(state),
              tools: di<PatientToolsRepository>(),
              family: di<FamilyRepository>(),
              initialDate: state.uri.queryParameters["date"],
            ),
          ),
        ),
      ),
    ),
    ShellRoute(
      builder: (context, state, child) =>
          ApplicationShell(path: state.uri.path, child: child),
      routes: [
        GoRoute(
          path: '/home',
          pageBuilder: (_, state) => _tabPage(
            state,
            clinicRoute(
              (clinic) => BlocProvider(
                create: (_) => di<HomeCubit>(),
                child: HomePage(
                  clinic: clinic,
                  appointments: di.isRegistered<AppointmentsCubit>()
                      ? () => di<AppointmentsCubit>()
                      : null,
                ),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/doctors',
          pageBuilder: (_, state) => _tabPage(
            state,
            clinicRoute(
              (clinic) => MultiBlocProvider(
                providers: [
                  BlocProvider(create: (_) => di<DoctorsCubit>()),
                  BlocProvider(create: (_) => di<SpecialtiesCubit>()),
                ],
                child: DoctorsPage(
                  clinicId: clinic.id,
                  query: routeQuery(state),
                ),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/appointments',
          pageBuilder: (_, state) => _tabPage(
            state,
            clinicRoute(
              (clinic) => BlocProvider(
                create: (_) => di<AppointmentsCubit>(),
                child: AppointmentsPage(
                  clinicId: clinic.id,
                  timezone: clinic.timezone,
                  tools: di<PatientToolsRepository>(),
                  booking: di<BookingRepository>(),
                  clinic: clinic,
                ),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/profile',
          pageBuilder: (_, state) => _tabPage(state, const ProfilePage()),
        ),
      ],
    ),
  ],
);

// Bottom tabs replace peers instantly. Each route paints its entire body while loading.
Page<void> _tabPage(GoRouterState state, Widget child) =>
    NoTransitionPage<void>(
      key: state.pageKey,
      child: Builder(
        builder: (context) => ColoredBox(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: SizedBox.expand(child: AppEntrance(offset: 6, child: child)),
        ),
      ),
    );

// Rebuild and replace scoped providers immediately when the selected UUID changes.
Widget clinicRoute(Widget Function(Clinic) build) =>
    BlocBuilder<ClinicCubit, ClinicState>(
      buildWhen: (previous, current) =>
          previous.selected?.id != current.selected?.id,
      builder: (context, state) {
        final clinic = state.selected;
        if (clinic == null) return const SizedBox.shrink();
        return KeyedSubtree(key: ValueKey(clinic.id), child: build(clinic));
      },
    );
CatalogQuery routeQuery(GoRouterState state) {
  final q = state.uri.queryParameters;
  return CatalogQuery(
    specialtyId: q['specialtyId'],
    serviceId: q['serviceId'],
    doctorId: q['doctorId'],
    search: q['search'] ?? '',
    category: q['category'],
  );
}

// First Flutter frame after the native launch screen. It keeps the same solid
// blue and the same centred mark as the OS splash, then adds motion and text.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});
  static const _markSize = 96.0;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final still = MediaQuery.disableAnimationsOf(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.blue,
      ),
      child: Scaffold(
        backgroundColor: AppColors.blue,
        body: Stack(
          children: [
            // Soft light falling from the top corner, teal glow at the bottom.
            const Positioned.fill(child: _SplashBackdrop()),
            // Not inside a SafeArea: the native launch screen centres the mark
            // on the full screen, so this must too or the mark would jump.
            Positioned.fill(
              child: Column(
                children: [
                  // Equal flex above and below keeps the mark at the exact
                  // screen centre, where the native splash drew it.
                  const Spacer(),
                  SizedBox.square(
                    dimension: _markSize,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        if (!still) const _PulseRing(size: _markSize),
                        const BrandMark(size: _markSize),
                      ],
                    ),
                  ),
                  Expanded(
                    child: _SplashReveal(
                      still: still,
                      child: Column(
                        children: [
                          const SizedBox(height: 28),
                          Text(
                            t.appTitle,
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -.4,
                                ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            t.healthCare,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: .78),
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const Spacer(),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: SizedBox(
                              width: 112,
                              height: 4,
                              child: LinearProgressIndicator(
                                backgroundColor: Colors.white.withValues(
                                  alpha: .18,
                                ),
                                valueColor: const AlwaysStoppedAnimation(
                                  Colors.white,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(
                            height: 40 + MediaQuery.paddingOf(context).bottom,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SplashBackdrop extends StatelessWidget {
  const _SplashBackdrop();
  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: RadialGradient(
        center: Alignment(.9, -1.1),
        radius: 1.2,
        colors: [Color(0x33FFFFFF), Color(0x00FFFFFF)],
      ),
    ),
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(-1, 1.15),
          radius: 1.1,
          colors: [Color(0x8C0FA89A), Color(0x000FA89A)],
        ),
      ),
    ),
  );
}

// A ring that breathes out from behind the mark while the app loads.
class _PulseRing extends StatefulWidget {
  const _PulseRing({required this.size});
  final double size;
  @override
  State<_PulseRing> createState() => _PulseRingState();
}

class _PulseRingState extends State<_PulseRing>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final v = Curves.easeOutCubic.transform(controller.value);
      return Transform.scale(
        scale: 1 + v * .55,
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: ShapeDecoration(
            shape: RoundedSuperellipseBorder(
              borderRadius: BorderRadius.circular(widget.size * .3),
              side: BorderSide(
                color: Colors.white.withValues(alpha: .45 * (1 - v)),
                width: 2,
              ),
            ),
          ),
        ),
      );
    },
  );
}

// Fades the title in and lifts it slightly, after the mark is already shown.
class _SplashReveal extends StatelessWidget {
  const _SplashReveal({required this.still, required this.child});
  final bool still;
  final Widget child;
  @override
  Widget build(BuildContext context) => still
      ? child
      : TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 700),
          curve: const Interval(.25, 1, curve: Curves.easeOutCubic),
          child: child,
          builder: (context, v, child) => Opacity(
            opacity: v,
            child: Transform.translate(
              offset: Offset(0, 12 * (1 - v)),
              child: child,
            ),
          ),
        );
}

class ApplicationShell extends StatelessWidget {
  const ApplicationShell({super.key, required this.path, required this.child});
  final String path;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final routes = ['/home', '/doctors', '/appointments', '/profile'];
    final clinic = context.watch<ClinicCubit>().state.selected;
    final locale = Localizations.localeOf(context).languageCode;
    final glass = context.useGlass;
    return Scaffold(
      // iPhone: content scrolls under a frosted header and a floating glass
      // tab bar (iOS 26 Liquid Glass).
      extendBody: glass,
      extendBodyBehindAppBar: glass,
      appBar: AppBar(
        toolbarHeight: 68,
        backgroundColor: glass ? Colors.transparent : null,
        flexibleSpace: glass ? const _FrostedHeader() : null,
        title: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => context.push('/clinics'),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: context.palette.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: context.palette.border),
                ),
                child: CatalogImage(
                  url: clinic?.logoUrl,
                  asset: 'assets/images/clinic.svg',
                  label: t.appTitle,
                  height: 36,
                  width: 36,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            clinic?.text(clinic.name, locale) ?? t.appTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          PhosphorIconsBold.caretDown,
                          size: 14,
                          color: context.palette.secondary,
                        ),
                      ],
                    ),
                    if (clinic != null)
                      Row(
                        children: [
                          Icon(
                            PhosphorIconsFill.mapPin,
                            size: 12,
                            color: context.palette.primary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              clinic.text(clinic.address, locale),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          _BarButton(
            tooltip: t.notifications,
            icon: PhosphorIconsRegular.bell,
            onPressed: () => context.push('/notifications'),
          ),
          const SizedBox(width: 8),
          _BarButton(
            tooltip: t.switchClinic,
            icon: PhosphorIconsRegular.arrowsLeftRight,
            onPressed: () => context.push('/clinics'),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: SafeArea(
        top: !glass,
        bottom: !glass,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: child,
          ),
        ),
      ),
      bottomNavigationBar: AppBottomBar(
        selected: routes.contains(path) ? routes.indexOf(path) : 0,
        onSelect: (index) => context.go(routes[index]),
        items: [
          AppBottomBarItem(
            icon: PhosphorIconsRegular.house,
            selectedIcon: PhosphorIconsFill.house,
            label: t.home,
          ),
          AppBottomBarItem(
            icon: PhosphorIconsRegular.stethoscope,
            selectedIcon: PhosphorIconsFill.stethoscope,
            label: t.doctors,
          ),
          AppBottomBarItem(
            icon: PhosphorIconsRegular.calendarDots,
            selectedIcon: PhosphorIconsFill.calendarDots,
            label: t.appointments,
          ),
          AppBottomBarItem(
            icon: PhosphorIconsRegular.userCircle,
            selectedIcon: PhosphorIconsFill.userCircle,
            label: t.profile,
          ),
        ],
      ),
    );
  }
}

class _BarButton extends StatelessWidget {
  const _BarButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => context.useGlass
      ? GlassIconButton(icon: icon, tooltip: tooltip, onPressed: onPressed)
      : IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          style: IconButton.styleFrom(
            backgroundColor: context.palette.surface,
            fixedSize: const Size(44, 44),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: context.palette.border),
            ),
          ),
          icon: Icon(icon, size: 21),
        );
}

/// Frosted strip behind the iPhone header so content blurs as it scrolls under.
class _FrostedHeader extends StatelessWidget {
  const _FrostedHeader();
  @override
  Widget build(BuildContext context) {
    final bg = context.palette.background;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [bg.withValues(alpha: .94), bg.withValues(alpha: .72)],
            ),
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}
