import 'package:flutter/material.dart';
import '../localization/app_localizations.dart';
import '../theme/app_theme.dart';

class AppSkeleton extends StatefulWidget {
  const AppSkeleton({super.key});
  @override
  State<AppSkeleton> createState() => _AppSkeletonState();
}

class _AppSkeletonState extends State<AppSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: AppLocalizations.of(context)!.loading,
    child: AnimatedBuilder(
      animation: controller,
      builder: (context, _) => Opacity(
        opacity: MediaQuery.disableAnimationsOf(context)
            ? 1
            : .45 + controller.value * .4,
        child: Column(children: List.generate(3, (i) => const _SkeletonCard())),
      ),
    ),
  );
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();
  @override
  Widget build(BuildContext context) {
    Widget bar(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: context.palette.border,
        borderRadius: BorderRadius.circular(8),
      ),
    );
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: context.palette.border.withValues(alpha: .7)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: context.palette.border,
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: LayoutBuilder(
              builder: (context, size) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  bar(size.maxWidth * .7, 14),
                  const SizedBox(height: 10),
                  bar(size.maxWidth * .45, 10),
                  const SizedBox(height: 16),
                  bar(size.maxWidth, 36),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
