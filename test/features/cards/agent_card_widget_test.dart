import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_virtual_card.dart';
import 'package:bonde/features/cards/data/card_credentials.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/presentation/widgets/agent_card_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/set_design_size.dart';
import 'cards_samples.dart';

void main() {
  Finder button(String tooltip) => find.byWidgetPredicate(
    (widget) => widget is IconButton && widget.tooltip == tooltip,
  );
  Future<void> pumpCard(
    WidgetTester tester, {
    VoidCallback? onTap,
    String? cvv = '123',
  }) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    GetIt.instance.registerSingleton<UiFeedbackService>(UiFeedbackService());
    addTearDown(GetIt.instance.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: BondeTheme.dark(),
        scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
        home: Scaffold(
          body: Center(
            child: AgentCardWidget(
              card: sampleCard(),
              variant: CardVariant.standard,
              onTap: onTap,
              credentialsLoader: (_) async =>
                  CardCredentials(cardNumber: '4242424242424242', cvv: cvv),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('eye is next to VISA and hides both credentials', (tester) async {
    await pumpCard(tester);
    expect(find.text('4242 4242 4242 4242'), findsOneWidget);
    expect(find.text('123'), findsOneWidget);
    final eye = tester.getCenter(find.byTooltip('Hide card details'));
    final visa = tester.getCenter(find.text('VISA'));
    expect(eye.dx, greaterThan(visa.dx));
    expect((eye.dy - visa.dy).abs(), lessThan(2));
    await tester.tap(find.byTooltip('Hide card details'));
    await tester.pump();
    expect(find.byTooltip('Show card details'), findsOneWidget);
    expect(
      tester.widget<IconButton>(button('Copy card number')).onPressed,
      isNull,
    );
    expect(tester.widget<IconButton>(button('Copy CVV')).onPressed, isNull);
    final sensitive = tester.widgetList<ExcludeSemantics>(
      find.byType(ExcludeSemantics),
    );
    expect(
      sensitive.where((widget) => widget.excluding).length,
      greaterThanOrEqualTo(2),
    );
    await tester.tap(find.byTooltip('Show card details'));
    await tester.pump();
    expect(tester.widget<IconButton>(button('Copy CVV')).onPressed, isNotNull);
  });

  testWidgets('copy controls copy exact values without opening the card', (
    tester,
  ) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    var opened = false;
    await pumpCard(tester, onTap: () => opened = true);
    await tester.tap(find.byTooltip('Copy card number'));
    await tester.pumpAndSettle();
    expect(copied, ['4242424242424242']);
    expect(find.text('Card number copied.'), findsOneWidget);
    await tester.tap(find.byTooltip('Copy CVV'));
    await tester.pumpAndSettle();
    expect(copied, ['4242424242424242', '123']);
    expect(opened, isFalse);
  });

  testWidgets('unavailable CVV is not fabricated or copyable', (tester) async {
    await pumpCard(tester, cvv: null);
    expect(
      tester.widget<BondeVirtualCard>(find.byType(BondeVirtualCard)).cvv,
      '—',
    );
    expect(tester.widget<IconButton>(button('Copy CVV')).onPressed, isNull);
  });
}
