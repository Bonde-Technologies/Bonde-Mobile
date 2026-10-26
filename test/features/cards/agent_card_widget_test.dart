import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_virtual_card.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/presentation/widgets/agent_card_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../helpers/asset_mock.dart';
import '../../helpers/set_design_size.dart';
import 'cards_samples.dart';

void main() {
  testWidgets(
    'card faces contain masked details and request a secure session when revealed',
    (tester) async {
      setDesignSize(tester);
      mockImageAssets(tester);
      var revealed = false;
      final card = sampleCard();
      await tester.pumpWidget(
        MaterialApp(
          theme: BondeTheme.dark(),
          home: Scaffold(
            body: AgentCardWidget(
              card: card,
              variant: CardVariant.standard,
              onReveal: () => revealed = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final face = tester.widget<BondeVirtualCard>(
        find.byType(BondeVirtualCard),
      );
      expect(face.cardNumber, card.maskedNumber);
      expect(face.cvv, '—');
      expect(face.onCopyCardNumber, isNull);
      expect(face.onCopyCvv, isNull);
      face.onVisibilityToggled?.call(false);
      expect(revealed, isTrue);
    },
  );
}
