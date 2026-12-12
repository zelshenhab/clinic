import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../theme/app_theme.dart';

// The app's mark: a white rounded tile with a gradient heartbeat. The native
// launch screens use PNG renders of this same widget, so the hand-off from the
// OS splash to the Flutter splash is seamless.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 96});
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: DecoratedBox(
      decoration: ShapeDecoration(
        color: Colors.white,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(size * .3),
        ),
      ),
      child: Center(
        child: ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) =>
              AppColors.heroGradient.createShader(bounds),
          child: Icon(
            PhosphorIconsBold.heartbeat,
            size: size * .54,
            color: Colors.white,
          ),
        ),
      ),
    ),
  );
}
