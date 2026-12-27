import 'dart:async';

import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_page_skeleton.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:bonde/features/chats/data/chat_models.dart';
import 'package:bonde/features/chats/data/chats_repository.dart';
import 'package:bonde/features/chats/presentation/chat_history_screen.dart';
import 'package:bonde/features/chats/presentation/chat_screen.dart';
import 'package:bonde/features/chats/presentation/widgets/chat_product_card.dart';
import 'package:bonde/features/passcode/data/passcode_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/passcode_entry_fakes.dart';
import '../../helpers/viewport.dart';
import 'chat_samples.dart';
import 'payment_preview_samples.dart';

class Repo extends Mock implements ChatsRepository {}

class Cards extends Mock implements CardsRepository {}

class Passcode extends Mock implements PasscodeRepository {}

class Biometrics extends Mock implements BiometricService {}

void main() {
  late EntrySession aiSession;
  setUp(() {
    aiSession = EntrySession(unlocked: true);
  });
  tearDown(() async {
    await aiSession.close();
  });
  late Repo repo;
  setUp(() {
    repo = Repo();
    when(
      repo.credits,
    ).thenAnswer((_) async => {'total': 100, 'spendable': 100});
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
        builder: (_, child) => BlocProvider<SessionCubit>.value(
          value: aiSession.cubit,
          child: child!,
        ),
        theme: BondeTheme.dark(),
        scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
        home: ChatScreen(chatId: 'chat-1', repository: repo),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Home voice action waits for available chat credits', (
    tester,
  ) async {
    setDesignViewport(tester);
    mockImageAssets(tester);
    final credits = Completer<Map<String, dynamic>>();
    when(repo.credits).thenAnswer((_) => credits.future);
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => BlocProvider<SessionCubit>.value(
          value: aiSession.cubit,
          child: child!,
        ),
        theme: BondeTheme.dark(),
        home: ChatScreen(
          repository: repo,
          initialAction: ChatEntryAction.voice,
        ),
      ),
    );
    expect(find.text('Voice request'), findsNothing);
    credits.complete({'total': 0, 'spendable': 0});
    await tester.pumpAndSettle();
    expect(find.text('Voice request'), findsNothing);
  });

  for (final existing in [false, true]) {
    testWidgets(
      '${existing ? 'existing' : 'new'} chat keeps its skeleton until initialization completes',
      (tester) async {
        setDesignViewport(tester);
        mockImageAssets(tester);
        final credits = Completer<Map<String, dynamic>>();
        final history = Completer<List<ChatMessage>>();
        when(repo.credits).thenAnswer((_) => credits.future);
        when(() => repo.messages('chat-1')).thenAnswer((_) => history.future);
        await tester.pumpWidget(
          MaterialApp(
            builder: (_, child) => BlocProvider<SessionCubit>.value(
              value: aiSession.cubit,
              child: child!,
            ),
            theme: BondeTheme.dark(),
            home: ChatScreen(
              chatId: existing ? 'chat-1' : null,
              repository: repo,
            ),
          ),
        );
        expect(find.byType(BondePageSkeleton), findsOneWidget);
        expect(find.text('Things you can do'), findsNothing);
        if (existing) {
          history.complete([user(), assistant(items: [])]);
          await tester.pump();
          expect(find.byType(BondePageSkeleton), findsOneWidget);
        }
        credits.complete({'total': 100});
        await tester.pumpAndSettle();
        expect(find.byType(BondePageSkeleton), findsNothing);
        expect(
          find.text('Things you can do'),
          existing ? findsNothing : findsOneWidget,
        );
      },
    );
  }
  testWidgets(
    'a new chat shows its first message before the initial credit check',
    (tester) async {
      setDesignViewport(tester);
      mockImageAssets(tester);
      final credits = Completer<Map<String, dynamic>>();
      when(repo.credits).thenAnswer((_) => credits.future);
      when(() => repo.create(any())).thenAnswer((_) async => 'chat-1');
      when(() => repo.send('chat-1', any())).thenAnswer((_) async => user());
      when(
        () => repo.respond('chat-1', 'user-1'),
      ).thenAnswer((_) async => assistant(items: []));
      await tester.pumpWidget(
        MaterialApp(
          builder: (_, child) => BlocProvider<SessionCubit>.value(
            value: aiSession.cubit,
            child: child!,
          ),
          theme: BondeTheme.dark(),
          home: ChatScreen(initialQuery: 'Find shoes now', repository: repo),
        ),
      );
      expect(find.text('Find shoes now').hitTestable(), findsOneWidget);
      expect(find.byType(BondePageSkeleton), findsNothing);
      expect(find.text('Sending…'), findsOneWidget);
      final avatar = tester
          .widgetList<Image>(find.byType(Image))
          .where((image) => image.image is AssetImage)
          .map((image) => (image.image as AssetImage).assetName);
      expect(avatar, contains('assets/icons/navbar/logomark.png'));
      credits.complete({'total': 100});
      await tester.pumpAndSettle();
    },
  );
  testWidgets('sending in a long chat immediately reveals the new message', (
    tester,
  ) async {
    setDesignViewport(tester);
    mockImageAssets(tester);
    final credits = Completer<Map<String, dynamic>>();
    when(() => repo.messages('chat-1')).thenAnswer(
      (_) async => [
        for (var i = 0; i < 40; i++)
          ChatMessage(
            id: 'old-$i',
            role: 'USER',
            text: 'Previous message $i',
            createdAt: DateTime(2026),
          ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => BlocProvider<SessionCubit>.value(
          value: aiSession.cubit,
          child: child!,
        ),
        theme: BondeTheme.dark(),
        home: ChatScreen(chatId: 'chat-1', repository: repo),
      ),
    );
    await tester.pumpAndSettle();
    final list = tester.widget<ListView>(find.byType(ListView));
    list.controller!.jumpTo(list.controller!.position.maxScrollExtent);
    await tester.pump();
    when(repo.credits).thenAnswer((_) => credits.future);
    when(() => repo.send('chat-1', any())).thenAnswer((_) async => user());
    when(
      () => repo.respond('chat-1', 'user-1'),
    ).thenAnswer((_) async => assistant(items: []));
    await tester.enterText(find.byType(TextField).last, 'My newest request');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await tester.pump();
    expect(find.text('My newest request').hitTestable(), findsOneWidget);
    expect(find.text('Sending…'), findsOneWidget);
    credits.complete({'total': 100});
    await tester.pumpAndSettle();
  });
  testWidgets('sent text appears while the server is still saving it', (
    tester,
  ) async {
    final saved = Completer<ChatMessage>();
    when(
      () => repo.send('chat-1', 'Find shoes'),
    ).thenAnswer((_) => saved.future);
    when(
      () => repo.respond('chat-1', 'user-1'),
    ).thenAnswer((_) async => assistant());
    await pump(tester, []);
    await tester.enterText(find.byType(TextField).last, 'Find shoes');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(find.text('Find shoes'), findsOneWidget);
    expect(find.text('Sending…'), findsOneWidget);
    expect(find.text('Searching for the best option…'), findsOneWidget);
    saved.complete(user());
    await tester.pumpAndSettle();
    expect(find.text('Sending…'), findsNothing);
  });
  for (final mode in previewSamples.keys) {
    testWidgets('$mode single result opens its payment review', (tester) async {
      final item = previewProduct(mode);
      await pump(tester, [item]);
      expect(find.byType(ChatProductList), findsOneWidget);
      expect(find.byType(ChatProductCard), findsNothing);
      await tester.tap(find.text(item.title));
      await tester.pumpAndSettle();
      expect(find.text('Review purchase'), findsOneWidget);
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

  testWidgets(
    'one result has the same explicit review entry as multiple results',
    (tester) async {
      await pump(tester, [product()]);
      expect(find.byType(ChatProductList), findsOneWidget);
      expect(find.byType(ChatProductCard), findsNothing);
      await tester.tap(find.text('Sony WH-1000XM5'));
      await tester.pumpAndSettle();
      expect(find.text('Product specifications'), findsOneWidget);
      expect(find.text('Review purchase'), findsOneWidget);
    },
  );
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
    'a single item requires review and passcode before card preparation',
    (tester) async {
      final passcode = Passcode();
      final biometric = Biometrics();
      getIt.registerSingleton<PasscodeRepository>(passcode);
      getIt.registerSingleton<BiometricService>(biometric);
      registerFallbackValue(CancelToken());
      when(
        () => passcode.validate('1234', cancelToken: any(named: 'cancelToken')),
      ).thenAnswer((_) async {});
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
      await tester.tap(find.text('Sony WH-1000XM5'));
      await tester.pumpAndSettle();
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
      expect(find.text('Preparing payment'), findsOneWidget);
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
    await tester.tap(find.text('Sony WH-1000XM5'));
    await tester.pumpAndSettle();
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
      await tester.tap(find.text('Sony WH-1000XM5'));
      await tester.pumpAndSettle();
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
          builder: (_, child) => BlocProvider<SessionCubit>.value(
            value: aiSession.cubit,
            child: child!,
          ),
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
          builder: (_, child) => BlocProvider<SessionCubit>.value(
            value: aiSession.cubit,
            child: child!,
          ),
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
