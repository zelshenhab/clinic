import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/failure_message.dart';
import '../../../../core/widgets/app_components.dart';
import '../../../../core/catalog/catalog_query.dart';
import '../../../authentication/presentation/bloc/auth_cubit.dart';
import '../../domain/entities/booking_context.dart';
import '../bloc/booking_flow_cubit.dart';
import '../../domain/repositories/patient_tools_repository.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/cancellation/request_cancellation.dart';
import '../../../../core/localization/catalog_format.dart';
import '../../../../core/utils/calendar_export.dart';
import '../../../../core/widgets/add_to_calendar_button.dart';
import '../../../family/domain/entities/family_member.dart';
import '../../../family/domain/repositories/family_repository.dart';
import '../../domain/repositories/booking_repository.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/schedule_pickers.dart';
import '../../../../core/widgets/motion.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

class BookingSlots extends StatefulWidget {
  const BookingSlots({
    super.key,
    required this.data,
    required this.query,
    this.tools,
    this.family,
    this.initialDate,
  });
  final BookingContext data;
  final CatalogQuery query;
  final PatientToolsRepository? tools;
  final FamilyRepository? family;
  final String? initialDate;
  @override
  State<BookingSlots> createState() => _BookingSlotsState();
}

class _BookingSlotsState extends State<BookingSlots>
    with WidgetsBindingObserver {
  late DateTime day;
  String? joinedDay;
  bool joining = false;
  FailureKind? waitFailure;
  String? bookedFor;

  // A failed family read still lets the patient book for themselves.
  Future<List<FamilyMember>> _familyMembers() async {
    if (widget.family == null) return const [];
    try {
      return await widget.family!.list(RequestCancellation());
    } catch (error) {
      AppException.from(error);
      return const [];
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final now = tz.TZDateTime.now(tz.getLocation(widget.data.clinic.timezone));
    day = DateTime(now.year, now.month, now.day);
    final initial = DateTime.tryParse(widget.initialDate ?? "");
    if (initial != null &&
        !initial.isBefore(day) &&
        !initial.isAfter(day.add(const Duration(days: 180)))) {
      day = initial;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _configure();
  }

  @override
  void didUpdateWidget(covariant BookingSlots old) {
    super.didUpdateWidget(old);
    if (old.data.doctor?.id != widget.data.doctor?.id ||
        old.data.service?.id != widget.data.service?.id ||
        old.data.clinic.id != widget.data.clinic.id) {
      _configure();
    }
  }

  void _configure() {
    final d = widget.data;
    if (d.doctor != null && d.service != null) {
      context.read<BookingFlowCubit>().configure(
        d.clinic.id,
        d.doctor!.id,
        d.service!.id,
        DateFormat('yyyy-MM-dd').format(day),
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<BookingFlowCubit>().refresh();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  String get _dayKey => DateFormat('yyyy-MM-dd').format(day);

  void _selectDay(DateTime value) {
    setState(() => day = value);
    _configure();
  }

  void _toLogin() => context.go(
    Uri(
      path: '/login',
      queryParameters: {
        ...widget.query.parameters,
        'from': 'booking',
        'date': _dayKey,
      },
    ).toString(),
  );

  Future<void> _joinWaitlist() async {
    setState(() {
      joining = true;
      waitFailure = null;
    });
    try {
      final d = widget.data;
      await widget.tools!.joinWaitlist(
        d.clinic.id,
        d.doctor!.id,
        d.service!.id,
        _dayKey,
      );
      if (mounted) setState(() => joinedDay = _dayKey);
    } catch (error) {
      final e = AppException.from(error);
      if (mounted) setState(() => waitFailure = e.kind);
    } finally {
      if (mounted) setState(() => joining = false);
    }
  }

  Future<void> _confirm(BookingFlowState state, tz.Location zone) async {
    final t = AppLocalizations.of(context)!,
        locale = Localizations.localeOf(context).languageCode,
        flow = context.read<BookingFlowCubit>(),
        d = widget.data;
    final members = await _familyMembers();
    if (!mounted) return;
    String? patient;
    final approved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: Text(t.confirmBooking),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SummaryLine(
                  icon: PhosphorIconsDuotone.calendarCheck,
                  tone: AppTone.blue,
                  text: _capitalize(
                    DateFormat(
                      'EEEE, d MMMM · HH:mm',
                      locale,
                    ).format(tz.TZDateTime.from(state.selected!, zone)),
                  ),
                ),
                if (d.doctor != null)
                  _SummaryLine(
                    icon: PhosphorIconsDuotone.stethoscope,
                    tone: AppTone.teal,
                    text: localized(d.doctor!.name, locale),
                  ),
                if (d.service != null)
                  _SummaryLine(
                    icon: PhosphorIconsDuotone.firstAidKit,
                    tone: AppTone.amber,
                    text:
                        '${localized(d.service!.name, locale)} · ${rub(d.service!.price, locale)}',
                  ),
                if (members.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(t.bookingFor, style: Theme.of(ctx).textTheme.titleSmall),
                  const SizedBox(height: 6),
                  RadioGroup<String?>(
                    groupValue: patient,
                    onChanged: (v) => setDialog(() => patient = v),
                    child: Column(
                      children: [
                        _PatientOption(value: null, label: t.myself),
                        for (final m in members)
                          _PatientOption(value: m.id, label: m.fullName),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t.confirmBooking),
            ),
          ],
        ),
      ),
    );
    if (approved == true && mounted) {
      setState(
        () => bookedFor = patient == null
            ? null
            : members.firstWhere((m) => m.id == patient).fullName,
      );
      await flow.book(familyMemberId: patient);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!,
        locale = Localizations.localeOf(context).languageCode,
        zone = tz.getLocation(widget.data.clinic.timezone);
    return BlocBuilder<BookingFlowCubit, BookingFlowState>(
      builder: (context, state) {
        final flow = context.read<BookingFlowCubit>(),
            signedIn =
                context.watch<AuthCubit>().state.status ==
                AuthStatus.authenticated,
            now = tz.TZDateTime.now(zone),
            today = DateTime(now.year, now.month, now.day),
            days = [
              for (var i = 0; i < 14; i++) today.add(Duration(days: i)),
              if (day.difference(today).inDays >= 14) day,
            ];
        final groups = <(String, IconData), List<AvailableSlot>>{};
        for (final slot in state.slots) {
          final hour = tz.TZDateTime.from(slot.startsAt, zone).hour;
          final key = hour < 12
              ? (t.morning, PhosphorIconsBold.sunHorizon)
              : hour < 17
              ? (t.afternoon, PhosphorIconsBold.sun)
              : (t.evening, PhosphorIconsBold.moon);
          groups.putIfAbsent(key, () => []).add(slot);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _StepTitle(
              icon: PhosphorIconsDuotone.calendarDots,
              title: t.chooseDate,
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: MediaQuery.textScalerOf(context).scale(64) + 22,
              child: ListView(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                children: [
                  for (final d in days)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: AppDayChip(
                        day: d,
                        locale: locale,
                        selected: DateUtils.isSameDay(d, day),
                        onTap: state.busy ? null : () => _selectDay(d),
                      ),
                    ),
                  AppCalendarChip(
                    label: t.otherDate,
                    onTap: state.busy
                        ? null
                        : () async {
                            final chosen = await showDatePicker(
                              context: context,
                              initialDate: day.isBefore(today) ? today : day,
                              firstDate: today,
                              lastDate: today.add(const Duration(days: 180)),
                            );
                            if (chosen != null && mounted) _selectDay(chosen);
                          },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _StepTitle(icon: PhosphorIconsDuotone.clock, title: t.chooseTime),
            const SizedBox(height: 4),
            AppMeta(
              icon: PhosphorIconsBold.globeHemisphereEast,
              label: '${t.clinicTimezone}: ${widget.data.clinic.timezone}',
            ),
            const SizedBox(height: 12),
            if (state.loading)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: LinearProgressIndicator(),
              ),
            if (state.failure != null)
              _Notice(
                tone: AppTone.rose,
                icon: PhosphorIconsDuotone.warningCircle,
                text: failureMessage(t, state.failure),
              ),
            if (!state.loading && state.slots.isEmpty && state.receipt == null)
              AppCard(
                child: Column(
                  children: [
                    const AppEmptyArt(
                      icon: PhosphorIconsDuotone.calendarX,
                      tone: AppTone.slate,
                      size: 104,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      t.noAvailableTimes,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    if (state.failure == null && widget.tools != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        t.waitlistHelp,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: context.palette.secondary,
                          fontSize: 13.5,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.tonalIcon(
                          icon: Icon(
                            joinedDay == _dayKey
                                ? PhosphorIconsBold.checkCircle
                                : PhosphorIconsBold.bellRinging,
                            size: 18,
                          ),
                          onPressed: joining || joinedDay == _dayKey
                              ? null
                              : () => signedIn ? _joinWaitlist() : _toLogin(),
                          label: Text(
                            joinedDay == _dayKey
                                ? t.waitlistJoined
                                : t.joinWaitlist,
                          ),
                        ),
                      ),
                      if (waitFailure != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(failureMessage(t, waitFailure)),
                        ),
                      if (signedIn)
                        TextButton(
                          onPressed: () => context.push('/waitlist'),
                          child: Text(t.waitlist),
                        ),
                    ],
                  ],
                ),
              ),
            for (final group in groups.entries) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 10, top: 4),
                child: Row(
                  children: [
                    Icon(
                      group.key.$2,
                      size: 16,
                      color: context.palette.secondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      group.key.$1,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: context.palette.secondary,
                      ),
                    ),
                  ],
                ),
              ),
              LayoutBuilder(
                builder: (context, size) {
                  final columns = size.maxWidth >= 360 ? 4 : 3,
                      width = (size.maxWidth - 8 * (columns - 1)) / columns;
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final slot in group.value)
                        SizedBox(
                          width: width,
                          child: AppSlotChip(
                            label: DateFormat(
                              'HH:mm',
                            ).format(tz.TZDateTime.from(slot.startsAt, zone)),
                            selected: slot.startsAt == state.selected,
                            onTap: state.busy || state.loading
                                ? null
                                : () => flow.select(slot.startsAt),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
            ],
            if (state.receipt != null)
              _Receipt(
                state: state,
                zone: zone,
                data: widget.data,
                bookedFor: bookedFor,
              ),
            if (state.selected != null && state.receipt == null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _Notice(
                  tone: AppTone.blue,
                  icon: PhosphorIconsDuotone.calendarCheck,
                  title: t.yourChoice,
                  text: _capitalize(
                    DateFormat(
                      'EEEE, d MMMM · HH:mm',
                      locale,
                    ).format(tz.TZDateTime.from(state.selected!, zone)),
                  ),
                ),
              ),
            // No point showing a dead confirm button when the day has no times.
            if (state.receipt == null &&
                (state.slots.isNotEmpty || state.loading))
              AppButton(
                label: signedIn ? t.confirmBooking : t.signInToBook,
                busy: state.busy,
                onPressed: state.loading || state.selected == null
                    ? null
                    : () => signedIn ? _confirm(state, zone) : _toLogin(),
              ),
            Center(
              child: TextButton.icon(
                onPressed: state.busy ? null : () => flow.refresh(),
                icon: const Icon(PhosphorIconsBold.arrowClockwise, size: 16),
                label: Text(t.refreshAvailability),
              ),
            ),
          ],
        );
      },
    );
  }
}

String _capitalize(String value) =>
    value.isEmpty ? value : value[0].toUpperCase() + value.substring(1);

class _StepTitle extends StatelessWidget {
  const _StepTitle({required this.icon, required this.title});
  final IconData icon;
  final String title;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      AppIconTile(icon: icon, size: 34),
      const SizedBox(width: 10),
      Expanded(
        child: Text(title, style: Theme.of(context).textTheme.titleLarge),
      ),
    ],
  );
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.tone,
    required this.icon,
    required this.text,
    this.title,
  });
  final AppTone tone;
  final IconData icon;
  final String text;
  final String? title;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(
      color: tone.bg(context),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        PhosphorIcon(icon, color: tone.fg(context), size: 24),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title != null)
                Text(
                  title!,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: tone.fg(context),
                  ),
                ),
              Text(
                text,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: context.palette.text,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({
    required this.icon,
    required this.tone,
    required this.text,
  });
  final IconData icon;
  final AppTone tone;
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        AppIconTile(icon: icon, tone: tone, size: 36),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.titleSmall),
        ),
      ],
    ),
  );
}

class _PatientOption extends StatelessWidget {
  const _PatientOption({required this.value, required this.label});
  final String? value;
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 6),
    decoration: BoxDecoration(
      border: Border.all(color: context.palette.border),
      borderRadius: BorderRadius.circular(14),
    ),
    child: RadioListTile<String?>(
      contentPadding: const EdgeInsets.symmetric(horizontal: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      value: value,
      title: Text(label),
    ),
  );
}

class _Receipt extends StatelessWidget {
  const _Receipt({
    required this.state,
    required this.zone,
    required this.data,
    this.bookedFor,
  });
  final BookingFlowState state;
  final tz.Location zone;
  final BookingContext data;
  final String? bookedFor;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!,
        locale = Localizations.localeOf(context).languageCode,
        receipt = state.receipt!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const AppSuccessCheck(),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.bookingSuccess,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      AppBadge(
                        label: receipt.status == 'pending'
                            ? t.pending
                            : t.confirmed,
                        tone: receipt.status == 'pending'
                            ? AppTone.amber
                            : AppTone.green,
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
            _SummaryLine(
              icon: PhosphorIconsDuotone.calendarCheck,
              tone: AppTone.blue,
              text: _capitalize(
                DateFormat(
                  'EEEE, d MMMM y · HH:mm',
                  locale,
                ).format(tz.TZDateTime.from(receipt.startsAt, zone)),
              ),
            ),
            if (data.doctor != null)
              _SummaryLine(
                icon: PhosphorIconsDuotone.stethoscope,
                tone: AppTone.teal,
                text: localized(data.doctor!.name, locale),
              ),
            if (bookedFor != null)
              _SummaryLine(
                icon: PhosphorIconsDuotone.usersThree,
                tone: AppTone.pink,
                text: t.appointmentFor(bookedFor!),
              ),
            _SummaryLine(
              icon: PhosphorIconsDuotone.wallet,
              tone: AppTone.amber,
              text: NumberFormat.currency(
                locale: locale,
                symbol: '₽',
              ).format(receipt.price),
            ),
            Text(
              '${t.bookingReference}: ${receipt.id}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            if (data.doctor != null)
              AddToCalendarButton(
                entry: CalendarEntry(
                  title: t.calendarEventTitle(
                    localized(data.doctor!.name, locale),
                  ),
                  description: [
                    if (data.service != null)
                      localized(data.service!.name, locale),
                    ?bookedFor,
                    '${t.bookingReference}: ${receipt.id}',
                  ].join('\n'),
                  location: [
                    localized(data.clinic.name, locale),
                    localized(data.clinic.address, locale),
                  ].where((v) => v.isNotEmpty).join(', '),
                  startsAt: receipt.startsAt,
                  endsAt:
                      receipt.endsAt ??
                      receipt.startsAt.add(
                        Duration(minutes: data.service?.duration ?? 30),
                      ),
                  timezone: data.clinic.timezone,
                ),
              ),
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => context.go('/appointments'),
                child: Text(t.appointments),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
