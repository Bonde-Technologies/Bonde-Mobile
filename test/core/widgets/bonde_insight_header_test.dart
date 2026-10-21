import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_insight_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../helpers/set_design_size.dart';

void main() {
  testWidgets('renders primary title and insight body text', (tester) async {
    setDesignSize(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: BondeTheme.dark(),
        home: const Scaffold(
          body: BondeInsightHeader(
            title: 'Bonde Insight',
            body: 'You\'ve used 64% of your monthly spending limit.',
          ),
        ),
      ),
    );

    final title = tester.widget<Text>(find.text('Bonde Insight'));
    final body = tester.widget<Text>(
      find.text('You\'ve used 64% of your monthly spending limit.'),
    );

    expect(title.style?.color, Brand.primary);
    expect(title.style?.fontSize, closeTo(16.2, 0.01));
    expect(title.style?.fontWeight, FontWeight.bold);
    expect(body.style?.color, Brand.insightBodyText);
    expect(body.style?.fontSize, closeTo(12.6, 0.01));
    expect(body.style?.height, 1.35);

    final column = tester.widget<Column>(find.byType(Column));
    expect((column.children.last as SizedBox).height, 60);
  });
}
