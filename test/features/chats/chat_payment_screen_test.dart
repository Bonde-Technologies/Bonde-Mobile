import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:bonde/features/chats/data/chat_models.dart';
import 'package:bonde/features/chats/data/chats_repository.dart';
import 'package:bonde/features/chats/presentation/chat_payment_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/passcode_entry_fakes.dart';

class Repo extends Mock implements ChatsRepository {}

class Cards extends Mock implements CardsRepository {}

void main() {
  late EntrySession session;
  setUp(() => session = EntrySession(unlocked: true));
  tearDown(() async => session.close());
  testWidgets(
    'approved chat proposals hand off to funded cards without fabricating a purchase',
    (tester) async {
      final repo = Repo(), cards = Cards();
      when(
        () => repo.paymentInstructions('chat', 'message', 'item'),
      ).thenAnswer(
        (_) async => {
          'requiresDelivery': false,
          'merchant': 'Shop',
          'amount': '10.00',
          'currency': 'NGN',
          'instructions':
              'Use your funded virtual card at the merchant checkout.',
        },
      );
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
      await tester.pumpWidget(
        MaterialApp(
          builder: (_, child) => BlocProvider<SessionCubit>.value(
            value: session.cubit,
            child: child!,
          ),
          home: ChatPaymentScreen(
            chatId: 'chat',
            messageId: 'message',
            product: const ChatProduct(
              id: 'item',
              title: 'Item',
              merchant: 'Shop',
              amount: '10.00',
              currency: 'NGN',
            ),
            repository: repo,
            cardsRepository: cards,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Create a virtual card'), findsOneWidget);
      expect(find.textContaining('merchant checkout'), findsWidgets);
      expect(find.text('Purchase completed'), findsNothing);
    },
  );
}
