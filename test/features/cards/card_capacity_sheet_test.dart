import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/cards/data/card_access.dart';
import 'package:bonde/features/cards/presentation/widgets/card_capacity_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const limit = CardCreationAccess(
  plan: 'FREE',
  standardActive: 1,
  ruleBasedActive: 2,
  standardLimit: 1,
  ruleBasedLimit: 2,
  canCreateStandard: false,
  canCreateRuleBased: false,
);
const retained = CardCreationAccess(
  plan: 'FREE',
  standardActive: 1,
  ruleBasedActive: 6,
  standardLimit: 1,
  ruleBasedLimit: 2,
  canCreateStandard: false,
  canCreateRuleBased: false,
  retained: true,
  subscriptionExpired: true,
);

void main() {
  for (final access in [limit, retained]) {
    testWidgets(
      '${access.retained ? 'retained' : 'limit'} matches the counts and returns every navigation action',
      (tester) async {
        CardCapacityAction? result;
        await tester.pumpWidget(
          MaterialApp(
            theme: BondeTheme.dark(),
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    result = await showCardCapacitySheet(context, access);
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );
        for (final entry in [
          ('View all existing cards', CardCapacityAction.cards),
          ('Card history', CardCapacityAction.history),
          (
            access.subscriptionExpired
                ? 'Renew subscription'
                : 'Upgrade to Premium',
            CardCapacityAction.premium,
          ),
        ]) {
          await tester.tap(find.text('Open'));
          await tester.pumpAndSettle();
          expect(
            find.text(
              access.retained
                  ? 'Your 7 active cards are retained'
                  : 'Your active-card limit is reached',
            ),
            findsOneWidget,
          );
          expect(
            find.text(access.retained ? '6 active' : '2 of 2'),
            findsOneWidget,
          );
          await tester.ensureVisible(find.text(entry.$1));
          await tester.pumpAndSettle();
          await tester.tap(find.text(entry.$1));
          await tester.pumpAndSettle();
          expect(result, entry.$2);
          expect(tester.takeException(), isNull);
        }
      },
    );
  }
  for (final size in [
    const Size(320, 568),
    const Size(640, 360),
    const Size(1024, 1366),
  ]) {
    testWidgets(
      'sheet scrolls and stays below the top at $size and large text',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: BondeTheme.dark(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.4)),
              child: child!,
            ),
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showCardCapacitySheet(context, retained),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        expect(
          tester.getTopLeft(find.byType(CardCapacitySheet)).dy,
          greaterThanOrEqualTo(size.height * .19),
        );
        await tester.ensureVisible(find.text('Renew subscription'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  }
}
