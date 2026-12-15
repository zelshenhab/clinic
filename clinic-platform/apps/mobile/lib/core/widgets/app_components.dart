import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../theme/app_theme.dart';
import 'liquid_glass.dart';
import '../localization/app_localizations.dart';

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.busy = false,
    this.icon,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      onPressed: busy ? null : onPressed,
      child: busy
          ? Semantics(
              label: AppLocalizations.of(context)!.loading,
              child: const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(child: Text(label, textAlign: TextAlign.center)),
                if (icon != null) ...[
                  const SizedBox(width: 10),
                  Icon(icon, size: 18),
                ],
              ],
            ),
    ),
  );
}

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });
  final Widget child;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    // iPhone: flat grouped cells like the iOS system apps.
    final ios = context.useGlass;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(ios ? 22 : AppRadius.card),
        border: ios ? null : Border.all(color: p.border.withValues(alpha: .7)),
        boxShadow: ios
            ? null
            : [
                BoxShadow(
                  color: p.shadow.withValues(alpha: p.isDark ? .35 : .05),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
      ),
      child: child,
    );
  }
}

// Rounded colored square holding an icon; duotone icons get a tinted second layer.
class AppIconTile extends StatelessWidget {
  const AppIconTile({
    super.key,
    required this.icon,
    this.tone = AppTone.blue,
    this.size = 48,
    this.vivid,
  });
  final IconData icon;
  final AppTone tone;
  final double size;

  /// Glossy gradient tile. Defaults to vivid for tiles of 40px and larger;
  /// small inline tiles stay soft so dense lists remain calm.
  final bool? vivid;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * .3);
    if (!(vivid ?? size >= 40)) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: tone.bg(context),
          borderRadius: radius,
        ),
        alignment: Alignment.center,
        child: PhosphorIcon(
          icon,
          size: size * .54,
          color: tone.fg(context),
          duotoneSecondaryColor: tone.fg(context),
          duotoneSecondaryOpacity: .28,
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: tone.gradient,
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: tone.color.withValues(alpha: .30),
            blurRadius: size * .32,
            offset: Offset(0, size * .12),
          ),
        ],
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: Colors.white.withValues(alpha: .18)),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: .22),
            Colors.white.withValues(alpha: 0),
          ],
          stops: const [0, .5],
        ),
      ),
      alignment: Alignment.center,
      child: PhosphorIcon(
        icon,
        size: size * .52,
        color: context.palette.surface,
        duotoneSecondaryColor: Colors.white,
        duotoneSecondaryOpacity: .42,
      ),
    );
  }
}

class AppBadge extends StatelessWidget {
  const AppBadge({super.key, required this.label, this.tone = AppTone.blue});
  final String label;
  final AppTone tone;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: tone.bg(context),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: tone.fg(context),
      ),
    ),
  );
}

class AppMeta extends StatelessWidget {
  const AppMeta({super.key, required this.icon, required this.label});
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 15, color: context.palette.secondary),
      const SizedBox(width: 6),
      Flexible(
        child: Text(label, style: Theme.of(context).textTheme.bodySmall),
      ),
    ],
  );
}

class AppSectionHeader extends StatelessWidget {
  const AppSectionHeader({
    super.key,
    required this.title,
    this.action,
    this.onAction,
  });
  final String title;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 28, bottom: 12),
    child: Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        if (action != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              minimumSize: const Size(0, 36),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(action!),
                const SizedBox(width: 4),
                const Icon(PhosphorIconsBold.caretRight, size: 14),
              ],
            ),
          ),
      ],
    ),
  );
}

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    this.validator,
    this.keyboardType,
    this.maxLength,
    this.autofillHints,
    this.icon,
  });
  final TextEditingController controller;
  final String label;
  final IconData? icon;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final int? maxLength;
  final Iterable<String>? autofillHints;
  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    decoration: InputDecoration(
      labelText: label,
      counterText: '',
      prefixIcon: icon == null
          ? null
          : Icon(icon, size: 20, color: context.palette.secondary),
    ),
    validator: validator,
    keyboardType: keyboardType,
    maxLength: maxLength,
    autofillHints: autofillHints,
  );
}

class AppErrorView extends StatelessWidget {
  const AppErrorView({super.key, required this.message, required this.retry});
  final String message;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      children: [
        const AppIconTile(
          icon: PhosphorIconsDuotone.cloudSlash,
          tone: AppTone.slate,
          size: 64,
        ),
        const SizedBox(height: 16),
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 20),
        AppButton(label: AppLocalizations.of(context)!.retry, onPressed: retry),
      ],
    ),
  );
}

class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.title,
    this.body,
    this.icon = PhosphorIconsDuotone.calendarBlank,
    this.tone = AppTone.blue,
    this.action,
  });
  final String title;
  final String? body;
  final IconData icon;
  final AppTone tone;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
    child: Column(
      children: [
        AppEmptyArt(icon: icon, tone: tone),
        const SizedBox(height: 20),
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium,
          textAlign: TextAlign.center,
        ),
        if (body != null) ...[
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300),
            child: Text(
              body!,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.palette.secondary,
                fontSize: 14,
                height: 1.45,
              ),
            ),
          ),
        ],
        if (action != null) ...[const SizedBox(height: 20), action!],
      ],
    ),
  );
}

// Small illustration for empty states: the icon tile sits on two soft rings
// with a few accent dots, so empty screens feel designed rather than blank.
class AppEmptyArt extends StatelessWidget {
  const AppEmptyArt({
    super.key,
    required this.icon,
    this.tone = AppTone.blue,
    this.size = 132,
  });
  final IconData icon;
  final AppTone tone;
  final double size;
  @override
  Widget build(BuildContext context) {
    final soft = tone.bg(context);
    Widget dot(double d, double opacity) => Container(
      width: d,
      height: d,
      decoration: BoxDecoration(
        color: tone.color.withValues(alpha: opacity),
        shape: BoxShape.circle,
      ),
    );
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: soft.withValues(alpha: .45),
              ),
            ),
            Container(
              width: size * .74,
              height: size * .74,
              decoration: BoxDecoration(shape: BoxShape.circle, color: soft),
            ),
            AppIconTile(icon: icon, tone: tone, size: size * .44),
            Positioned(top: size * .1, right: size * .12, child: dot(10, .5)),
            Positioned(
              bottom: size * .16,
              left: size * .06,
              child: dot(7, .35),
            ),
            Positioned(top: size * .3, left: size * .02, child: dot(5, .25)),
          ],
        ),
      ),
    );
  }
}

class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.child,
    this.title,
    this.actions,
    this.bottom,
  });
  final Widget child;
  final String? title;
  final List<Widget>? actions;
  // Pinned action area (for example a booking bar), drawn above the safe area.
  final Widget? bottom;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: title == null
        ? null
        : AppBar(
            title: Text(title!),
            actions: actions == null
                ? null
                : [...actions!, if (context.useGlass) const SizedBox(width: 8)],
            leadingWidth: context.useGlass ? 68 : null,
            leading:
                context.useGlass &&
                    ModalRoute.of(context)!.impliesAppBarDismissal
                ? Padding(
                    padding: const EdgeInsetsDirectional.only(start: 16),
                    child: Center(
                      child: GlassIconButton(
                        icon: PhosphorIconsBold.caretLeft,
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).backButtonTooltip,
                        onPressed: () => Navigator.maybePop(context),
                      ),
                    ),
                  )
                : null,
          ),
    bottomNavigationBar: bottom == null
        ? null
        : AppBottomActionBar(child: bottom!),
    body: SafeArea(
      bottom: bottom == null,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: child,
        ),
      ),
    ),
  );
}

Future<bool> confirmationDialog(
  BuildContext context, {
  required String title,
  required String body,
  required String confirm,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirm),
          ),
        ],
      ),
    ) ??
    false;

/// List padding that also clears translucent bars drawn over the content
/// (the iPhone glass header and tab bar). Zero extra elsewhere.
EdgeInsets scrollInsets(BuildContext context, EdgeInsets base) {
  final pad = MediaQuery.paddingOf(context);
  return base.copyWith(
    top: base.top + pad.top,
    bottom: base.bottom + pad.bottom,
  );
}

// Quiet explanatory line at the top of a page. Replaces tinted banners so the
// page content, not the help text, carries the visual weight.
class AppPageIntro extends StatelessWidget {
  const AppPageIntro(this.text, {super.key, this.detail});
  final String text;
  final String? detail;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text,
          style: TextStyle(
            color: context.palette.secondary,
            fontSize: 14,
            height: 1.45,
          ),
        ),
        if (detail != null) ...[
          const SizedBox(height: 6),
          Text(
            detail!,
            style: TextStyle(
              color: context.palette.secondary.withValues(alpha: .8),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    ),
  );
}

// Frosted bar pinned to the bottom of a page with the page's main action.
class AppBottomActionBar extends StatelessWidget {
  const AppBottomActionBar({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.palette.surface,
      border: Border(top: BorderSide(color: context.palette.border)),
      boxShadow: [
        BoxShadow(
          color: context.palette.shadow,
          blurRadius: 18,
          offset: const Offset(0, -4),
        ),
      ],
    ),
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: child,
          ),
        ),
      ),
    ),
  );
}
