import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:bonde/features/chats/data/chat_models.dart';
import 'package:bonde/features/chats/data/chats_repository.dart';
import 'package:bonde/features/chats/presentation/chat_payment_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _Chats extends Mock implements ChatsRepository {}

class _Cards extends Mock implements CardsRepository {}

const address = {
  'street': '10 Test Road',
  'addressLine2': '',
  'city': 'Lagos',
  'region': 'Lagos',
  'country': 'Nigeria',
  'postalCode': '00100',
};

void main() {
  late _Chats chats;
  late _Cards cards;
  late Map<String, dynamic> payment;
  setUp(() {
    chats = _Chats();
    cards = _Cards();
    payment = {
      'merchant': 'Shop',
      'amount': '10.00',
      'currency': 'NGN',
      'instructions': 'Use the merchant checkout.',
      'requiresDelivery': true,
      'deliveryAddress': address,
      'recipient': {'name': 'Amina Sule', 'phone': '+2348000000001'},
    };
    when(
      () => chats.paymentInstructions('chat', 'message', 'item'),
    ).thenAnswer((_) async => Map<String, dynamic>.from(payment));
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
  });
  Future<void> pump(WidgetTester tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => ChatPaymentScreen(
            chatId: 'chat',
            messageId: 'message',
            product: const ChatProduct(
              id: 'item',
              title: 'Item',
              merchant: 'Shop',
              amount: '10.00',
              currency: 'NGN',
            ),
            repository: chats,
            cardsRepository: cards,
          ),
        ),
        GoRoute(
          path: AppRoutes.deliveryAddress,
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () {
                payment['deliveryAddress'] = {
                  ...address,
                  'street': '20 New Road',
                };
                context.pop();
              },
              child: const Text('Save edited address'),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  testWidgets('physical purchases require confirmation before card handoff', (
    tester,
  ) async {
    await pump(tester);
    expect(find.textContaining('10 Test Road'), findsOneWidget);
    expect(find.text('Create a virtual card'), findsNothing);
    await tap(tester, 'Confirm delivery details');
    expect(find.text('Create a virtual card'), findsOneWidget);
  });
  testWidgets('missing addresses or recipient phones prevent confirmation', (
    tester,
  ) async {
    payment['deliveryAddress'] = null;
    payment['recipient'] = {'name': 'Amina', 'phone': null};
    await pump(tester);
    expect(find.text('Add delivery address'), findsOneWidget);
    expect(find.text('Update recipient details'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Confirm delivery details'),
          )
          .onPressed,
      isNull,
    );
    expect(find.text('Create a virtual card'), findsNothing);
  });
  testWidgets('requires a phone even when an address is already saved', (
    tester,
  ) async {
    payment['recipient'] = {'name': 'Amina', 'phone': null};
    await pump(tester);
    expect(find.textContaining('10 Test Road'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Confirm delivery details'),
          )
          .onPressed,
      isNull,
    );
    expect(find.text('Create a virtual card'), findsNothing);
  });

  testWidgets('editing an address reloads it and requires confirmation again', (
    tester,
  ) async {
    await pump(tester);
    await tap(tester, 'Confirm delivery details');
    await tap(tester, 'Edit delivery address');
    await tap(tester, 'Save edited address');
    expect(find.textContaining('20 New Road'), findsOneWidget);
    expect(find.text('Create a virtual card'), findsNothing);
    await tap(tester, 'Confirm delivery details');
    expect(find.text('Create a virtual card'), findsOneWidget);
  });
  testWidgets('copy includes recipient and textual postal code', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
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
    await pump(tester);
    await tap(tester, 'Copy delivery address');
    expect(copied, contains('Amina Sule'));
    expect(copied, contains('00100'));
    expect(copied, contains('10 Test Road'));
  });
  testWidgets('digital purchases do not need address confirmation', (
    tester,
  ) async {
    payment['requiresDelivery'] = false;
    payment['deliveryAddress'] = null;
    payment['recipient'] = null;
    await pump(tester);
    expect(find.text('Create a virtual card'), findsOneWidget);
    expect(find.text('Confirm delivery details'), findsNothing);
  });
}
