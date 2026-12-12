import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../appointments/domain/repositories/patient_tools_repository.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/localization/failure_message.dart';
import '../../../../core/network/scoped_list_cubit.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/medical_icons.dart';
import '../../../../core/widgets/app_components.dart';
import '../../../../core/widgets/app_skeleton.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/catalog_format.dart';
import '../../domain/entities/clinic_notification.dart';
import '../../../../core/widgets/motion.dart';
import '../bloc/notifications_cubit.dart';

MedicalIcon notificationVisual(String kind) => switch (kind) {
  'booked' => (icon: PhosphorIconsDuotone.calendarPlus, tone: AppTone.blue),
  'confirmed' => (icon: PhosphorIconsDuotone.checkCircle, tone: AppTone.green),
  'cancelled' => (icon: PhosphorIconsDuotone.xCircle, tone: AppTone.rose),
  'rescheduled' => (
    icon: PhosphorIconsDuotone.arrowsClockwise,
    tone: AppTone.amber,
  ),
  'waitlist' => (
    icon: PhosphorIconsDuotone.hourglassMedium,
    tone: AppTone.violet,
  ),
  'document' => (icon: PhosphorIconsDuotone.fileText, tone: AppTone.teal),
  _ => (icon: PhosphorIconsDuotone.bellRinging, tone: AppTone.indigo),
};

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key, required this.clinicId, this.tools});
  final String clinicId;
  final PatientToolsRepository? tools;
  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  @override
  void initState() {
    super.initState();
    context.read<NotificationsCubit>().load(widget.clinicId);
  }

  @override
  void didUpdateWidget(covariant NotificationsPage old) {
    super.didUpdateWidget(old);
    if (old.clinicId != widget.clinicId) {
      context.read<NotificationsCubit>().load(widget.clinicId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return AppScaffold(
      title: t.notifications,
      child: BlocBuilder<NotificationsCubit, ListState<ClinicNotification>>(
        builder: (context, state) {
          final unread = state.items.where((n) => n.readAt == null).toList(),
              read = state.items.where((n) => n.readAt != null).toList();
          Widget card(ClinicNotification n, int i) => AppEntrance(
            key: ValueKey(n.id),
            index: i,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _NotificationCard(
                notice: n,
                clinicId: widget.clinicId,
                tools: widget.tools,
              ),
            ),
          );
          return RefreshIndicator(
            onRefresh: () =>
                context.read<NotificationsCubit>().load(widget.clinicId),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                if (state.clinicId != widget.clinicId ||
                    state.status == ListStatus.initial ||
                    state.status == ListStatus.loading)
                  const AppSkeleton()
                else if (state.status == ListStatus.error)
                  AppErrorView(
                    message: failureMessage(t, state.failure),
                    retry: () => context.read<NotificationsCubit>().load(
                      widget.clinicId,
                    ),
                  )
                else if (state.items.isEmpty)
                  AppEmptyState(
                    title: t.noNotifications,
                    body: t.noNotificationsBody,
                    icon: PhosphorIconsDuotone.bellSimple,
                    tone: AppTone.indigo,
                  )
                else ...[
                  if (unread.isNotEmpty) ...[
                    _Section(label: t.newNotifications, count: unread.length),
                    for (final (i, n) in unread.indexed) card(n, i),
                  ],
                  if (read.isNotEmpty) ...[
                    _Section(label: t.earlierNotifications),
                    for (final (i, n) in read.indexed)
                      card(n, unread.length + i),
                  ],
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.label, this.count});
  final String label;
  final int? count;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 8, 4, 10),
    child: Row(
      children: [
        Text(
          label.toUpperCase(),
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: context.palette.secondary),
        ),
        if (count != null) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: context.palette.primary,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '$count',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.notice,
    required this.clinicId,
    this.tools,
  });
  final ClinicNotification notice;
  final String clinicId;
  final PatientToolsRepository? tools;
  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode,
        visual = notificationVisual(notice.kind),
        unread = notice.readAt == null;
    return Container(
      decoration: BoxDecoration(
        color: unread
            ? context.palette.surface
            : context.palette.surface.withValues(alpha: .6),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: context.useGlass
            ? null
            : Border.all(
                color: unread
                    ? context.palette.primary.withValues(alpha: .25)
                    : context.palette.border.withValues(alpha: .7),
              ),
        boxShadow: unread && !context.useGlass
            ? [
                BoxShadow(
                  color: context.palette.shadow,
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIconTile(icon: visual.icon, tone: visual.tone, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        localized(notice.title, locale),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    if (unread)
                      Container(
                        width: 9,
                        height: 9,
                        margin: const EdgeInsets.only(top: 5, left: 8),
                        decoration: BoxDecoration(
                          color: context.palette.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(localized(notice.body, locale)),
                if (notice.createdAt != null) ...[
                  const SizedBox(height: 6),
                  AppMeta(
                    icon: PhosphorIconsBold.clock,
                    label: DateFormat(
                      'd MMM, HH:mm',
                      locale,
                    ).format(notice.createdAt!.toLocal()),
                  ),
                ],
                if (tools != null)
                  NotificationActions(
                    key: ValueKey(notice.id),
                    notice: notice,
                    clinic: clinicId,
                    tools: tools!,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class NotificationActions extends StatefulWidget {
  const NotificationActions({
    super.key,
    required this.notice,
    required this.clinic,
    required this.tools,
  });
  final ClinicNotification notice;
  final String clinic;
  final PatientToolsRepository tools;
  @override
  State<NotificationActions> createState() => _NotificationActionsState();
}

class _NotificationActionsState extends State<NotificationActions> {
  bool busy = false;
  FailureKind? failure;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!, n = widget.notice;
    const compact = Size(0, 38);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    minimumSize: compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: () => context.push(switch (n.kind) {
                    'waitlist' => '/waitlist',
                    'document' => '/documents',
                    _ => '/appointments',
                  }),
                  iconAlignment: IconAlignment.end,
                  icon: const PhosphorIcon(
                    PhosphorIconsBold.arrowRight,
                    size: 16,
                  ),
                  label: Text(
                    switch (n.kind) {
                      'waitlist' => t.waitlist,
                      'document' => t.medicalDocuments,
                      _ => t.appointments,
                    },
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
            if (n.readAt == null)
              IconButton(
                tooltip: t.markRead,
                color: context.palette.secondary,
                visualDensity: VisualDensity.compact,
                onPressed: busy
                    ? null
                    : () async {
                        setState(() => busy = true);
                        try {
                          await widget.tools.readNotification(
                            widget.clinic,
                            n.id,
                          );
                          if (context.mounted) {
                            await context.read<NotificationsCubit>().load(
                              widget.clinic,
                            );
                          }
                        } catch (error) {
                          final e = AppException.from(error);
                          if (mounted) setState(() => failure = e.kind);
                        } finally {
                          if (mounted) setState(() => busy = false);
                        }
                      },
                icon: busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const PhosphorIcon(PhosphorIconsBold.checks, size: 20),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: AppMeta(
                  icon: PhosphorIconsBold.checks,
                  label: t.readNotification,
                ),
              ),
          ],
        ),
        if (failure != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              failureMessage(t, failure),
              style: const TextStyle(color: AppColors.danger),
            ),
          ),
      ],
    );
  }
}
