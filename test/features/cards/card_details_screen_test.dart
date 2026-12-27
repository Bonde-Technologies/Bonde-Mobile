import 'dart:async';

import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_virtual_card.dart';
import 'package:bonde/core/widgets/skeleton.dart';
import 'package:bonde/features/cards/cards_detail_cubit.dart';
import 'package:bonde/features/cards/data/card_access.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:bonde/features/cards/presentation/card_activity_screen.dart';
import 'package:bonde/features/cards/presentation/card_details_screen.dart';
import 'package:bonde/features/cards/presentation/edit_card_rules_screen.dart';
import 'package:bonde/features/cards/presentation/widgets/card_action_confirmation_sheet.dart';
import 'package:bonde/features/cards/presentation/widgets/card_variant_details.dart';
import 'package:bonde/features/cards/presentation/widgets/limit_amount_field.dart';
import 'package:bonde/features/finance/finance_repository.dart';
import 'package:bonde/features/finance/secure_card_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/finance_confirmation.dart';
import '../../helpers/finance_owner_fixture.dart';
import '../../helpers/set_design_size.dart';
import '../finance/secure_card_screen_test.dart' as secure;
import 'cards_samples.dart';

final GetIt getIt = GetIt.instance;

class _MockRepo extends Mock implements CardsRepository {}

class _MockLog extends Mock implements LoggingService {}

class _MockFinance extends Mock implements FinanceRepository {}

void main() {
  late _MockRepo repo;
  late _MockLog log;
  late CardDetailCubit cubit;

  setUp(() {
    registerFinanceConfirmation();
    repo = _MockRepo();
    when(
      () => repo.availability(any()),
    ).thenAnswer((_) async => const CardAvailability('NONE'));

    log = _MockLog();
    when(() => log.error(any(), any(), any())).thenReturn(null);
    cubit = CardDetailCubit(repo, log);
    getIt.registerLazySingleton<UiFeedbackService>(UiFeedbackService.new);
    addTearDown(() async {
      await cubit.close();
      await getIt.reset();
    });
  });

  void stubLoaded({
    List<CardLockDto> locks = const <CardLockDto>[],
    List<CardMerchantDto> merchants = const <CardMerchantDto>[],
    List<CardCategoryDto> categories = const <CardCategoryDto>[],
    List<CardTransaction> transactions = const <CardTransaction>[],
    String? externalReferenceId,
    CardDto? card,
    List<CardHistoryDto> history = const <CardHistoryDto>[],
  }) {
    when(() => repo.get('card_1')).thenAnswer(
      (_) async =>
          card ??
          sampleCard(id: 'card_1', externalReferenceId: externalReferenceId),
    );
    when(() => repo.locks('card_1')).thenAnswer((_) async => locks);
    when(() => repo.merchants('card_1')).thenAnswer((_) async => merchants);
    when(() => repo.categories('card_1')).thenAnswer((_) async => categories);
    when(() => repo.history('card_1')).thenAnswer((_) async => history);
    when(() => repo.transactions('card_1')).thenAnswer(
      (_) async => PaginatedResponse<CardTransaction>(
        items: transactions,
        total: transactions.length,
        page: 1,
        pageSize: 20,
        totalPages: 1,
      ),
    );
  }

  Future<void> pumpScreen(WidgetTester tester) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    final router = GoRouter(
      initialLocation: AppRoutes.cardDetail.withArg('card_1'),
      routes: [
        GoRoute(
          path: AppRoutes.cards,
          builder: (_, _) => const Scaffold(body: Text('Cards list')),
        ),
        GoRoute(
          path: AppRoutes.cardDetail,
          builder: (_, _) => CardDetailsScreen(cardId: 'card_1', cubit: cubit),
        ),
        GoRoute(
          path: AppRoutes.cardTransactions,
          builder: (_, _) => CardActivityScreen.transactions(
            cardId: 'card_1',
            repository: repo,
          ),
        ),
        GoRoute(
          path: AppRoutes.editCardRules,
          builder: (_, _) =>
              EditCardRulesScreen(cardId: 'card_1', repository: repo, log: log),
        ),
        GoRoute(
          path: AppRoutes.cardHistory,
          builder: (_, _) =>
              CardActivityScreen.history(cardId: 'card_1', repository: repo),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        builder: (_, child) => ownedFinance(child!),
        routerConfig: router,
        theme: BondeTheme.dark(),
        scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  for (final mode in ['close', 'expire', 'invalid']) {
    final invalid = mode == 'invalid';
    testWidgets(
      'secure reveal validates identity and returns refreshed details: mode=$mode',
      (tester) async {
        stubLoaded(externalReferenceId: 'provider-card');
        final finance = _MockFinance();
        final platform = secure.TestWebViewPlatform();
        WebViewPlatform.instance = platform;
        when(() => repo.finance).thenReturn(finance);
        when(finance.overview).thenAnswer(
          (_) async => {
            'capabilities': {'environment': 'sandbox'},
          },
        );
        when(
          () => finance.post('cards/card_1/display-session', {
            'passcode': '1234',
          }),
        ).thenAnswer(
          (_) async => {
            'token': 'synthetic',
            'cardId': invalid ? 'wrong-card' : 'provider-card',
          },
        );
        getIt.registerSingleton<CardsRepository>(repo);
        getIt.registerSingleton<AppConfig>(
          const AppConfig(
            apiBaseUrl: 'https://api.example.test/api',
            supabaseUrl: '',
            socketUrl: '',
            flavor: AppFlavor.dev,
            appName: 'Bonde',
          ),
        );
        await pumpScreen(tester);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Reveal card details'));
        await tester.pumpAndSettle();
        await completeFinanceConfirmation(tester);
        if (invalid) {
          expect(platform.creations, 0);
          expect(find.byType(SecureCardScreen), findsNothing);
          expect(
            find.text('Could not open card details. Please try again.'),
            findsOneWidget,
          );
        } else {
          expect(find.byType(SecureCardScreen), findsOneWidget);
          expect(platform.controller.origin, 'https://api.example.test');
          if (mode == 'expire') {
            await tester.pump(const Duration(seconds: 90));
          } else {
            await tester.tap(find.byTooltip('Back'));
          }
          await tester.pump();
          platform.controller.cleared.complete();
          await tester.pumpAndSettle();
          expect(find.byType(SecureCardScreen), findsNothing);
          expect(
            find.text(
              mode == 'expire'
                  ? 'Secure display expired. View card details again for a new session.'
                  : 'Secure card details hidden. View again to open a new session.',
            ),
            findsOneWidget,
          );
          verify(() => repo.get('card_1')).called(2);
        }
      },
    );
  }
  testWidgets(
    'confirmed return sends the reviewed amount through the financial command',
    (tester) async {
      stubLoaded();
      getIt.registerSingleton<CardsRepository>(repo);
      when(
        () => repo.command(
          'RETURN',
          '1234',
          cardId: 'card_1',
          currency: 'NGN',
          amount: '1.00',
        ),
      ).thenAnswer((_) async => {'status': 'SUCCEEDED'});
      await pumpScreen(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Card options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Return funds to wallet'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '1.00');
      await tester.tap(find.text('Review'));
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);
      verify(
        () => repo.command(
          'RETURN',
          '1234',
          cardId: 'card_1',
          currency: 'NGN',
          amount: '1.00',
        ),
      ).called(1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('renders the card, actions, rules panel and transactions', (
    tester,
  ) async {
    stubLoaded(
      transactions: <CardTransaction>[sampleTransaction()],
      externalReferenceId: 'flw-1',
    );

    await pumpScreen(tester);

    expect(find.text('Weekend spending'), findsOneWidget);
    expect(find.text('•••• •••• •••• 4242'), findsOneWidget);
    expect(find.text('Standard'), findsOneWidget);

    expect(find.text('Pause'), findsOneWidget);
    expect(find.text('Edit Rules'), findsOneWidget);
    expect(find.text('Destroy'), findsOneWidget);

    expect(find.byType(CardVariantDetails), findsNothing);
    expect(find.text('Usage Limit'), findsNothing);
    expect(find.text('Limit status'), findsNothing);
    expect(find.text('State'), findsNothing);
    expect(find.text('Restrictions'), findsNothing);

    expect(find.text('Recent transaction'), findsOneWidget);
    expect(find.text('Spotify'), findsOneWidget);
    expect(find.textContaining('₦14.00'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('merchant-locked card shows its allowlist rows', (tester) async {
    stubLoaded(
      locks: <CardLockDto>[
        sampleLock(lockType: CardLockType.merchant),
        sampleLock(id: 'lock_2', lockType: CardLockType.budget),
      ],
      merchants: <CardMerchantDto>[sampleMerchant(merchantName: 'Google')],
    );

    await pumpScreen(tester);

    expect(find.text('Merchant-Locked'), findsOneWidget);
    expect(find.text('Allowed Merchant'), findsOneWidget);
    expect(find.text('Google'), findsOneWidget);
  });

  testWidgets(
    'self-destruct card shows its configured usage and spending limits',
    (tester) async {
      stubLoaded(
        locks: <CardLockDto>[
          sampleLock(
            lockType: CardLockType.selfDestruct,
            config: {'usageLimit': 5, 'usageCount': 2},
          ),
        ],
        card: sampleCard(maxSpendLimit: '10000.00'),
      );

      await pumpScreen(tester);

      expect(find.text('Self-Destruct'), findsWidgets);
      expect(find.text('Usage Limit'), findsOneWidget);
      expect(find.text('2/5'), findsOneWidget);
      expect(find.text('₦10,000.00'), findsOneWidget);
    },
  );

  testWidgets('a destination-locked card shows the allowed-categories row', (
    tester,
  ) async {
    stubLoaded(
      locks: <CardLockDto>[sampleLock(lockType: CardLockType.category)],
      categories: <CardCategoryDto>[sampleCategory()],
    );

    await pumpScreen(tester);

    expect(find.text('Allowed Categories'), findsOneWidget);
    expect(find.text('Travel & Hotels'), findsOneWidget);
  });

  testWidgets('pause displays the provider-confirmed state', (tester) async {
    stubLoaded();
    when(() => repo.pause('card_1', passcode: '1234')).thenAnswer(
      (_) async => sampleCard(id: 'card_1', status: CardStatus.paused),
    );

    await pumpScreen(tester);
    await tester.tap(find.text('Pause'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);

    expect(find.byType(CardActionConfirmationSheet), findsOneWidget);
    verifyNever(() => repo.pause(any(), passcode: '1234'));
    await tester.tap(find.widgetWithText(FilledButton, 'Pause'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);

    verify(() => repo.pause('card_1', passcode: '1234')).called(1);
    expect(find.text('Resume'), findsOneWidget);
    expect((cubit.state as CardDetailLoaded).card.status, CardStatus.paused);
  });

  final variants = <CardVariant, (CardLockType?, Color)>{
    CardVariant.standard: (null, const Color(0xFFE53935)),
    CardVariant.selfDestruct: (
      CardLockType.selfDestruct,
      const Color(0xFF7C5CDB),
    ),
    CardVariant.merchantLocked: (
      CardLockType.merchant,
      const Color(0xFFB57C50),
    ),
    CardVariant.timeLocked: (CardLockType.time, const Color(0xFF2E8B57)),
    CardVariant.categoryLocked: (
      CardLockType.category,
      const Color(0xFF1E90FF),
    ),
    CardVariant.budgetLocked: (CardLockType.budget, const Color(0xFF008B8B)),
  };
  for (final entry in variants.entries) {
    testWidgets(
      '${entry.key.label} details has the reference color and card layout',
      (tester) async {
        stubLoaded(
          locks: [
            if (entry.value.$1 case final type?) sampleLock(lockType: type),
          ],
        );
        await pumpScreen(tester);
        final card = tester.widget<BondeVirtualCard>(
          find.byType(BondeVirtualCard),
        );
        expect(card.cardColor, entry.value.$2);
        expect(card.detailsLayout, isTrue);
        expect(card.initiallyBlurred, isFalse);
        expect(
          tester.getTopLeft(find.text('VISA')).dy,
          lessThan(tester.getTopLeft(find.text('•••• •••• •••• 4242')).dy),
        );
        expect(
          tester.getTopLeft(find.text('•••• •••• •••• 4242')).dy,
          lessThan(tester.getTopLeft(find.text('Weekend spending')).dy),
        );
        expect(
          tester.getTopLeft(find.text('CVV')).dx,
          greaterThan(tester.getTopLeft(find.text('Weekend spending')).dx),
        );
        expect(
          find.byType(CardVariantDetails),
          entry.key == CardVariant.standard ? findsNothing : findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('budget details display the actual amount and progress', (
    tester,
  ) async {
    stubLoaded(
      locks: [sampleLock(lockType: CardLockType.budget)],
      card: sampleCard(monthlyLimit: '5000.00', totalSpent: '1250.00'),
    );
    await pumpScreen(tester);
    expect(find.text('Budget amount'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(CardVariantDetails),
        matching: find.text('₦5,000.00'),
      ),
      findsOneWidget,
    );
    expect(find.text('₦1,250.00 / ₦5,000.00'), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      0.25,
    );
  });

  testWidgets('time details include the dates and times from the lock', (
    tester,
  ) async {
    stubLoaded(
      locks: [
        sampleLock(
          lockType: CardLockType.time,
          config: {
            'start': '2026-10-01T10:00:00',
            'end': '2026-10-31T21:00:00',
          },
        ),
      ],
    );
    await pumpScreen(tester);
    expect(find.text('Active Period'), findsOneWidget);
    expect(
      find.text('01 Oct 2026 – 31 Oct 2026\n10:00 AM – 09:00 PM'),
      findsOneWidget,
    );
  });

  testWidgets('View all opens the loaded card transactions', (tester) async {
    stubLoaded(
      transactions: [
        for (var i = 0; i < 6; i++)
          sampleTransaction(id: 'txn_$i', description: 'Payment $i'),
      ],
    );
    await pumpScreen(tester);
    await tester.ensureVisible(find.text('View all'));
    await tester.tap(find.text('View all'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);
    expect(find.text('Card Transactions'), findsOneWidget);
    expect(find.text('Payment 5'), findsOneWidget);
  });

  testWidgets('options menu displays the card history', (tester) async {
    stubLoaded(history: [sampleHistory(event: 'pause')]);
    await pumpScreen(tester);
    await tester.tap(find.byTooltip('Card options'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);
    await tester.tap(find.text('View History Log'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);
    expect(find.text('Card History Log'), findsOneWidget);
    expect(find.text('Card Paused'), findsOneWidget);
  });

  testWidgets(
    'Edit Rules saves the existing card and refreshes details on return',
    (tester) async {
      stubLoaded(
        card: sampleCard(maxSpendLimit: '50.00'),
        locks: [
          sampleLock(config: {'usageLimit': 1}),
        ],
      );
      when(
        () => repo.updateRules(
          'card_1',
          any(),
          passcode: '1234',
          rulesVersion: 1,
        ),
      ).thenAnswer((_) async {
        final updated = sampleCard(maxSpendLimit: '100.00');
        stubLoaded(
          card: updated,
          locks: [
            sampleLock(config: {'usageLimit': 1}),
          ],
        );
        return updated;
      });
      await pumpScreen(tester);
      await tester.tap(find.text('Edit Rules'));
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);
      expect(find.text('Edit Rules'), findsOneWidget);
      expect(find.textContaining('STEP '), findsNothing);
      expect(find.text('Save'), findsOneWidget);
      await tester.enterText(
        find
            .descendant(
              of: find.byType(LimitAmountField),
              matching: find.byType(TextField),
            )
            .first,
        '100',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);
      final changes =
          verify(
                () => repo.updateRules(
                  'card_1',
                  captureAny(),
                  passcode: '1234',
                  rulesVersion: 1,
                ),
              ).captured.single
              as Map;
      expect(changes['maxSpendLimit'], '100.00');
      expect(changes['lock'], {
        'config': {'usageLimit': 1},
      });
      expect(find.text('Card Details'), findsOneWidget);
      expect((cubit.state as CardDetailLoaded).card.maxSpendLimit, '100.00');
      expect(find.text('₦100.00'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('hamburger activity pages switch and return to card details', (
    tester,
  ) async {
    stubLoaded(history: [sampleHistory(event: 'create')]);
    await pumpScreen(tester);
    await tester.tap(find.byTooltip('Card options'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);
    await tester.tap(find.text('View Transactions'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);
    expect(find.text('Card Transactions'), findsOneWidget);
    await tester.tap(find.byTooltip('Card activity options'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);
    await tester.tap(find.text('View History Log'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);
    expect(find.text('Card Created'), findsOneWidget);
    await tester.tap(find.byTooltip('Back').last);
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);
    expect(find.text('Card Details'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failed pause keeps Pause and surfaces the snackbar', (
    tester,
  ) async {
    stubLoaded();
    when(() => repo.pause('card_1', passcode: '1234')).thenThrow(
      const ApiFailure(kind: FailureKind.business, message: 'Cannot pause'),
    );

    await pumpScreen(tester);
    await tester.tap(find.text('Pause'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Pause'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);

    // The listener surfaces the server failure message.
    expect(find.text('Cannot pause'), findsOneWidget);
    expect(find.text('Pause'), findsOneWidget);
    expect(find.text('Resume'), findsNothing);
  });

  testWidgets('destroying a provider-issued card confirms then cancels', (
    tester,
  ) async {
    stubLoaded(externalReferenceId: 'flw-1');
    when(() => repo.retire('card_1', passcode: '1234')).thenAnswer(
      (_) async => sampleCard(
        id: 'card_1',
        status: CardStatus.cancelled,
        externalReferenceId: 'flw-1',
      ),
    );

    await pumpScreen(tester);
    await tester.tap(find.text('Destroy'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);

    expect(find.text('Destroy card?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Destroy'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);

    verify(() => repo.retire('card_1', passcode: '1234')).called(1);
    expect((cubit.state as CardDetailLoaded).card.status, CardStatus.cancelled);
  });

  for (final action in ['Pause', 'Destroy']) {
    testWidgets('cancelling $action leaves the card unchanged', (tester) async {
      stubLoaded(externalReferenceId: 'flw-1');
      await pumpScreen(tester);
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);
      expect(find.byType(CardActionConfirmationSheet), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Cancel'));
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);
      expect(find.byType(CardActionConfirmationSheet), findsNothing);
      expect((cubit.state as CardDetailLoaded).card.status, CardStatus.active);
      verifyNever(() => repo.pause(any(), passcode: '1234'));
      verifyNever(() => repo.retire(any(), passcode: '1234'));
    });
  }

  testWidgets('resuming a paused card calls the existing backend action', (
    tester,
  ) async {
    stubLoaded(
      card: sampleCard(id: 'card_1', status: CardStatus.paused),
    );
    when(
      () => repo.resume('card_1', passcode: '1234'),
    ).thenAnswer((_) async => sampleCard(id: 'card_1'));
    await pumpScreen(tester);
    await tester.tap(find.text('Resume'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);
    verify(() => repo.resume('card_1', passcode: '1234')).called(1);
    expect((cubit.state as CardDetailLoaded).card.status, CardStatus.active);
  });

  testWidgets('shows a skeleton while the detail loads', (tester) async {
    final completer = Completer<CardDto>();
    when(() => repo.get('card_1')).thenAnswer((_) => completer.future);
    when(
      () => repo.locks('card_1'),
    ).thenAnswer((_) async => const <CardLockDto>[]);
    when(
      () => repo.merchants('card_1'),
    ).thenAnswer((_) async => const <CardMerchantDto>[]);
    when(
      () => repo.categories('card_1'),
    ).thenAnswer((_) async => const <CardCategoryDto>[]);
    when(
      () => repo.history('card_1'),
    ).thenAnswer((_) async => const <CardHistoryDto>[]);
    when(() => repo.transactions('card_1')).thenAnswer(
      (_) async => const PaginatedResponse<CardTransaction>(
        items: <CardTransaction>[],
        total: 0,
        page: 1,
        pageSize: 20,
        totalPages: 0,
      ),
    );

    setDesignSize(tester);
    mockImageAssets(tester);
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => ownedFinance(child!),
        theme: BondeTheme.dark(),
        scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
        home: CardDetailsScreen(cardId: 'card_1', cubit: cubit),
      ),
    );
    await tester.pump();

    expect(find.byType(SkeletonBox), findsWidgets);

    completer.complete(sampleCard(id: 'card_1'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);

    expect(find.text('Weekend spending'), findsOneWidget);
  });
}
