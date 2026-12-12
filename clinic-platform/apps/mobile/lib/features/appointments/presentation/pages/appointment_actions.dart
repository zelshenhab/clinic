import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../../../core/cancellation/request_cancellation.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/failure_message.dart';
import '../../domain/entities/appointment.dart';
import '../../domain/repositories/booking_repository.dart';
import '../../domain/repositories/patient_tools_repository.dart';
import '../bloc/appointments_cubit.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_components.dart';
import '../../../../core/widgets/schedule_pickers.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

class AppointmentActions extends StatefulWidget {
  const AppointmentActions({
    super.key,
    required this.appointment,
    required this.tools,
    required this.booking,
    required this.timezone,
  });
  final Appointment appointment;
  final PatientToolsRepository tools;
  final BookingRepository booking;
  final String timezone;
  @override
  State<AppointmentActions> createState() => _AppointmentActionsState();
}

class _AppointmentActionsState extends State<AppointmentActions> {
  bool busy = false;
  FailureKind? failure;
  Future<void> act(bool move) async {
    final a = widget.appointment;
    if (a.updatedAt == null) return;
    setState(() {
      busy = true;
      failure = null;
    });
    try {
      final policy = await widget.tools.policy(a.clinicId);
      if (!mounted) return;
      final t = AppLocalizations.of(context)!;
      if (move) {
        final changed = await showDialog<bool>(
          context: context,
          builder: (_) => RescheduleDialog(
            appointment: a,
            tools: widget.tools,
            booking: widget.booking,
            timezone: widget.timezone,
            minutes: policy.moveMinutes,
          ),
        );
        if (changed != true) return;
      } else {
        final approved = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(t.cancelAppointment),
            content: Text(t.noticeMinutes(policy.cancelMinutes)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(t.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(t.cancelAppointment),
              ),
            ],
          ),
        );
        if (approved != true || !mounted) return;
        await widget.tools.cancel(a.clinicId, a.id, a.updatedAt!);
      }
      if (mounted) {
        await context.read<AppointmentsCubit>().load(a.clinicId);
      }
    } catch (error) {
      final e = AppException.from(error);
      if (mounted) setState(() => failure = e.kind);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, box) {
            final reschedule = OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              onPressed: busy ? null : () => act(true),
              child: _ButtonLabel(label: t.rescheduleAppointment),
            );
            final cancel = TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                foregroundColor: AppColors.danger,
              ),
              onPressed: busy ? null : () => act(false),
              child: _ButtonLabel(label: t.cancelAppointment),
            );
            // Side by side when both labels fit; stacked on narrow screens or
            // large text so neither label gets cut off.
            final scale = MediaQuery.textScalerOf(context).scale(1);
            if (box.maxWidth / scale < 300) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [reschedule, cancel],
              );
            }
            return Row(
              children: [
                Expanded(child: reschedule),
                const SizedBox(width: 4),
                cancel,
              ],
            );
          },
        ),
        if (failure != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              failureMessage(t, failure),
              style: const TextStyle(color: AppColors.danger),
            ),
          ),
      ],
    );
  }
}

class _ButtonLabel extends StatelessWidget {
  const _ButtonLabel({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => Text(
    label,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: const TextStyle(fontSize: 13.5),
  );
}

class RescheduleDialog extends StatefulWidget {
  const RescheduleDialog({
    super.key,
    required this.appointment,
    required this.tools,
    required this.booking,
    required this.timezone,
    required this.minutes,
  });
  final Appointment appointment;
  final PatientToolsRepository tools;
  final BookingRepository booking;
  final String timezone;
  final int minutes;
  @override
  State<RescheduleDialog> createState() => _RescheduleDialogState();
}

class _RescheduleDialogState extends State<RescheduleDialog> {
  late DateTime day;
  List<AvailableSlot> slots = [];
  DateTime? selected;
  bool loading = true, busy = false;
  FailureKind? failure;
  RequestCancellation token = RequestCancellation();
  @override
  void initState() {
    super.initState();
    final now = tz.TZDateTime.now(tz.getLocation(widget.timezone));
    day = DateTime(now.year, now.month, now.day);
    load();
  }

  Future<void> load() async {
    token.cancel();
    token = RequestCancellation();
    setState(() {
      loading = true;
      failure = null;
      selected = null;
      slots = [];
    });
    try {
      final a = widget.appointment;
      final result = await widget.booking.availability(
        a.clinicId,
        a.doctorId!,
        a.serviceId!,
        DateFormat('yyyy-MM-dd').format(day),
        token,
      );
      if (mounted) setState(() => slots = result);
    } catch (error) {
      final e = AppException.from(error);
      if (mounted && e.kind != FailureKind.cancelled) {
        setState(() => failure = e.kind);
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> pick(DateTime value) async {
    setState(() => day = value);
    await load();
  }

  @override
  void dispose() {
    token.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!,
        locale = Localizations.localeOf(context).languageCode,
        zone = tz.getLocation(widget.timezone),
        now = tz.TZDateTime.now(zone),
        today = DateTime(now.year, now.month, now.day);
    return AlertDialog(
      title: Text(t.rescheduleAppointment),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTone.amber.bg(context),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(
                      PhosphorIconsBold.clockCountdown,
                      size: 18,
                      color: AppTone.amber.fg(context),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        t.noticeMinutes(widget.minutes),
                        style: TextStyle(
                          color: context.palette.text,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(t.chooseDate, style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              SizedBox(
                height: MediaQuery.textScalerOf(context).scale(64) + 22,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final d in [
                      for (var i = 0; i < 14; i++) today.add(Duration(days: i)),
                      if (day.difference(today).inDays >= 14) day,
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: AppDayChip(
                          day: d,
                          locale: locale,
                          selected: DateUtils.isSameDay(d, day),
                          onTap: busy || loading ? null : () => pick(d),
                        ),
                      ),
                    AppCalendarChip(
                      label: t.otherDate,
                      onTap: busy || loading
                          ? null
                          : () async {
                              final d = await showDatePicker(
                                context: context,
                                initialDate: day,
                                firstDate: today,
                                lastDate: today.add(const Duration(days: 180)),
                              );
                              if (d != null && mounted) await pick(d);
                            },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(t.chooseTime, style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 4),
              AppMeta(
                icon: PhosphorIconsBold.globeHemisphereEast,
                label: '${t.clinicTimezone}: ${widget.timezone}',
              ),
              const SizedBox(height: 10),
              if (loading) const LinearProgressIndicator(),
              if (!loading && slots.isEmpty)
                Text(
                  t.noAvailableTimes,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in slots)
                    SizedBox(
                      width: 76,
                      child: AppSlotChip(
                        label: DateFormat(
                          'HH:mm',
                        ).format(tz.TZDateTime.from(s.startsAt, zone)),
                        selected: selected == s.startsAt,
                        onTap: busy
                            ? null
                            : () => setState(() => selected = s.startsAt),
                      ),
                    ),
                ],
              ),
              if (failure != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    failureMessage(t, failure),
                    style: const TextStyle(color: AppColors.danger),
                  ),
                ),
              if (failure != null && !busy)
                TextButton(onPressed: load, child: Text(t.retry)),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context, false),
          child: Text(t.cancel),
        ),
        FilledButton(
          onPressed: busy || loading || selected == null
              ? null
              : () async {
                  setState(() {
                    busy = true;
                    failure = null;
                  });
                  try {
                    final a = widget.appointment;
                    await widget.tools.reschedule(
                      a.clinicId,
                      a.id,
                      a.updatedAt!,
                      selected!,
                    );
                    if (context.mounted) Navigator.pop(context, true);
                  } catch (error) {
                    final e = AppException.from(error);
                    if (mounted) {
                      setState(() => failure = e.kind);
                      if (e.kind == FailureKind.bookingConflict) {
                        selected = null;
                      }
                    }
                  } finally {
                    if (mounted) setState(() => busy = false);
                  }
                },
          child: Text(t.rescheduleAppointment),
        ),
      ],
    );
  }
}
