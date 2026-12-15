import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../../../core/cancellation/request_cancellation.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../appointments/domain/repositories/patient_tools_repository.dart';
import '../../../clinic_selection/domain/entities/clinic.dart';

const _star = Color(0xFFF5A524);

/// "★ 4.8 · 12 reviews". Renders nothing until a doctor has a published review.
class RatingBadge extends StatelessWidget {
  const RatingBadge({
    super.key,
    required this.rating,
    required this.count,
    this.compact = false,
  });
  final double? rating;
  final int count;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    if (rating == null || count == 0) return const SizedBox.shrink();
    final t = AppLocalizations.of(context)!,
        locale = Localizations.localeOf(context).languageCode,
        value = NumberFormat('0.0', locale).format(rating);
    // One Text.rich so it wraps on narrow screens instead of overflowing.
    return Semantics(
      label: '${t.ratingOutOf(value)}, ${t.reviewsCount(count)}',
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          children: [
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(end: 4),
                child: Icon(
                  PhosphorIconsFill.star,
                  size: compact ? 14 : 16,
                  color: _star,
                ),
              ),
            ),
            TextSpan(
              text: value,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: compact ? 12.5 : 13.5,
                color: context.palette.text,
              ),
            ),
            TextSpan(
              text: compact ? ' ($count)' : '  ·  ${t.reviewsCount(count)}',
              style: TextStyle(
                fontSize: compact ? 12 : 13,
                color: context.palette.secondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Earliest bookable time per doctor for one clinic. One request feeds every
/// doctor card on screen and is reused for two minutes.
class DoctorNextSlots {
  DoctorNextSlots(this.tools, {DateTime Function()? now})
    : _now = now ?? DateTime.now;
  final PatientToolsRepository tools;
  final DateTime Function() _now;
  final _cache = <String, (DateTime, Future<Map<String, DateTime>>)>{};
  static const ttl = Duration(minutes: 2);

  Future<Map<String, DateTime>> forClinic(String clinic) {
    final hit = _cache[clinic];
    if (hit != null && _now().difference(hit.$1) < ttl) return hit.$2;
    // Future.sync turns a synchronous throw into a failed future as well.
    final future =
        Future.sync(() => tools.nearest(clinic, null, RequestCancellation()))
            .then((result) {
              final earliest = <String, DateTime>{};
              for (final slot in result.items) {
                final current = earliest[slot.doctorId];
                if (current == null || slot.startsAt.isBefore(current)) {
                  earliest[slot.doctorId] = slot.startsAt;
                }
              }
              return earliest;
            })
            .catchError((Object error) {
              // A hint, not a feature: on failure show nothing and retry later.
              AppException.from(error);
              _cache.remove(clinic);
              return <String, DateTime>{};
            });
    _cache[clinic] = (_now(), future);
    return future;
  }

  void clear() => _cache.clear();
}

/// Makes [DoctorNextSlots] and the selected clinic available to doctor cards.
/// Cards render without the hint when no scope is present (tests, previews).
class NextSlotsScope extends InheritedWidget {
  const NextSlotsScope({
    super.key,
    required this.slots,
    required this.clinic,
    required super.child,
  });
  final DoctorNextSlots slots;
  final Clinic? clinic;
  static NextSlotsScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NextSlotsScope>();
  @override
  bool updateShouldNotify(NextSlotsScope old) =>
      old.slots != slots || old.clinic?.id != clinic?.id;
}

/// Green "Next: Tomorrow, 12:00" pill; hidden while loading or when no slot.
class NextSlotLabel extends StatelessWidget {
  const NextSlotLabel({super.key, required this.doctorId, this.short = false});
  final String doctorId;
  // Just the time ("Tomorrow, 12:00") for tight spaces such as bottom bars.
  final bool short;
  @override
  Widget build(BuildContext context) {
    final scope = NextSlotsScope.maybeOf(context), clinic = scope?.clinic;
    if (scope == null || clinic == null) return const SizedBox.shrink();
    return FutureBuilder<Map<String, DateTime>>(
      future: scope.slots.forClinic(clinic.id),
      builder: (context, snapshot) {
        final start = snapshot.data?[doctorId];
        if (start == null) return const SizedBox.shrink();
        final text = formatSlot(context, start, clinic.timezone);
        return Semantics(
          label: AppLocalizations.of(context)!.nextFreeSlot(text),
          excludeSemantics: true,
          child: Container(
            padding: const EdgeInsets.fromLTRB(8, 4, 10, 4),
            decoration: BoxDecoration(
              color: AppTone.green.bg(context),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  PhosphorIconsBold.lightning,
                  size: 13,
                  color: AppTone.green.fg(context),
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    short
                        ? text
                        : AppLocalizations.of(context)!.nextFreeSlot(text),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppTone.green.fg(context),
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// "Today, 12:00" / "Tomorrow, 12:00" / "Wed, 17 Dec, 12:00" in clinic time.
String formatSlot(BuildContext context, DateTime start, String timezone) {
  final t = AppLocalizations.of(context)!,
      locale = Localizations.localeOf(context).languageCode;
  tz.Location zone;
  try {
    zone = tz.getLocation(timezone);
  } catch (_) {
    zone = tz.UTC;
  }
  final local = tz.TZDateTime.from(start, zone),
      now = tz.TZDateTime.now(zone),
      days = DateTime(
        local.year,
        local.month,
        local.day,
      ).difference(DateTime(now.year, now.month, now.day)).inDays,
      time = DateFormat('HH:mm', locale).format(local);
  return switch (days) {
    0 => '${t.today}, $time',
    1 => '${t.tomorrow}, $time',
    _ =>
      '${DateFormat('EE, d MMM', locale).format(local).replaceAll('.', '')}, $time',
  };
}
