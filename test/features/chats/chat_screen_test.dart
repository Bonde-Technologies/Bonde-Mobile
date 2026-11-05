import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:bonde/features/chats/data/chat_models.dart';
import 'package:bonde/features/chats/data/chats_repository.dart';
import 'package:bonde/features/chats/presentation/chat_history_screen.dart';
import 'package:bonde/features/chats/presentation/chat_screen.dart';
import 'package:bonde/features/chats/presentation/widgets/chat_product_card.dart';
import 'package:bonde/features/passcode/data/passcode_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/viewport.dart';
import 'chat_samples.dart';
import 'payment_preview_samples.dart';

class Repo extends Mock implements ChatsRepository {}

class Cards extends Mock implements CardsRepository {}

class Passcode extends Mock implements PasscodeRepository {}

class Biometrics extends Mock implements BiometricService {}

void main() {
  late Repo repo;
  setUp(() {
    repo = Repo();
    when(repo.credits).thenAnswer((_) async => {'total': 100, 'spendable': 100});
    getIt.registerSingleton<UiFeedbackService>(UiFeedbackService());
  });
  tearDown(() async => getIt.reset());
  Future<void> pump(WidgetTester tester, List<ChatProduct> items) async {
    setDesignViewport(tester);
    mockImageAssets(tester);
    when(
      () => repo.messages('chat-1'),
    ).thenAnswer((_) async => [user(), assistant(items: items)]);
    await tester.pumpWidget(
      MaterialApp(
        theme: BondeTheme.dark(),
        scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
        home: ChatScreen(chatId: 'chat-1', repository: repo),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final mode in previewSamples.keys) {
    testWidgets('$mode single result uses its payment preview inline', (
      tester,
    ) async {
      final item = previewProduct(mode);
      await pump(tester, [item]);
      expect(find.byType(ChatProductCard), findsOneWidget);
      expect(find.byType(ChatProductList), findsNothing);
      expect(find.text('Review purchase'), findsNothing);
      expect(find.text(item.preview!.subtitle!), findsOneWidget);
    });
  }
  testWidgets('a flight selected from mixed results opens the flight review', (
    tester,
  ) async {
    await pump(tester, [previewProduct('RETAIL'), previewProduct('FLIGHT')]);
    await tester.tap(find.text('New York to London'));
    await tester.pumpAndSettle();
    expect(find.text('Review purchase'), findsOneWidget);
    expect(find.text('JFK'), findsOneWidget);
    expect(find.text('LHR'), findsOneWidget);
    expect(find.text('Your selection'), findsNothing);
  });

  testWidgets('one result is a full inline item with no review modal', (
    tester,
  ) async {
    await pump(tester, [product()]);
    expect(find.byType(ChatProductCard), findsOneWidget);
    expect(find.byType(ChatProductList), findsNothing);
    expect(find.text('Product specifications'), findsOneWidget);
    expect(find.text('Review purchase'), findsNothing);
  });
  testWidgets(
    'multiple results show a list and the selected item opens its own review',
    (tester) async {
      await pump(tester, [
        product(),
        product(id: 'item-2', title: 'Bose QuietComfort', merchant: 'Bose'),
      ]);
      expect(find.byType(ChatProductList), findsOneWidget);
      expect(find.byType(ChatProductCard), findsNothing);
      await tester.tap(find.text('Bose QuietComfort'));
      await tester.pumpAndSettle();
      expect(find.text('Review purchase'), findsOneWidget);
      final card = tester.widget<ChatProductCard>(find.byType(ChatProductCard));
      expect(card.product.id, 'item-2');
      expect(card.product.merchant, 'Bose');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'a single item approves inline after passcode without opening a review modal',
    (tester) async {
      final passcode = Passcode();
      final biometric = Biometrics();
      getIt.registerSingleton<PasscodeRepository>(passcode);
      getIt.registerSingleton<BiometricService>(biometric);
      when(() => passcode.validate('1234')).thenAnswer((_) async {});
      when(
        () => repo.decide('chat-1', 'assistant-1', 'item-1', approve: true),
      ).thenAnswer((_) async {});
      final cards = Cards();
      getIt.registerSingleton<CardsRepository>(cards);
      when(
        () => cards.list(pageSize: 100, filter: 'effectiveStatus:ACTIVE'),
      ).thenAnswer(
        (_) async => const PaginatedResponse<CardDto>(
          items: [],
          total: 0,
          page: 1,
          pageSize: 100,
          totalPages: 0,
        ),
      );
      when(
        () => repo.paymentInstructions('chat-1', 'assistant-1', 'item-1'),
      ).thenAnswer(
        (_) async => {
          'merchant': 'Amazon',
          'amount': '100.00',
          'currency': 'NGN',
          'instructions':
              'Prepare a funded card and complete merchant checkout.',
        },
      );
      await pump(tester, [product()]);
      await tester.ensureVisible(find.text('Approve purchase'));
      await tester.tap(find.text('Approve purchase'));
      await tester.pumpAndSettle();
      expect(find.text('Enter Passcode'), findsOneWidget);
      expect(find.text('Review purchase'), findsNothing);
      for (final digit in ['1', '2', '3', '4']) {
        await tester.tap(find.text(digit));
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();
      expect(find.text('Prepare your card'), findsOneWidget);
      expect(
        find.text('Prepare a funded card and complete merchant checkout.'),
        findsOneWidget,
      );
      verify(
        () => repo.decide('chat-1', 'assistant-1', 'item-1', approve: true),
      ).called(1);
    },
  );
  testWidgets('inline modify focuses the composer for the selected product', (
    tester,
  ) async {
    await pump(tester, [product()]);
    await tester.ensureVisible(find.text('Modify'));
    await tester.tap(find.text('Modify'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      contains('Sony WH-1000XM5 from Amazon'),
    );
    expect(find.text('Review purchase'), findsNothing);
  });
  testWidgets(
    'inline cancel persists a declined decision and updates the card',
    (tester) async {
      when(
        () => repo.decide('chat-1', 'assistant-1', 'item-1', approve: false),
      ).thenAnswer((_) async {});
      await pump(tester, [product()]);
      when(() => repo.messages('chat-1')).thenAnswer(
        (_) async => [
          user(),
          assistant(items: [product(decision: 'DECLINED')]),
        ],
      );
      await tester.ensureVisible(find.text('Cancel'));
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(
        find.text('This purchase suggestion was cancelled.'),
        findsOneWidget,
      );
      verify(
        () => repo.decide('chat-1', 'assistant-1', 'item-1', approve: false),
      ).called(1);
    },
  );
  testWidgets(
    'chat history searches the authenticated backend and shows returned titles',
    (tester) async {
      setDesignViewport(tester);
      mockImageAssets(tester);
      when(() => repo.history(query: any(named: 'query'))).thenAnswer(
        (invocation) async =>
            (invocation.namedArguments[#query] as String?) == 'flight'
            ? [
                ChatSummary(
                  id: 'flight-chat',
                  title: 'Flight to Lagos',
                  updatedAt: DateTime(2026, 10, 15),
                ),
              ]
            : [
                ChatSummary(
                  id: 'purchase-chat',
                  title: 'Headphone options',
                  updatedAt: DateTime(2026, 10, 15),
                ),
              ],
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: BondeTheme.dark(),
          home: ChatHistoryScreen(repository: repo),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Headphone options'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'flight');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(find.text('Flight to Lagos'), findsOneWidget);
      expect(find.text('Headphone options'), findsNothing);
    },
  );
  for (final viewport in kConstrainedViewports) {
    testWidgets('single item fits ${viewport.label}', (tester) async {
      setViewport(tester, viewport.size);
      mockImageAssets(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: BondeTheme.dark(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: ChatProductCard(
                product: product(
                  title: 'A very long product name with specifications',
                ),
                onApprove: () {},
                onModify: () {},
                onCancel: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
