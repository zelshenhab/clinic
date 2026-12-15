import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/catalog_format.dart';
import '../../../../core/network/scoped_list_cubit.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/motion.dart';
import '../../../appointments/domain/entities/appointment.dart';
import '../../../appointments/presentation/bloc/appointments_cubit.dart';
import '../../../authentication/presentation/bloc/auth_cubit.dart';
import '../../../clinic_selection/domain/entities/clinic.dart';

/// Top of the home page: the signed-in patient's next visit when there is one,
/// otherwise [fallback] (the booking hero). Loads appointments only for
/// signed-in patients and never shows an error here; the Appointments tab does.
class NextAppointmentSlot extends StatefulWidget {
  const NextAppointmentSlot({
    super.key,
    required this.clinic,
    required this.fallback,
    this.create,
  });
  final Clinic clinic;
  final Widget fallback;
  final AppointmentsCubit Function()? create;
  @override
  State<NextAppointmentSlot> createState() => _NextAppointmentSlotState();
}

class _NextAppointmentSlotState extends State<NextAppointmentSlot> {
  AppointmentsCubit? cubit;

  AppointmentsCubit? _ensure(bool signedIn) {
    if (!signedIn || widget.create == null) return null;
    final current = cubit ??= widget.create!();
    if (current.state.clinicId != widget.clinic.id ||
        current.state.status == ListStatus.initial) {
      // Never emit while this widget is building.
      final clinic = widget.clinic.id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !current.isClosed) current.load(clinic);
      });
    }
    return current;
  }

  @override
  void dispose() {
    cubit?.close();
    super.dispose();
  }

  static bool upcoming(Appointment a) =>
      ['pending', 'confirmed'].contains(a.status) &&
      a.attendanceStatus != 'finished' &&
      (a.endsAt ?? a.startsAt.add(const Duration(minutes: 30))).isAfter(
        DateTime.now(),
      );

  @override
  Widget build(BuildContext context) {
    final signedIn = context.select<AuthCubit, bool>((c) => c.state.signedIn);
    final source = _ensure(signedIn);
    if (source == null) return widget.fallback;
    return BlocBuilder<AppointmentsCubit, ListState<Appointment>>(
      bloc: source,
      builder: (context, state) {
        final next = state.clinicId == widget.clinic.id
            ? (state.items.where(upcoming).toList()
                ..sort((a, b) => a.startsAt.compareTo(b.startsAt)))
            : const <Appointment>[];
        return AppStateSwitcher(
          state: next.isEmpty ? 'hero' : next.first.id,
          child: next.isEmpty
              ? widget.fallback
              : NextAppointmentCard(
                  appointment: next.first,
                  timezone: widget.clinic.timezone,
                ),
        );
      },
    );
  }
}

class NextAppointmentCard extends StatelessWidget {
  const NextAppointmentCard({
    super.key,
    required this.appointment,
    required this.timezone,
  });
  final Appointment appointment;
  final String timezone;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!,
        locale = Localizations.localeOf(context).languageCode;
    tz.Location zone;
    try {
      zone = tz.getLocation(timezone);
    } catch (_) {
      zone = tz.UTC;
    }
    final start = tz.TZDateTime.from(appointment.startsAt, zone),
        now = tz.TZDateTime.now(zone),
        days = DateTime(
          start.year,
          start.month,
          start.day,
        ).difference(DateTime(now.year, now.month, now.day)).inDays,
        relative = days <= 0
            ? t.today
            : days == 1
            ? t.tomorrow
            : t.inDays(days),
        date = DateFormat('EEEE, d MMMM', locale).format(start),
        doctor = localized(appointment.doctorName, locale),
        service = localized(appointment.serviceName, locale);
    const white = Colors.white;
    return Semantics(
      container: true,
      button: true,
      label:
          '${t.nextAppointment}. $relative, $date, '
          '${DateFormat('HH:mm').format(start)}. $doctor',
      excludeSemantics: true,
      child: AppPressScale(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(28),
            onTap: () => context.go('/appointments'),
            child: Ink(
              decoration: BoxDecoration(
                gradient: AppColors.heroGradient,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.blue.withValues(alpha: .28),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: Stack(
                  children: [
                    Positioned(
                      right: -50,
                      top: -60,
                      child: _Glow(size: 180, alpha: .12),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: white.withValues(alpha: .18),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  PhosphorIconsFill.calendarCheck,
                                  size: 16,
                                  color: white,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  t.nextAppointment,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: white.withValues(alpha: .9),
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: white.withValues(alpha: .2),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  relative,
                                  style: const TextStyle(
                                    color: white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                DateFormat('HH:mm').format(start),
                                style: const TextStyle(
                                  color: white,
                                  fontSize: 38,
                                  height: 1,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -1,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 3),
                                  child: Text(
                                    toBeginningOfSentenceCase(date, locale),
                                    maxLines: 2,
                                    style: TextStyle(
                                      color: white.withValues(alpha: .88),
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                      height: 1.25,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Container(
                            height: 1,
                            color: white.withValues(alpha: .18),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: white,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(
                                  PhosphorIconsDuotone.stethoscope,
                                  color: AppColors.blue,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      doctor,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                      ),
                                    ),
                                    if (service.isNotEmpty)
                                      Text(
                                        appointment.familyMemberId != null &&
                                                (appointment.patientName ?? '')
                                                    .isNotEmpty
                                            ? '$service · ${appointment.patientName}'
                                            : service,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: white.withValues(alpha: .8),
                                          fontSize: 13,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: white.withValues(alpha: .2),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  PhosphorIconsBold.caretRight,
                                  size: 16,
                                  color: white,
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
            ),
          ),
        ),
      ),
    );
  }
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
