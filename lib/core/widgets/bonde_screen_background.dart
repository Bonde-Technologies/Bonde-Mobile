import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import 'grain_painter.dart';

/// Full-bleed solid screen background.
///
/// Paints the app base color ([Brand.background]) edge-to-edge. Intended to be
/// used as the bottom layer of a screen — either via the `background` param of
/// `BondeScaffold` or as the first child of a [Stack] on a standalone page.
class BondeSolidBackground extends StatelessWidget {
  const BondeSolidBackground({super.key, this.color = Brand.background});

  /// Base fill color; defaults to the app background token.
  final Color color;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: color,
    child: const SizedBox.expand(),
  );
}

/// Full-bleed screen background with the blurred glare overlay on top of the
/// solid base.
///
/// Layers [BondeSolidBackground] under `assets/images/background/
/// background-blur.png`, a transparent, full-screen glare that ships baked
/// into the asset. At runtime the glare is re-blurred via [ui.ImageFilter.blur]
/// so its glows spread softer, and a subtle [GrainPainter] film-grain topper is
/// added for texture. The glare is concentrated toward the top-left of the
/// image, so [alignment] anchors it there by default.
class BondeBlurBackground extends StatelessWidget {
  const BondeBlurBackground({
    super.key,
    this.color = Brand.background,
    this.overlayOpacity = 1.0,
    this.blurSigma = 3.0,
    this.showGrain = true,
    this.alignment = Alignment.topLeft,
  });

  /// Base fill color; defaults to the app background token.
  final Color color;

  /// Multiplier for the glare overlay's strength (0 disables it entirely).
  final double overlayOpacity;

  /// Gaussian blur radius applied to the glare overlay; 0 disables it.
  final double blurSigma;

  /// Whether to paint the subtle film-grain texture on top of the glare.
  final bool showGrain;

  /// Where the opacity-wrapped glare image is anchored on screen.
  final AlignmentGeometry alignment;

  static const String blurAsset =
      'assets/images/background/background-blur.png';

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: <Widget>[
      BondeSolidBackground(color: color),
      if (overlayOpacity > 0)
        Positioned.fill(
          child: Opacity(
            opacity: overlayOpacity.clamp(0.0, 1.0).toDouble(),
            child: ImageFiltered(
              imageFilter: ui.ImageFilter.blur(
                sigmaX: blurSigma.clamp(0.0, 24.0),
                sigmaY: blurSigma.clamp(0.0, 24.0),
              ),
              child: Image.asset(
                blurAsset,
                fit: BoxFit.cover,
                alignment: alignment,
                filterQuality: FilterQuality.medium,
              ),
            ),
          ),
        ),
      if (showGrain)
        const Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: GrainPainter()),
          ),
        ),
    ],
  );
}