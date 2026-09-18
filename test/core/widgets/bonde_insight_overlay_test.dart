import 'package:bonde/core/widgets/bonde_chat_input_box.dart';
import 'package:bonde/core/widgets/bonde_insight_overlay.dart';
import 'package:bonde/core/widgets/bonde_talk_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/asset_mock.dart';

void main() {
  testWidgets('renders the full stacked overlay', (tester) async {
    mockImageAssets(tester);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.center,
            child: SingleChildScrollView(
              child: BondeInsightOverlay(
                insightTitle: 'Bonde Insight',
                insightBody:
                    'You\'ve used 64% of your monthly spending limit, with 12 days left.',
                talkTitle: 'Talk to Bonde',
                talkSubtitle:
                    'Ask about your workflows, active tasks, or commands.',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Bonde Insight'), findsOneWidget);
    expect(
      find.text(
        'You\'ve used 64% of your monthly spending limit, with 12 days left.',
      ),
      findsOneWidget,
    );
    expect(find.text('Talk to Bonde'), findsOneWidget);
    expect(
      find.text('Ask about your workflows, active tasks, or commands.'),
      findsOneWidget,
    );
    expect(find.byType(BondeTalkCard), findsOneWidget);
    expect(find.byType(BondeChatInputBox), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is CustomPaint), findsWidgets);

    final transform = tester
        .widgetList<Transform>(find.byType(Transform))
        .firstWhere((t) => t.transform.getTranslation().y == -54);
    expect(transform.transform.getTranslation().x, 0);

    expect(tester.takeException(), isNull);
  });

  testWidgets('chat input inside overlay sends and clears', (tester) async {
    mockImageAssets(tester);
    String? sent;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: BondeInsightOverlay(
              insightTitle: 'Bonde Insight',
              insightBody: 'Some insight.',
              talkTitle: 'Talk to Bonde',
              talkSubtitle: 'Ask away.',
              onSendPressed: (text) => sent = text,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'hello bonde');
    await tester.pump();
    await tester.tap(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            (w.image as AssetImage).assetName.endsWith('send.png'),
      ),
    );
    await tester.pump();

    expect(sent, 'hello bonde');
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
  });
}
