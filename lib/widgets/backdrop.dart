import 'package:flutter/material.dart';

import '../configs/app_theme.dart';

/// Page background with a soft coloured glow in a corner for depth.
class Backdrop extends StatelessWidget {
  const Backdrop({
    super.key,
    required this.child,
    this.glow = AppColors.neon,
    this.alignment = Alignment.topRight,
    this.backgroundImage,
    this.imageOverlay = Colors.white,
    this.imageOverlayOpacity = 0.72,
  });

  final Widget child;
  final Color glow;
  final Alignment alignment;
  final String? backgroundImage;
  final Color imageOverlay;
  final double imageOverlayOpacity;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        if (backgroundImage case final image?)
          Positioned.fill(
            child: Image.asset(
              image,
              fit: BoxFit.cover,
              alignment: Alignment.center,
            ),
          ),
        if (backgroundImage != null)
          Positioned.fill(
            child: ColoredBox(
              color: imageOverlay.withValues(alpha: imageOverlayOpacity),
            ),
          ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: alignment,
                radius: 1.0,
                colors: [glow.withValues(alpha: 0.16), Colors.transparent],
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
