import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_chat_input_box.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/asset_mock.dart';

Finder sendImage() => find.byWidgetPredicate(
  (w) => w is Image && (w.image as AssetImage).assetName.endsWith('send.png'),
);

void main() {
  Widget wrap(Widget child) => MaterialApp(
    theme: BondeTheme.dark(),
    home: Scaffold(
      body: Align(alignment: Alignment.bottomCenter, child: child),
    ),
  );

  testWidgets('renders hint text and both chat images', (tester) async {
    mockImageAssets(tester);
    await tester.pumpWidget(wrap(const BondeChatInputBox()));
    await tester.pump();

    expect(find.text('Ask Bonde anything...'), findsOneWidget);
    expect(find.byIcon(Icons.add), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => w is Image && w.image is AssetImage),
      findsNWidgets(2),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('send button fires onSendPressed and clears the field', (
    tester,
  ) async {
    mockImageAssets(tester);
    String? sent;
    await tester.pumpWidget(
      wrap(BondeChatInputBox(onSendPressed: (text) => sent = text)),
    );
    await tester.pump();

    await tester.enterText(find.byType(TextField), '  Hello bonde  ');
    await tester.pump();
    await tester.tap(sendImage());
    await tester.pump();

    expect(sent, 'Hello bonde');
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
  });

  testWidgets('composer actions have accessible labels and send availability', (
    tester,
  ) async {
    mockImageAssets(tester);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      wrap(
        BondeChatInputBox(
          onAddPressed: () {},
          onMicPressed: () {},
          onSendPressed: (_) {},
        ),
      ),
    );
    await tester.pump();

    expect(find.bySemanticsLabel('Add content'), findsOneWidget);
    expect(find.byTooltip('Voice input'), findsOneWidget);
    final send = find.bySemanticsLabel('Send message');
    expect(
      tester.getSemantics(send),
      matchesSemantics(
        label: 'Send message',
        isButton: true,
        hasEnabledState: true,
      ),
    );
    await tester.enterText(find.byType(TextField), 'Hello');
    await tester.pump();
    expect(
      tester.getSemantics(send),
      matchesSemantics(
        label: 'Send message',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('submitting from the keyboard also sends', (tester) async {
    mockImageAssets(tester);
    String? sent;
    await tester.pumpWidget(
      wrap(BondeChatInputBox(onSendPressed: (text) => sent = text)),
    );
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'Hi');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pump();

    expect(sent, 'Hi');
  });

  testWidgets('empty input does not fire onSendPressed', (tester) async {
    mockImageAssets(tester);
    var sent = false;
    await tester.pumpWidget(
      wrap(BondeChatInputBox(onSendPressed: (_) => sent = true)),
    );
    await tester.pump();

    await tester.tap(sendImage());
    await tester.pump();

    expect(sent, isFalse);
  });

  testWidgets('add and mic buttons fire their callbacks', (tester) async {
    mockImageAssets(tester);
    var added = false;
    var mic = false;
    await tester.pumpWidget(
      wrap(
        BondeChatInputBox(
          onAddPressed: () => added = true,
          onMicPressed: () => mic = true,
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byIcon(Icons.add));
    expect(added, isTrue);

    await tester.tap(
      find.byWidgetPredicate(
        (w) =>
            w is Image && (w.image as AssetImage).assetName.endsWith('mic.png'),
      ),
    );
    expect(mic, isTrue);
  });
}
