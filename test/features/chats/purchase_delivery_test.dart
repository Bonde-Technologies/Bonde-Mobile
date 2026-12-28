import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:bonde/features/chats/data/chat_models.dart';
import 'package:bonde/features/chats/data/chats_repository.dart';
import 'package:bonde/features/chats/presentation/chat_payment_screen.dart';
import 'package:bonde/features/profile/data/nigeria_geo.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/passcode_entry_fakes.dart';

class _Chats extends Mock implements ChatsRepository {}

class _Cards extends Mock implements CardsRepository {}

class _Api extends Mock implements ApiClient {}

const address = {
  'id': 'address-1',
  'recipientName': 'Amina Sule',
  'recipientPhone': '+2348000000001',
  'street': '10 Test Road',
  'addressLine2': '',
  'city': 'Lagos',
  'region': 'Lagos',
  'lga': 'Lagos Island',
  'country': 'Nigeria',
  'postalCode': '00100',
  'isDefault': true,
};

void main() {
  late EntrySession aiSession;
  setUp(() {
    aiSession = EntrySession(unlocked: true);
  });
  tearDown(() async {
    await aiSession.close();
  });
  late _Chats chats;
  late _Cards cards;
  late _Api api;
  late Map<String, dynamic> payment;
  setUp(() {
    api = _Api();
    getIt.registerSingleton<ApiClient>(api);
    when(() => api.put<dynamic>(any(), data: any(named: 'data'))).thenAnswer(
      (_) async => Response<dynamic>(requestOptions: RequestOptions()),
    );
    NigeriaGeo.instanceForTesting = NigeriaGeo({
      'Nigeria': {
        'Lagos': ['Ikeja', 'Ikorodu', 'Lagos Island'],
      },
    });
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
  tearDown(() async {
    NigeriaGeo.instanceForTesting = null;
    await getIt.reset();
  });
  Future<void> pump(WidgetTester tester) async {
    mockImageAssets(tester);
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
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        builder: (_, child) => BlocProvider<SessionCubit>.value(
          value: aiSession.cubit,
          child: child!,
        ),
        routerConfig: router,
      ),
    );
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
    expect(
      find.text(
        'The recipient name, phone number and complete address are required.',
      ),
      findsOneWidget,
    );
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

  testWidgets('editing an address opens the pre-filled form sheet', (
    tester,
  ) async {
    await pump(tester);
    await tap(tester, 'Edit delivery address');
    expect(find.text('Edit address'), findsOneWidget);
    expect(find.text('Update Address'), findsOneWidget);
    // Recipient and street come pre-filled from the selected address.
    expect(find.text('Amina Sule'), findsWidgets);
    expect(find.text('10 Test Road'), findsWidgets);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Edit address'), findsNothing);
    expect(find.textContaining('10 Test Road'), findsOneWidget);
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

  testWidgets('a one-time address saves to the purchase item only', (
    tester,
  ) async {
    payment['deliveryAddress'] = null;
    await pump(tester);
    await tap(tester, 'Add delivery address');
    expect(find.text('Add new address'), findsOneWidget);
    expect(
      find.text('Save this address for further deliveries'),
      findsOneWidget,
    );
    // Uncheck "save for further deliveries" to keep the address one-time.
    await tester.ensureVisible(find.byType(Checkbox));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate((w) => w is Checkbox && w.value == false),
      findsOneWidget,
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('recipientName')),
        matching: find.byType(TextField),
      ),
      'Bola Ahmed',
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('recipientPhone')),
        matching: find.byType(TextField),
      ),
      '09034688362',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('region:Nigeria')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('region:Nigeria')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lagos').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('lga:Nigeria:Lagos')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('lga:Nigeria:Lagos')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ikeja').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.descendant(
        of: find.byKey(const ValueKey('street')),
        matching: find.byType(TextField),
      ),
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('street')),
        matching: find.byType(TextField),
      ),
      '5 Marina Close',
    );
    await tester.ensureVisible(find.text('Save Address'));
    await tester.tap(find.text('Save Address'));
    await tester.pumpAndSettle();
    final sent =
        verify(
              () => api.put<dynamic>(
                any(that: contains('delivery-address')),
                data: captureAny(named: 'data'),
              ),
            ).captured.single
            as Map<String, dynamic>;
    expect(sent['recipientName'], 'Bola Ahmed');
    expect(sent['lga'], 'Ikeja');
    // Nothing was written to the address book.
    verifyNever(
      () => api.post<dynamic>(
        '/profile/addresses',
        data: any(named: 'data'),
        showProcessing: false,
      ),
    );
  });
  testWidgets(
    'saved checkout snapshot retries without another address creation or changing the default',
    (tester) async {
      payment['deliveryAddress'] = {...address}..remove('id');
      when(
        () => api.post<dynamic>(
          '/profile/addresses',
          data: any(named: 'data'),
          showProcessing: false,
        ),
      ).thenAnswer(
        (_) async => Response<dynamic>(
          requestOptions: RequestOptions(),
          data: {...address, 'id': 'saved-new'},
        ),
      );
      when(
        () => api.patch<dynamic>(
          '/profile/addresses/saved-new',
          data: any(named: 'data'),
          showProcessing: false,
        ),
      ).thenAnswer(
        (inv) async => Response<dynamic>(
          requestOptions: RequestOptions(),
          data: {...inv.namedArguments[#data] as Map, 'id': 'saved-new'},
        ),
      );
      var attempts = 0;
      when(() => api.put<dynamic>(any(), data: any(named: 'data'))).thenAnswer((
        _,
      ) async {
        if (++attempts == 1) throw StateError('controlled attachment failure');
        return Response<dynamic>(requestOptions: RequestOptions());
      });
      await pump(tester);
      await tap(tester, 'Edit delivery address');
      await tap(tester, 'Save Address');
      expect(attempts, 1);
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('street')),
          matching: find.byType(TextField),
        ),
        '20 Updated Road',
      );
      await tap(tester, 'Save Address');
      expect(attempts, 2);
      verify(
        () => api.post<dynamic>(
          '/profile/addresses',
          data: any(named: 'data'),
          showProcessing: false,
        ),
      ).called(1);
      verify(
        () => api.patch<dynamic>(
          '/profile/addresses/saved-new',
          data: any(named: 'data'),
          showProcessing: false,
        ),
      ).called(1);
      final sent = verify(
        () => api.put<dynamic>(
          any(that: contains('delivery-address')),
          data: captureAny(named: 'data'),
        ),
      ).captured;
      expect((sent.last as Map)['street'], '20 Updated Road');
      verifyNever(() => api.post<dynamic>(any(that: contains('/default'))));
    },
  );
}
