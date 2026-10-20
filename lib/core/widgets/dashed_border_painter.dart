import 'package:flutter/material.dart';

/// Paints a dashed border around a rounded rectangle.
class DashedBorderPainter extends CustomPainter {
  const DashedBorderPainter({
    this.color = Colors.white,
    this.strokeWidth = 2.0,
    this.dashWidth = 6.0,
    this.dashSpace = 4.0,
    this.borderRadius = 24.0,
    this.horizontalLine = false,
  });

  final Color color;
  final double strokeWidth;
  final double dashWidth;
  final double dashSpace;
  final double borderRadius;
  final bool horizontalLine;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Radius.circular(borderRadius),
    );

    final dashPath = Path();
    for (final metric
        in (horizontalLine
                ? (Path()
                    ..moveTo(0, size.height / 2)
                    ..lineTo(size.width, size.height / 2))
                : (Path()..addRRect(rrect)))
            .computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        dashPath.addPath(
          metric.extractPath(distance, distance + dashWidth),
          Offset.zero,
        );
        distance += dashWidth + dashSpace;
      }
    }

    canvas.drawPath(dashPath, paint);
  }

  @override
  bool shouldRepaint(DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.dashWidth != dashWidth ||
      oldDelegate.dashSpace != dashSpace ||
      oldDelegate.borderRadius != borderRadius ||
      oldDelegate.horizontalLine != horizontalLine;
}

/// Convenience widget that pins a [DashedBorderPainter] around [child].
class DashedBorder extends StatelessWidget {
  const DashedBorder({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.strokeWidth = 2.0,
    this.dashWidth = 6.0,
    this.dashSpace = 4.0,
    this.borderRadius = 24.0,
    this.horizontalLine = false,
  });

  final Widget child;
  final Color color;
  final double strokeWidth;
  final double dashWidth;
  final double dashSpace;
  final double borderRadius;
  final bool horizontalLine;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: DashedBorderPainter(
      color: color,
      strokeWidth: strokeWidth,
      dashWidth: dashWidth,
      dashSpace: dashSpace,
      borderRadius: borderRadius,
      horizontalLine: horizontalLine,
    ),
    child: child,
  );
}
