import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/widgets/bonde_talk_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../helpers/set_design_size.dart';

void main() {
  testWidgets('renders title, subtitle and input box', (tester) async {
    setDesignSize(tester);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BondeTalkCard(
            title: 'Talk to Bonde',
            subtitle: 'Ask about your workflows or run commands.',
            inputBox: SizedBox(width: 200, height: 50, child: Text('input')),
          ),
        ),
      ),
    );

    final title = tester.widget<Text>(find.text('Talk to Bonde'));
    expect(title.style?.color, Colors.white);
    expect(title.style?.fontSize, closeTo(19.8, 0.01));
    expect(title.style?.fontWeight, FontWeight.bold);

    final subtitle = tester.widget<Text>(
      find.text('Ask about your workflows or run commands.'),
    );
    expect(subtitle.style?.color, Brand.chatHint);
    expect(subtitle.style?.fontSize, closeTo(12.6, 0.01));
    expect(subtitle.style?.height, 1.35);

    expect(find.text('input'), findsOneWidget);

    final container = tester.widget<Container>(
      find.byWidgetPredicate((w) => w is Container && w.decoration != null),
    );
    expect((container.decoration! as BoxDecoration).color, Brand.talkCardFill);
    expect(
      (container.decoration! as BoxDecoration).borderRadius,
      BorderRadius.circular(24 * 0.9),
    );
  });
}
