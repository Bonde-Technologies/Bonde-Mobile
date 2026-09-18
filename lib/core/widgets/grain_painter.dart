import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Paints a deterministic grayscale grain (2px dots) across the surface.
class GrainPainter extends CustomPainter {
  const GrainPainter({
    this.opacity = 0.025,
    this.density = 0.15,
    this.seed = 42,
    this.pixelSize = 2.0,
  });

  /// Max alpha applied to each grain dot.
  final double opacity;

  /// Chance (0-1) that a pixel is marked as grain.
  final double density;

  /// Seed for the deterministic [math.Random] stream.
  final int seed;

  /// Edge length of each grain square in logical pixels.
  final double pixelSize;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(seed);
    final paint = Paint();

    final width = size.width.toInt();
    final height = size.height.toInt();

    for (double x = 0; x < width; x += pixelSize) {
      for (double y = 0; y < height; y += pixelSize) {
        if (random.nextDouble() < density) {
          final value = random.nextDouble();
          paint.color = (value > 0.5 ? Colors.white : Colors.black).withValues(
            alpha: random.nextDouble() * opacity,
          );
          canvas.drawRect(Rect.fromLTWH(x, y, pixelSize, pixelSize), paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(GrainPainter oldDelegate) =>
      oldDelegate.opacity != opacity ||
      oldDelegate.density != density ||
      oldDelegate.seed != seed ||
      oldDelegate.pixelSize != pixelSize;
}
