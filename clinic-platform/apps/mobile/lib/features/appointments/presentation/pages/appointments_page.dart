import 'package:flutter/material.dart';
import '../widgets/review_sheet.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/catalog_format.dart';
import '../../../../core/localization/failure_message.dart';
import '../../../../core/network/scoped_list_cubit.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/calendar_export.dart';
import '../../../../core/widgets/add_to_calendar_button.dart';
import '../../../../core/widgets/app_components.dart';
import '../../../../core/widgets/app_skeleton.dart';
import '../../../clinic_selection/domain/entities/clinic.dart';
import '../../domain/entities/appointment.dart';
import '../../domain/repositories/booking_repository.dart';
import '../../domain/repositories/patient_tools_repository.dart';
import '../bloc/appointments_cubit.dart';
import '../../../../core/widgets/motion.dart';
import 'appointment_actions.dart';

class AppointmentsPage extends StatefulWidget {
  const AppointmentsPage({
    super.key,
    required this.clinicId,
    required this.timezone,
    this.tools,
    this.booking,
    this.clinic,
  });
  final String clinicId, timezone;
  final Clinic? clinic;
  final PatientToolsRepository? tools;
  final BookingRepository? booking;
  @override
  State<AppointmentsPage> createState() => _AppointmentsPageState();
}

class _AppointmentsPageState extends State<AppointmentsPage> {
  bool history = false;
  @override
  void initState() {
    super.initState();
    context.read<AppointmentsCubit>().load(widget.clinicId);
  }

  @override
  void didUpdateWidget(covariant AppointmentsPage old) {
    super.didUpdateWidget(old);
    if (old.clinicId != widget.clinicId) {
      context.read<AppointmentsCubit>().load(widget.clinicId);
    }
  }

  bool _upcoming(Appointment a) =>
      ['pending', 'confirmed'].contains(a.status) &&
      a.attendanceStatus != 'finished' &&
      (a.endsAt ?? a.startsAt.add(const Duration(minutes: 30))).isAfter(
        DateTime.now(),
      );

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return BlocBuilder<AppointmentsCubit, ListState<Appointment>>(
      builder: (context, state) {
        final upcoming = state.items.where(_upcoming).toList()
          ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
        final past = state.items.where((a) => !_upcoming(a)).toList()
          ..sort((a, b) => b.startsAt.compareTo(a.startsAt));
        final shown = history ? past : upcoming;
        final ready =
            state.clinicId == widget.clinicId &&
            state.status != ListStatus.initial &&
            state.status != ListStatus.loading;
        return RefreshIndicator(
          edgeOffset: MediaQuery.paddingOf(context).top,
          onRefresh: () =>
              context.read<AppointmentsCubit>().load(widget.clinicId),
          child: ListView(
            padding: scrollInsets(
              context,
              const EdgeInsets.fromLTRB(20, 12, 20, 24),
            ),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      t.appointments,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: () => context.push('/booking'),
                    child: const Icon(PhosphorIconsBold.plus, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _Tabs(
                history: history,
                upcomingCount: ready ? upcoming.length : null,
                historyCount: ready ? past.length : null,
                onChanged: (value) => setState(() => history = value),
              ),
              const SizedBox(height: 16),
              if (!ready)
                const AppSkeleton()
              else if (state.status == ListStatus.error)
                AppErrorView(
                  message: failureMessage(t, state.failure),
                  retry: () =>
                      context.read<AppointmentsCubit>().load(widget.clinicId),
                )
              else if (shown.isEmpty)
                history
                    ? AppEmptyState(
                        title: t.noHistory,
                        icon: PhosphorIconsDuotone.clockCounterClockwise,
                      )
                    : Column(
                        children: [
                          AppEmptyState(
                            title: t.noUpcoming,
                            body: t.noUpcomingBody,
                          ),
                          const SizedBox(height: 16),
                          AppButton(
                            label: t.bookAppointment,
                            icon: PhosphorIconsBold.calendarPlus,
                            onPressed: () => context.push('/booking'),
                          ),
                        ],
                      )
              else
                for (final (i, item) in shown.indexed)
                  AppEntrance(
                    key: ValueKey(item.id),
                    index: i,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _AppointmentCard(
                        appointment: item,
                        highlight: !history && i == 0,
                        timezone: widget.timezone,
                        clinic: widget.clinic,
                        tools: widget.tools,
                        booking: widget.booking,
                      ),
                    ),
                  ),
              const SizedBox(height: 8),
              AppCard(
                padding: EdgeInsets.zero,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  leading: const AppIconTile(
                    icon: PhosphorIconsDuotone.hourglassMedium,
                    tone: AppTone.violet,
                    size: 40,
                  ),
                  title: Text(t.waitlist),
                  subtitle: Text(t.waitlistShort),
                  trailing: Icon(
                    PhosphorIconsBold.caretRight,
                    size: 16,
                    color: context.palette.secondary,
                  ),
                  onTap: () => context.push('/waitlist'),
                ),
              ),
              const SizedBox(height: 12),
              AppMeta(icon: PhosphorIconsBold.info, label: t.bookingDetails),
            ],
          ),
        );
      },
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({
    required this.history,
    required this.onChanged,
    this.upcomingCount,
    this.historyCount,
  });
  final bool history;
  final int? upcomingCount, historyCount;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    Widget tab(String label, int? count, bool value) {
      final selected = history == value;
      return Expanded(
        child: Semantics(
          selected: selected,
          button: true,
          child: GestureDetector(
            onTap: () => onChanged(value),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? context.palette.surface : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: context.palette.shadow,
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  count == null ? label : '$label · $count',
                  maxLines: 1,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? context.palette.text
                        : context.palette.secondary,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.palette.border.withValues(alpha: .6),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          tab(t.upcoming, upcomingCount, false),
          tab(t.history, historyCount, true),
        ],
      ),
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  const _AppointmentCard({
    required this.appointment,
    required this.highlight,
    required this.timezone,
    this.clinic,
    this.tools,
    this.booking,
  });
  final Appointment appointment;
  final bool highlight;
  final String timezone;
  final Clinic? clinic;
  final PatientToolsRepository? tools;
  final BookingRepository? booking;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!,
        locale = Localizations.localeOf(context).languageCode,
        item = appointment,
        zone = tz.getLocation(timezone),
        time = tz.TZDateTime.from(item.startsAt, zone),
        now = tz.TZDateTime.now(zone),
        days = DateTime(
          time.year,
          time.month,
          time.day,
        ).difference(DateTime(now.year, now.month, now.day)).inDays;
    final (statusLabel, statusTone) = switch (item.status) {
      'pending' => (t.pending, AppTone.amber),
      'confirmed' => (t.confirmed, AppTone.green),
      'completed' => (t.completed, AppTone.blue),
      'cancelled' => (t.cancelled, AppTone.rose),
      'no_show' => (t.noShow, AppTone.slate),
      _ => (t.unknownError, AppTone.slate),
    };
    final attendance = switch (item.attendanceStatus) {
      'arrived' => t.arrived,
      'waiting' => t.waiting,
      'in_consultation' => t.inConsultation,
      _ => null,
    };
    final active =
        ['pending', 'confirmed'].contains(item.status) &&
        item.startsAt.isAfter(DateTime.now());
    final muted = !active && !highlight;
    final relative = !active
        ? null
        : days == 0
        ? t.today
        : days == 1
        ? t.tomorrow
        : t.inDays(days);
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (highlight)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              decoration: const BoxDecoration(
                gradient: AppColors.heroGradient,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(AppRadius.card),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    PhosphorIconsBold.bellRinging,
                    size: 16,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      t.nextAppointment,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (relative != null)
                    Text(
                      relative,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .9),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _DateBlock(time: time, locale: locale, muted: muted),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            alignment: WrapAlignment.spaceBetween,
                            children: [
                              Text(
                                DateFormat('HH:mm').format(time),
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(
                                      color: muted
                                          ? context.palette.secondary
                                          : null,
                                    ),
                              ),
                              AppBadge(label: statusLabel, tone: statusTone),
                            ],
                          ),
                          const SizedBox(height: 4),
                          if (item.doctorName.isNotEmpty)
                            Text(
                              localized(item.doctorName, locale),
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          if (item.serviceName.isNotEmpty)
                            Text(
                              localized(item.serviceName, locale),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          if (item.familyMemberId != null &&
                              (item.patientName ?? '').isNotEmpty) ...[
                            const SizedBox(height: 6),
                            AppBadge(
                              label: t.appointmentFor(item.patientName!),
                              tone: AppTone.pink,
                            ),
                          ],
                          if (attendance != null) ...[
                            const SizedBox(height: 6),
                            AppMeta(
                              icon: PhosphorIconsBold.mapPinLine,
                              label: attendance,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                if (active) ...[
                  const Padding(
                    padding: EdgeInsets.only(top: 14, bottom: 8),
                    child: Divider(),
                  ),
                  if (tools != null &&
                      booking != null &&
                      item.updatedAt != null &&
                      item.doctorId != null &&
                      item.serviceId != null &&
                      item.attendanceStatus == 'scheduled')
                    AppointmentActions(
                      appointment: item,
                      tools: tools!,
                      booking: booking!,
                      timezone: timezone,
                    ),
                  AddToCalendarButton(
                    entry: CalendarEntry(
                      title: t.calendarEventTitle(
                        localized(item.doctorName, locale),
                      ),
                      description: [
                        localized(item.serviceName, locale),
                        if (item.familyMemberId != null) ?item.patientName,
                      ].where((v) => v.isNotEmpty).join('\n'),
                      location: clinic == null
                          ? null
                          : [
                              localized(clinic!.name, locale),
                              localized(clinic!.address, locale),
                            ].where((v) => v.isNotEmpty).join(', '),
                      startsAt: item.startsAt,
                      endsAt:
                          item.endsAt ??
                          item.startsAt.add(const Duration(minutes: 30)),
                      timezone: timezone,
                    ),
                  ),
                ],
                if (tools != null &&
                    (item.status == 'completed' ||
                        item.attendanceStatus == 'finished')) ...[
                  const Padding(
                    padding: EdgeInsets.only(top: 14, bottom: 6),
                    child: Divider(),
                  ),
                  _ReviewAction(appointment: item, tools: tools!),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DateBlock extends StatelessWidget {
  const _DateBlock({
    required this.time,
    required this.locale,
    required this.muted,
  });
  final DateTime time;
  final String locale;
  final bool muted;
  @override
  Widget build(BuildContext context) {
    final tone = muted ? AppTone.slate : AppTone.blue;
    return Container(
      width: 64,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: tone.bg(context),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            DateFormat('EE', locale).format(time).toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: tone.fg(context),
            ),
          ),
          Text(
            '${time.day}',
            style: TextStyle(
              fontSize: 24,
              height: 1.15,
              fontWeight: FontWeight.w800,
              color: muted ? context.palette.secondary : context.palette.text,
            ),
          ),
          Text(
            DateFormat('MMM', locale).format(time).replaceAll('.', ''),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: context.palette.secondary,
            ),
          ),
        ],
      ),
    );
  }
}

// "Rate visit" for a finished visit, or the saved stars with an edit action.
class _ReviewAction extends StatelessWidget {
  const _ReviewAction({required this.appointment, required this.tools});
  final Appointment appointment;
  final PatientToolsRepository tools;

  Future<void> _open(BuildContext context) async {
    final t = AppLocalizations.of(context)!,
        locale = Localizations.localeOf(context).languageCode,
        messenger = ScaffoldMessenger.of(context),
        cubit = context.read<AppointmentsCubit>();
    final saved = await showReviewSheet(
      context,
      tools: tools,
      clinicId: appointment.clinicId,
      appointmentId: appointment.id,
      doctorName: localized(appointment.doctorName, locale),
      initialRating: appointment.myRating,
    );
    if (!saved) return;
    messenger.showSnackBar(SnackBar(content: Text(t.reviewThanks)));
    await cubit.load(appointment.clinicId);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!, rating = appointment.myRating;
    if (rating == null) {
      return SizedBox(
        width: double.infinity,
        child: FilledButton.tonalIcon(
          onPressed: () => _open(context),
          icon: const Icon(PhosphorIconsBold.star, size: 18),
          label: Text(t.rateVisit),
        ),
      );
    }
    return Row(
      children: [
        Text(
          t.yourRating,
          style: TextStyle(color: context.palette.secondary, fontSize: 13.5),
        ),
        const SizedBox(width: 8),
        StarRow(rating: rating),
        const Spacer(),
        IconButton(
          tooltip: t.rateVisit,
          onPressed: () => _open(context),
          icon: const Icon(PhosphorIconsBold.pencilSimple, size: 18),
        ),
      ],
    );
  }
}
