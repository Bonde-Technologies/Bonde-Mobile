import 'package:bonde/core/widgets/grain_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GrainPainter', () {
    test('shouldRepaint is true when any property changes', () {
      const base = GrainPainter(
        opacity: 0.025,
        density: 0.15,
        seed: 42,
        pixelSize: 2.0,
      );

      expect(base.shouldRepaint(const GrainPainter()), isFalse);
      expect(base.shouldRepaint(const GrainPainter(opacity: 0.05)), isTrue);
      expect(base.shouldRepaint(const GrainPainter(density: 0.3)), isTrue);
      expect(base.shouldRepaint(const GrainPainter(seed: 7)), isTrue);
      expect(base.shouldRepaint(const GrainPainter(pixelSize: 3.0)), isTrue);
    });

    testWidgets('mounts as a CustomPaint with the configured painter', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: CustomPaint(
            painter: GrainPainter(opacity: 0.025, density: 0.15),
            child: SizedBox(width: 100, height: 100),
          ),
        ),
      );

      final paint = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .firstWhere((w) => w.painter is GrainPainter);
      final painter = paint.painter! as GrainPainter;
      expect(painter.opacity, 0.025);
      expect(painter.density, 0.15);
      expect(painter.seed, 42);
    });
  });
}
