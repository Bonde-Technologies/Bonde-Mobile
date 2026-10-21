import 'dart:async';

import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:bonde/features/cards/presentation/widgets/agent_card_widget.dart';
import 'package:bonde/features/chats/data/chat_checkout.dart';
import 'package:bonde/features/chats/data/chats_repository.dart';
import 'package:bonde/features/chats/presentation/chat_payment_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/viewport.dart';
import 'chat_samples.dart';

class Repo extends Mock implements ChatsRepository {}

class Cards extends Mock implements CardsRepository {}

ChatCheckout result({String status = 'SUCCESS', String method = 'ONE_TIME'}) =>
    ChatCheckout(
      transactionId: 'transaction-1',
      status: status,
      method: method,
      amount: '349.00',
      currency: 'USD',
      merchant: 'Amazon',
      cardId: 'card-1',
      cardLast4: '4242',
      completedAt: status == 'SUCCESS' ? DateTime(2026, 10, 15, 10) : null,
      oneTimeClosed: method == 'ONE_TIME' && status == 'SUCCESS',
    );
void main() {
  late Repo repo;
  late Cards cards;
  setUp(() {
    repo = Repo();
    cards = Cards();
    getIt.registerSingleton<UiFeedbackService>(UiFeedbackService());
  });
  tearDown(() async => getIt.reset());
  Future<void> pump(
    WidgetTester tester, {
    bool small = false,
    bool resume = false,
  }) async {
    if (small) {
      setConstrainedViewport(tester);
    } else {
      setDesignViewport(tester);
    }
    mockImageAssets(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: BondeTheme.dark(),
        scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              child: const Text('Open payment'),
              onPressed: () async {
                final receipt = await Navigator.of(context).push<String>(
                  MaterialPageRoute(
                    builder: (_) => ChatPaymentScreen(
                      chatId: 'chat-1',
                      messageId: 'assistant-1',
                      product: product(),
                      repository: repo,
                      cardsRepository: cards,
                      resume: resume,
                    ),
                  ),
                );
                if (context.mounted && receipt != null) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text('Returned: $receipt')));
                }
              },
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open payment'));
    await tester.pumpAndSettle();
  }

  Future<void> oneTime(WidgetTester tester) async {
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('One-time Agent Card'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    await tester.tap(find.text('Create card & continue'));
    await tester.pumpAndSettle();
  }

  void existingCards() {
    final card = CardDto(
      id: 'card-1',
      cardNumberLast4: '4242',
      cardType: 'virtual',
      status: CardStatus.active,
      nickname: 'Shopping card',
      totalSpent: '0.00',
      balance: '1000.00',
      maxSpendLimit: '400.00',
      createdAt: DateTime(2026, 10, 1),
      updatedAt: DateTime(2026, 10, 1),
    );
    when(
      () => cards.list(page: 1, pageSize: 100, filter: 'status:ACTIVE'),
    ).thenAnswer(
      (_) async => PaginatedResponse(
        items: [card],
        total: 1,
        page: 1,
        pageSize: 100,
        totalPages: 1,
      ),
    );
    when(() => cards.locks('card-1')).thenAnswer((_) async => []);
  }

  testWidgets(
    'one-time card continues to confirmed success using the requested images and Done ends the flow',
    (tester) async {
      when(
        () => repo.startCheckout(
          'chat-1',
          'assistant-1',
          'item-1',
          method: 'ONE_TIME',
        ),
      ).thenAnswer((_) async => result());
      await pump(tester);
      expect(
        find.image(const AssetImage('assets/icons/chat/payment_image.png')),
        findsOneWidget,
      );
      await oneTime(tester);
      expect(find.text('Purchase completed'), findsWidgets);
      expect(
        find.image(const AssetImage('assets/icons/chat/payment_success.png')),
        findsOneWidget,
      );
      expect(find.text('Automatically closed after purchase'), findsOneWidget);
      await tester.ensureVisible(find.text('Done'));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Open payment'), findsOneWidget);
      expect(find.byType(ChatPaymentScreen), findsNothing);
      verify(
        () => repo.startCheckout(
          'chat-1',
          'assistant-1',
          'item-1',
          method: 'ONE_TIME',
        ),
      ).called(1);
    },
  );
  testWidgets(
    'existing card is selected from actual cards and receipt returns its transaction',
    (tester) async {
      existingCards();
      when(
        () => repo.startCheckout(
          'chat-1',
          'assistant-1',
          'item-1',
          method: 'EXISTING',
          cardId: 'card-1',
        ),
      ).thenAnswer((_) async => result(method: 'EXISTING'));
      await pump(tester);
      await tester.tap(find.text('Use an existing card'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.byType(AgentCardWidget), findsOneWidget);
      await tester.tap(find.byType(AgentCardWidget));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue with selected card'));
      await tester.pumpAndSettle();
      expect(find.text('•••• 4242'), findsOneWidget);
      expect(find.text('Automatically closed after purchase'), findsNothing);
      await tester.ensureVisible(find.text('View Receipt'));
      await tester.tap(find.text('View Receipt'));
      await tester.pumpAndSettle();
      expect(find.text('Returned: transaction-1'), findsOneWidget);
    },
  );
  testWidgets('a card spending-limit refusal offers the card review flow', (
    tester,
  ) async {
    existingCards();
    when(
      () => repo.startCheckout(
        'chat-1',
        'assistant-1',
        'item-1',
        method: 'EXISTING',
        cardId: 'card-1',
      ),
    ).thenThrow(
      const ApiFailure(
        kind: FailureKind.validation,
        statusCode: 400,
        message: 'This purchase exceeds the card spending limit',
      ),
    );
    await pump(tester);
    await tester.tap(find.text('Use an existing card'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(AgentCardWidget));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue with selected card'));
    await tester.pumpAndSettle();
    expect(
      find.text('This purchase exceeds your card’s limit'),
      findsOneWidget,
    );
    expect(find.text('View options'), findsOneWidget);
  });
  testWidgets(
    'pending checkout polls the server and does not claim success on a timer alone',
    (tester) async {
      when(
        () => repo.startCheckout(
          'chat-1',
          'assistant-1',
          'item-1',
          method: 'ONE_TIME',
        ),
      ).thenAnswer((_) async => result(status: 'PROCESSING'));
      when(
        () => repo.checkoutStatus('chat-1', 'assistant-1', 'item-1'),
      ).thenAnswer((_) async => result());
      await pump(tester);
      await oneTime(tester);
      expect(find.byType(PurchaseCompletedSheet), findsNothing);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.byType(PurchaseCompletedSheet), findsOneWidget);
    },
  );
  testWidgets(
    'unavailable checkout uses global feedback and never shows a false success',
    (tester) async {
      when(
        () => repo.startCheckout(
          'chat-1',
          'assistant-1',
          'item-1',
          method: 'ONE_TIME',
        ),
      ).thenThrow(
        const ApiFailure(
          kind: FailureKind.server,
          statusCode: 503,
          message: 'Checkout is not available yet.',
        ),
      );
      await pump(tester);
      await oneTime(tester);
      expect(find.text('Checkout is not available yet.'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.byType(PurchaseCompletedSheet), findsNothing);
    },
  );
  testWidgets('cancellation waits for backend confirmation', (tester) async {
    when(
      () => repo.startCheckout(
        'chat-1',
        'assistant-1',
        'item-1',
        method: 'ONE_TIME',
      ),
    ).thenAnswer((_) async => result(status: 'PROCESSING'));
    when(
      () => repo.cancelCheckout('chat-1', 'assistant-1', 'item-1'),
    ).thenAnswer((_) async => result(status: 'CANCELLED'));
    await pump(tester);
    await oneTime(tester);
    await tester.tap(find.text('Cancel purchase'));
    await tester.pumpAndSettle();
    expect(find.text('Purchase cancelled'), findsWidgets);
    expect(find.byType(PurchaseCompletedSheet), findsNothing);
    await tester.tap(find.text('Back to chat'));
    await tester.pumpAndSettle();
    expect(find.byType(ChatPaymentScreen), findsNothing);
  });
  testWidgets('resumes an existing checkout without starting a new payment', (
    tester,
  ) async {
    when(
      () => repo.checkoutStatus('chat-1', 'assistant-1', 'item-1'),
    ).thenAnswer((_) async => result());
    await pump(tester, resume: true);
    expect(find.byType(PurchaseCompletedSheet), findsOneWidget);
    verifyNever(
      () =>
          repo.startCheckout(any(), any(), any(), method: any(named: 'method')),
    );
  });
  testWidgets(
    'guards duplicate submissions while payment preparation is in flight',
    (tester) async {
      final pending = Completer<ChatCheckout>();
      when(
        () => repo.startCheckout(
          'chat-1',
          'assistant-1',
          'item-1',
          method: 'ONE_TIME',
        ),
      ).thenAnswer((_) => pending.future);
      await pump(tester);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create card & continue'));
      await tester.pump();
      verify(
        () => repo.startCheckout(
          'chat-1',
          'assistant-1',
          'item-1',
          method: 'ONE_TIME',
        ),
      ).called(1);
      pending.complete(result(status: 'CANCELLED'));
      await tester.pumpAndSettle();
    },
  );
  testWidgets(
    'preparation, one-time setup and completion fit a narrow screen with large text',
    (tester) async {
      when(
        () => repo.startCheckout(
          'chat-1',
          'assistant-1',
          'item-1',
          method: 'ONE_TIME',
        ),
      ).thenAnswer((_) async => result());
      await pump(tester, small: true);
      expect(tester.takeException(), isNull);
      await oneTime(tester);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Done'));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
