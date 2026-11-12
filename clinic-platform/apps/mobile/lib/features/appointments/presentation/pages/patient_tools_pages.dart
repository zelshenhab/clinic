import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../../../core/cancellation/request_cancellation.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/catalog_format.dart';
import '../../../../core/localization/failure_message.dart';
import '../../../../core/widgets/app_components.dart';
import '../../domain/repositories/patient_tools_repository.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../../core/theme/app_theme.dart';

class NearestPage extends StatefulWidget {
  const NearestPage({
    super.key,
    required this.clinicId,
    required this.timezone,
    required this.tools,
  });
  final String clinicId, timezone;
  final PatientToolsRepository tools;
  @override
  State<NearestPage> createState() => _NearestPageState();
}

class _NearestPageState extends State<NearestPage> {
  String? specialty;
  NearestResults? result;
  FailureKind? failure;
  bool loading = true;
  RequestCancellation token = RequestCancellation();
  int request = 0;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    token.cancel();
    token = RequestCancellation();
    final current = ++request;
    setState(() {
      loading = true;
      failure = null;
    });
    try {
      final data = await widget.tools.nearest(
        widget.clinicId,
        specialty,
        token,
      );
      if (mounted && current == request) setState(() => result = data);
    } on AppException catch (e) {
      if (mounted && current == request && e.kind != FailureKind.cancelled) {
        setState(() => failure = e.kind);
      }
    } finally {
      if (mounted && current == request) setState(() => loading = false);
    }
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
        zone = tz.getLocation(widget.timezone);
    final now = tz.TZDateTime.now(zone),
        today = DateTime(now.year, now.month, now.day);
    final days = <DateTime, List<NearestAppointment>>{};
    for (final a in result?.items ?? const <NearestAppointment>[]) {
      final local = tz.TZDateTime.from(a.startsAt, zone);
      days
          .putIfAbsent(DateTime(local.year, local.month, local.day), () => [])
          .add(a);
    }
    String dayLabel(DateTime day) {
      final date = DateFormat('EEEE, d MMMM', locale).format(day),
          diff = day.difference(today).inDays;
      return diff == 0
          ? '${t.today} · $date'
          : diff == 1
          ? '${t.tomorrow} · $date'
          : toBeginningOfSentenceCase(date, locale);
    }

    return AppScaffold(
      title: t.nearestAvailable,
      child: RefreshIndicator(
        onRefresh: load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: AppColors.heroGradient,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: Row(
                children: [
                  AppIconTile(
                    icon: PhosphorIconsDuotone.lightning,
                    tone: AppTone(Colors.white, AppColors.blue),
                    size: 48,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.nearestHelp,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${t.clinicTimezone}: ${widget.timezone}',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: .8),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (result != null && result!.specialties.isNotEmpty)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                child: Row(
                  children: [
                    for (final (id, label) in [
                      (null, t.allSpecialties),
                      for (final s in result!.specialties.entries)
                        (s.key, localized(s.value, locale)),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          showCheckmark: false,
                          label: Text(label),
                          selected: specialty == id,
                          onSelected: loading
                              ? null
                              : (_) {
                                  setState(() => specialty = id);
                                  load();
                                },
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            if (loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: LinearProgressIndicator(),
              ),
            if (failure != null)
              AppErrorView(message: failureMessage(t, failure), retry: load),
            if (!loading && failure == null && result?.items.isEmpty == true)
              AppEmptyState(
                title: t.noAvailableTimes,
                icon: PhosphorIconsDuotone.calendarX,
              ),
            if (!loading && failure == null)
              for (final day in days.entries) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 12, 4, 10),
                  child: Row(
                    children: [
                      Icon(
                        PhosphorIconsBold.calendarBlank,
                        size: 15,
                        color: day.key == today
                            ? AppColors.blue
                            : AppColors.secondary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          dayLabel(day.key),
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                color: day.key == today
                                    ? AppColors.blue
                                    : AppColors.text,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
                for (final a in day.value)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _NearestCard(item: a, zone: zone),
                  ),
              ],
            if (result != null) ...[
              const SizedBox(height: 8),
              AppMeta(
                icon: PhosphorIconsBold.magnifyingGlass,
                label:
                    '${t.searchedUntil}: ${DateTime.tryParse(result!.searchedUntil) == null ? result!.searchedUntil : DateFormat('d MMMM y', locale).format(DateTime.parse(result!.searchedUntil))}',
              ),
            ],
            if (result?.limited == true)
              Container(
                margin: const EdgeInsets.only(top: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTone.amber.background,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(
                      PhosphorIconsBold.info,
                      size: 18,
                      color: AppTone.amber.foreground,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        t.searchLimited,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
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

class _NearestCard extends StatelessWidget {
  const _NearestCard({required this.item, required this.zone});
  final NearestAppointment item;
  final tz.Location zone;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!,
        locale = Localizations.localeOf(context).languageCode,
        local = tz.TZDateTime.from(item.startsAt, zone);
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 70,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.lightBlue,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    const Icon(
                      PhosphorIconsBold.clock,
                      size: 16,
                      color: AppColors.blue,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat('HH:mm').format(local),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.blue,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      localized(item.doctorName, locale),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      localized(item.serviceName, locale),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    AppBadge(
                      label: rub(item.price, locale),
                      tone: AppTone.amber,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: () => context.push(
                Uri(
                  path: '/booking',
                  queryParameters: {
                    'doctorId': item.doctorId,
                    'serviceId': item.serviceId,
                    'date': DateFormat('yyyy-MM-dd').format(local),
                  },
                ).toString(),
              ),
              child: Text(t.confirmBooking),
            ),
          ),
        ],
      ),
    );
  }
}

class WaitlistPage extends StatefulWidget {
  const WaitlistPage({super.key, required this.clinicId, required this.tools});
  final String clinicId;
  final PatientToolsRepository tools;
  @override
  State<WaitlistPage> createState() => _WaitlistPageState();
}

class _WaitlistPageState extends State<WaitlistPage> {
  final token = RequestCancellation();
  List<WaitlistEntry> entries = [];
  bool loading = true;
  String? busy;
  FailureKind? failure;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      failure = null;
    });
    try {
      final rows = await widget.tools.waitlist(widget.clinicId, token);
      if (mounted) setState(() => entries = rows);
    } on AppException catch (e) {
      if (mounted && e.kind != FailureKind.cancelled) {
        setState(() => failure = e.kind);
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    token.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).languageCode;
    return AppScaffold(
      title: t.waitlist,
      child: RefreshIndicator(
        onRefresh: load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTone.violet.background,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: Row(
                children: [
                  AppIconTile(
                    icon: PhosphorIconsDuotone.hourglassMedium,
                    tone: AppTone(Colors.white, AppTone.violet.foreground),
                    size: 48,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      t.waitlistHelp,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (loading)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: LinearProgressIndicator(),
              ),
            if (failure != null)
              AppErrorView(message: failureMessage(t, failure), retry: load),
            if (!loading && failure == null && entries.isEmpty)
              AppEmptyState(
                title: t.waitlistEmpty,
                icon: PhosphorIconsDuotone.hourglassMedium,
              ),
            for (final w in entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _WaitDate(day: w.day, locale: locale),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  localized(w.doctorName, locale),
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                Text(
                                  localized(w.serviceName, locale),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                const SizedBox(height: 8),
                                AppBadge(
                                  label: switch (w.state) {
                                    'waiting' => t.waitlistWaiting,
                                    'notified' => t.waitlistNotified,
                                    _ => t.cancelled,
                                  },
                                  tone: switch (w.state) {
                                    'waiting' => AppTone.violet,
                                    'notified' => AppTone.green,
                                    _ => AppTone.slate,
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.only(top: 12, bottom: 4),
                        child: Divider(),
                      ),
                      Wrap(
                        spacing: 4,
                        children: [
                          TextButton.icon(
                            onPressed: () => context.push(
                              Uri(
                                path: '/booking',
                                queryParameters: {
                                  'doctorId': w.doctorId,
                                  'serviceId': w.serviceId,
                                  'date': w.day,
                                },
                              ).toString(),
                            ),
                            icon: const Icon(PhosphorIconsBold.clock, size: 16),
                            label: Text(t.availableTimes),
                          ),
                          if (w.state == 'waiting')
                            TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.danger,
                              ),
                              onPressed: busy != null
                                  ? null
                                  : () async {
                                      setState(() => busy = w.id);
                                      try {
                                        await widget.tools.leaveWaitlist(
                                          widget.clinicId,
                                          w.id,
                                        );
                                        if (mounted) await load();
                                      } on AppException catch (e) {
                                        if (mounted) {
                                          setState(() => failure = e.kind);
                                        }
                                      } finally {
                                        if (mounted) {
                                          setState(() => busy = null);
                                        }
                                      }
                                    },
                              child: Text(t.leaveWaitlist),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _WaitDate extends StatelessWidget {
  const _WaitDate({required this.day, required this.locale});
  final String day, locale;
  @override
  Widget build(BuildContext context) {
    final date = DateTime.tryParse(day);
    return Container(
      width: 60,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: AppTone.violet.background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: date == null
          ? Text(day, textAlign: TextAlign.center)
          : Column(
              children: [
                Text(
                  DateFormat('EE', locale).format(date).toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppTone.violet.foreground,
                  ),
                ),
                Text(
                  '${date.day}',
                  style: const TextStyle(
                    fontSize: 22,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                Text(
                  DateFormat('MMM', locale).format(date).replaceAll('.', ''),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ),
    );
  }
}
