import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';

// Brand header shared by the sign-in screens.
class AuthHero extends StatelessWidget {
  const AuthHero({super.key});
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Container(
      height: 150,
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(28),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -30,
            bottom: -40,
            child: Icon(
              PhosphorIconsDuotone.heartbeat,
              size: 190,
              color: Colors.white.withValues(alpha: .12),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    PhosphorIconsBold.heartbeat,
                    color: context.palette.primary,
                    size: 28,
                  ),
                ),
                Text(
                  t.appTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AuthNotice extends StatelessWidget {
  const AuthNotice({
    super.key,
    required this.icon,
    required this.tone,
    required this.text,
  });
  final IconData icon;
  final AppTone tone;
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: tone.bg(context),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        PhosphorIcon(icon, color: tone.fg(context), size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: context.palette.text,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
        ),
      ],
    ),
  );
}

// Gosuslugi (ESIA) sign-in is not connected yet: it needs the clinic's registration
// with the Ministry of Digital Development and a certified integration. Until then
// the button explains this instead of starting a flow that cannot complete.
class EsiaButton extends StatelessWidget {
  const EsiaButton({super.key});
  static const blue = Color(0xFF0D4CD3);
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Column(
      children: [
        Row(
          children: [
            const Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(t.or, style: Theme.of(context).textTheme.bodySmall),
            ),
            const Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: blue,
              backgroundColor: context.palette.surface,
              side: const BorderSide(color: blue, width: 1.4),
            ),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              builder: (sheet) => Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _EsiaMark(size: 56),
                    const SizedBox(height: 16),
                    Text(
                      t.esiaSoonTitle,
                      style: Theme.of(sheet).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(t.esiaSoonBody),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => Navigator.pop(sheet),
                        child: Text(t.gotIt),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const _EsiaMark(size: 26),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    t.esiaLogin,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppTone.amber.bg(context),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    t.soon,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppTone.amber.fg(context),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _EsiaMark extends StatelessWidget {
  const _EsiaMark({required this.size});
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: EsiaButton.blue,
      borderRadius: BorderRadius.circular(size * .28),
    ),
    child: Icon(
      PhosphorIconsFill.identificationBadge,
      color: Colors.white,
      size: size * .58,
    ),
  );
}
