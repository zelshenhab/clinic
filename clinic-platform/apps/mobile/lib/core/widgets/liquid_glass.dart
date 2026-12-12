import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import 'motion.dart';

/// iOS 26 "Liquid Glass" used for the navigation layer on iPhone only:
/// a blurred, saturated pane with a light-catching rim and a soft sheen.
/// Content (cards, lists) stays solid, as Apple recommends.
class LiquidGlass extends StatelessWidget {
  const LiquidGlass({
    super.key,
    required this.child,
    this.radius = 999,
    this.tint,
    this.padding = EdgeInsets.zero,
    this.blur = 16,
    this.shadow = true,
  });
  final Widget child;
  final double radius;

  /// A tinted ("prominent") glass, e.g. the brand blue for primary actions.
  final Color? tint;
  final EdgeInsetsGeometry padding;
  final double blur;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final dark = context.palette.isDark;
    final shape = BorderRadius.circular(radius);
    final fill = tint != null
        ? tint!.withValues(alpha: dark ? .78 : .86)
        : dark
        ? Colors.white.withValues(alpha: .09)
        : Colors.white.withValues(alpha: .62);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: shadow
            ? [
                BoxShadow(
                  color: (tint ?? Colors.black).withValues(
                    alpha: tint != null ? .28 : (dark ? .4 : .1),
                  ),
                  blurRadius: 22,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: shape,
        child: BackdropFilter(
          filter: ui.ImageFilter.compose(
            outer: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
            inner: const ColorFilter.matrix(_saturate),
          ),
          child: CustomPaint(
            foregroundPainter: GlassRimPainter(
              radius: radius,
              dark: dark,
              tinted: tint != null,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: fill,
                gradient: glassSheen(dark: dark, tinted: tint != null),
              ),
              child: Padding(padding: padding, child: child),
            ),
          ),
        ),
      ),
    );
  }
}

/// Boosts the colours seen through the glass, like the system material.
const List<double> _saturate = [
  1.5, -.4, -.1, 0, 0, //
  -.2, 1.4, -.2, 0, 0, //
  -.1, -.4, 1.5, 0, 0, //
  0, 0, 0, 1, 0,
];

/// Soft top-down highlight that gives the pane its volume.
LinearGradient glassSheen({required bool dark, required bool tinted}) =>
    LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Colors.white.withValues(alpha: tinted ? .26 : (dark ? .10 : .32)),
        Colors.white.withValues(alpha: 0),
      ],
      stops: const [0, .55],
    );

/// The bright rim where light enters the glass (top-left) and a fainter
/// reflection on the opposite edge.
class GlassRimPainter extends CustomPainter {
  const GlassRimPainter({
    required this.radius,
    required this.dark,
    required this.tinted,
  });
  final double radius;
  final bool dark, tinted;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = radius.clamp(0, size.shortestSide / 2).toDouble();
    final rrect = RRect.fromRectAndRadius(rect.deflate(.6), Radius.circular(r));
    final strong = tinted ? .55 : (dark ? .38 : .95);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: strong),
          Colors.white.withValues(alpha: strong * .12),
          Colors.white.withValues(alpha: strong * .45),
        ],
        stops: const [0, .5, 1],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(GlassRimPainter old) =>
      old.radius != radius || old.dark != dark || old.tinted != tinted;
}

/// Round glass button used in navigation bars on iPhone.
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 44,
    this.tint,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;
  final Color? tint;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Semantics(
      button: true,
      label: tooltip,
      excludeSemantics: true,
      child: AppPressScale(
        scale: .9,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPressed == null
              ? null
              : () {
                  HapticFeedback.lightImpact();
                  onPressed!();
                },
          child: SizedBox.square(
            dimension: size,
            child: LiquidGlass(
              tint: tint,
              shadow: true,
              child: Center(
                child: Icon(
                  icon,
                  size: size * .46,
                  color: tint != null ? Colors.white : context.palette.text,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
