import 'dart:math' as math;
import 'package:flutter/material.dart';

// Shared motion tokens and widgets. Every effect is skipped when the device asks
// for reduced motion (MediaQuery.disableAnimations).
abstract final class AppMotion {
  static const fast = Duration(milliseconds: 140);
  static const medium = Duration(milliseconds: 260);
  static const entrance = Duration(milliseconds: 340);
  static const stagger = Duration(milliseconds: 45);
  static const curve = Curves.easeOutCubic;
}

// Fades a child in while lifting it a few pixels into place. `index` delays
// siblings slightly; the delay is capped so long lists still settle quickly.
class AppEntrance extends StatefulWidget {
  const AppEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.offset = 14,
  });
  final Widget child;
  final int index;
  final double offset;
  @override
  State<AppEntrance> createState() => _AppEntranceState();
}

class _AppEntranceState extends State<AppEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller;
  late final Animation<double> progress;

  // Created eagerly (not lazily) so dispose() never builds a ticker on a
  // deactivated element, which happens when reduced motion skips the build.
  @override
  void initState() {
    super.initState();
    final steps = math.min(widget.index, 6);
    controller = AnimationController(
      vsync: this,
      duration: AppMotion.entrance + AppMotion.stagger * steps,
    )..forward();
    progress = CurvedAnimation(
      parent: controller,
      curve: Interval(
        steps *
            AppMotion.stagger.inMilliseconds /
            controller.duration!.inMilliseconds,
        1,
        curve: AppMotion.curve,
      ),
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return AnimatedBuilder(
      animation: progress,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: progress.value,
        child: Transform.translate(
          offset: Offset(0, widget.offset * (1 - progress.value)),
          child: child,
        ),
      ),
    );
  }
}

// Shrinks its child slightly while a pointer is down, as touch feedback for
// tappable cards. It only listens, so taps still reach the child's own handlers.
class AppPressScale extends StatefulWidget {
  const AppPressScale({super.key, required this.child, this.scale = .975});
  final Widget child;
  final double scale;
  @override
  State<AppPressScale> createState() => _AppPressScaleState();
}

class _AppPressScaleState extends State<AppPressScale> {
  bool pressed = false;
  void set(bool value) {
    if (pressed != value) setState(() => pressed = value);
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (_) => set(true),
    onPointerUp: (_) => set(false),
    onPointerCancel: (_) => set(false),
    child: AnimatedScale(
      scale: pressed && !MediaQuery.disableAnimationsOf(context)
          ? widget.scale
          : 1,
      duration: AppMotion.fast,
      curve: AppMotion.curve,
      child: widget.child,
    ),
  );
}

// Cross-fades between loading, error and content states keyed by `state`.
class AppStateSwitcher extends StatelessWidget {
  const AppStateSwitcher({super.key, required this.state, required this.child});
  final Object state;
  final Widget child;
  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.medium,
    switchInCurve: AppMotion.curve,
    switchOutCurve: Curves.easeIn,
    // Passthrough keeps the parent's full width, so cards do not shrink to content.
    layoutBuilder: (current, previous) => Stack(
      fit: StackFit.passthrough,
      alignment: Alignment.topCenter,
      children: [...previous, ?current],
    ),
    child: KeyedSubtree(key: ValueKey(state), child: child),
  );
}

// Pops a small celebratory element in (for example the booking success mark).
class AppPopIn extends StatelessWidget {
  const AppPopIn({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 650),
      curve: Curves.elasticOut,
      child: child,
      builder: (context, value, child) => Opacity(
        opacity: value.clamp(0, 1),
        child: Transform.scale(scale: .6 + .4 * value, child: child),
      ),
    );
  }
}

// Success mark: a green disc pops in, then the tick draws itself. Shows the
// finished tick immediately when reduced motion is on.
class AppSuccessCheck extends StatelessWidget {
  const AppSuccessCheck({super.key, this.size = 52, this.color});
  final double size;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final tint = color ?? const Color(0xFF17924A);
    // Decorative: the receipt text next to it already announces success.
    Widget frame(double disc, double tick) => ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: Transform.scale(
          scale: disc,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color.lerp(tint, Colors.white, .18)!, tint],
              ),
              boxShadow: [
                BoxShadow(
                  color: tint.withValues(alpha: .28),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: CustomPaint(painter: _TickPainter(tick)),
          ),
        ),
      ),
    );
    if (MediaQuery.disableAnimationsOf(context)) return frame(1, 1);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      builder: (context, t, _) => frame(
        Curves.elasticOut.transform(math.min(t / .6, 1)).clamp(0, 1.2),
        Curves.easeOutCubic.transform(((t - .35) / .65).clamp(0, 1)),
      ),
    );
  }
}

class _TickPainter extends CustomPainter {
  _TickPainter(this.progress);
  final double progress;
  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final s = size.width;
    final path = Path()
      ..moveTo(s * .29, s * .52)
      ..lineTo(s * .44, s * .66)
      ..lineTo(s * .72, s * .37);
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * progress),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * .085
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_TickPainter old) => old.progress != progress;
}
