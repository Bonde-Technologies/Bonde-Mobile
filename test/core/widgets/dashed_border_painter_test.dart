import 'package:bonde/core/widgets/dashed_border_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DashedBorderPainter', () {
    test('shouldRepaint is true when any property changes', () {
      const base = DashedBorderPainter(
        color: Colors.white,
        strokeWidth: 2,
        dashWidth: 6,
        dashSpace: 4,
        borderRadius: 24,
      );

      expect(base.shouldRepaint(const DashedBorderPainter()), isFalse);
      expect(
        base.shouldRepaint(const DashedBorderPainter(color: Colors.black)),
        isTrue,
      );
      expect(
        base.shouldRepaint(const DashedBorderPainter(strokeWidth: 3)),
        isTrue,
      );
      expect(
        base.shouldRepaint(const DashedBorderPainter(dashWidth: 8)),
        isTrue,
      );
      expect(
        base.shouldRepaint(const DashedBorderPainter(dashSpace: 6)),
        isTrue,
      );
      expect(
        base.shouldRepaint(const DashedBorderPainter(borderRadius: 20)),
        isTrue,
      );
    });

    testWidgets('DashedBorder pins a CustomPaint around the child', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: DashedBorder(
            color: Color(0xFFFF4B00),
            child: SizedBox(width: 200, height: 120, child: Text('child')),
          ),
        ),
      );

      expect(find.text('child'), findsOneWidget);
      final paint = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .firstWhere((w) => w.painter is DashedBorderPainter);
      final painter = paint.painter! as DashedBorderPainter;
      expect(painter.color, const Color(0xFFFF4B00));
      expect(painter.borderRadius, 24);
      expect(painter.strokeWidth, 2);
      expect(painter.dashWidth, 6);
      expect(painter.dashSpace, 4);
    });
  });
}
