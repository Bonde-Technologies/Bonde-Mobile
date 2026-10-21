import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// Full-bleed solid screen background.
///
/// Paints the app base color ([Brand.background]) edge-to-edge. Intended to be
/// used as the bottom layer of a screen — either via the `background` param of
/// `BondeScaffold` or as the first child of a [Stack] on a standalone page.
class BondeSolidBackground extends StatelessWidget {
  const BondeSolidBackground({super.key, this.color});

  /// Base fill color; defaults to the app background token.
  final Color? color;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: color ?? Theme.of(context).scaffoldBackgroundColor,
    child: const SizedBox.expand(),
  );
}

/// Full-bleed screen background with the soft radial glow used by the auth
/// screens.
///
/// Paints the base color under a [RadialGradient] that blooms from a warm rust
/// tint ([glowColor]) upper-centre and fades out to the base color. Purely
/// procedural (no image asset), so the glow is always smooth and blur-free.
class BondeBlurBackground extends StatelessWidget {
  const BondeBlurBackground({
    super.key,
    this.color = Brand.background,
    this.overlayOpacity = 1.0,
  });

  /// Base fill color; defaults to the app background token.
  final Color color;

  /// Multiplier for the glow's strength (0 disables it entirely).
  final double overlayOpacity;

  /// Warm rust tint at the heart of the glow.
  static const Color glowColor = Color(0xFF38150C);

  /// Upper-centre anchor of the radial glow.
  static const Alignment glowCenter = Alignment(0.0, -0.2);

  /// Normalised outer radius of the radial glow.
  static const double glowRadius = 0.8;

  @override
  Widget build(BuildContext context) {
    final opacity = overlayOpacity.clamp(0.0, 1.0).toDouble();
    final glow = Color.lerp(color, glowColor, opacity)!;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: glowCenter,
          radius: glowRadius,
          colors: <Color>[glow, color],
        ),
      ),
    );
  }
}
