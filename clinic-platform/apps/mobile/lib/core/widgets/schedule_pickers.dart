import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../theme/app_theme.dart';

// Shared day and time pickers for booking and rescheduling.
class AppDayChip extends StatelessWidget {
  const AppDayChip({
    super.key,
    required this.day,
    required this.locale,
    required this.selected,
    this.onTap,
  });
  final DateTime day;
  final String locale;
  final bool selected;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final foreground = selected ? Colors.white : context.palette.text;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 58,
          decoration: BoxDecoration(
            color: selected ? context.palette.primary : context.palette.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? context.palette.primary
                  : context.palette.border,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: context.palette.primary.withValues(alpha: .25),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                DateFormat('EE', locale).format(day).toUpperCase(),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? Colors.white.withValues(alpha: .85)
                      : context.palette.secondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${day.day}',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: foreground,
                ),
              ),
              Text(
                DateFormat('MMM', locale).format(day).replaceAll('.', ''),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? Colors.white.withValues(alpha: .85)
                      : context.palette.secondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AppCalendarChip extends StatelessWidget {
  const AppCalendarChip({super.key, required this.label, this.onTap});
  final String label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(16),
    onTap: onTap,
    child: Container(
      width: 84,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: context.palette.primarySoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            PhosphorIconsBold.calendarPlus,
            color: context.palette.primary,
            size: 20,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: context.palette.primary,
            ),
          ),
        ],
      ),
    ),
  );
}

class AppSlotChip extends StatelessWidget {
  const AppSlotChip({
    super.key,
    required this.label,
    required this.selected,
    this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? context.palette.primary : context.palette.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? context.palette.primary : context.palette.border,
            width: 1.2,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : context.palette.text,
          ),
        ),
      ),
    ),
  );
}
