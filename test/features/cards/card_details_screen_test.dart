import 'dart:async';

import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/skeleton.dart';
import 'package:bonde/features/cards/cards_detail_cubit.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:bonde/features/cards/presentation/card_details_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/set_design_size.dart';
import 'cards_samples.dart';

final GetIt getIt = GetIt.instance;

class _MockRepo extends Mock implements CardsRepository {}

class _MockLog extends Mock implements LoggingService {}

void main() {
  late _MockRepo repo;
  late _MockLog log;
  late CardDetailCubit cubit;

  setUp(() {
    repo = _MockRepo();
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
  }) {
    when(() => repo.get('card_1')).thenAnswer(
      (_) async =>
          sampleCard(id: 'card_1', externalReferenceId: externalReferenceId),
    );
    when(() => repo.locks('card_1')).thenAnswer((_) async => locks);
    when(() => repo.merchants('card_1')).thenAnswer((_) async => merchants);
    when(() => repo.categories('card_1')).thenAnswer((_) async => categories);
    when(
      () => repo.history('card_1'),
    ).thenAnswer((_) async => const <CardHistoryDto>[]);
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
    await tester.pumpWidget(
      MaterialApp(
        theme: BondeTheme.dark(),
        scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
        home: CardDetailsScreen(cardId: 'card_1', cubit: cubit),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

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

    expect(find.text('Limit status'), findsOneWidget);
    expect(find.text('₦2,500.00 / ₦20,000.00'), findsOneWidget);
    expect(find.text('State'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);

    expect(find.text('RECENT TRANSACTIONS'), findsOneWidget);
    expect(find.text('Spotify'), findsOneWidget);
    expect(find.text('₦14.00'), findsOneWidget);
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
    expect(find.text('Allowed merchants'), findsOneWidget);
    expect(find.text('Google'), findsOneWidget);
  });

  testWidgets('self-destruct card shows the mode row', (tester) async {
    stubLoaded(
      locks: <CardLockDto>[sampleLock(lockType: CardLockType.selfDestruct)],
    );

    await pumpScreen(tester);

    expect(find.text('Self-Destruct'), findsWidgets);
    expect(find.text('Mode'), findsOneWidget);
    expect(find.text('Self-destruct'), findsOneWidget);
  });

  testWidgets('a destination-locked card shows the allowed-categories row', (
    tester,
  ) async {
    stubLoaded(
      locks: <CardLockDto>[sampleLock(lockType: CardLockType.category)],
      categories: <CardCategoryDto>[sampleCategory()],
    );

    await pumpScreen(tester);

    expect(find.text('Allowed categories'), findsOneWidget);
    expect(find.text('Travel & Hotels'), findsOneWidget);
  });

  testWidgets('pause flips the label optimistically and confirms', (
    tester,
  ) async {
    stubLoaded();
    when(() => repo.pause('card_1')).thenAnswer(
      (_) async => sampleCard(id: 'card_1', status: CardStatus.paused),
    );

    await pumpScreen(tester);
    await tester.tap(find.text('Pause'));
    await tester.pumpAndSettle();

    verify(() => repo.pause('card_1')).called(1);
    expect(find.text('Resume'), findsOneWidget);
    expect(find.text('Paused'), findsOneWidget);
  });

  testWidgets('a failed pause keeps Pause and surfaces the snackbar', (
    tester,
  ) async {
    stubLoaded();
    when(() => repo.pause('card_1')).thenThrow(
      const ApiFailure(kind: FailureKind.business, message: 'Cannot pause'),
    );

    await pumpScreen(tester);
    await tester.tap(find.text('Pause'));
    await tester.pumpAndSettle();

    // The listener surfaces the server failure message.
    expect(find.text('Cannot pause'), findsOneWidget);
    expect(find.text('Pause'), findsOneWidget);
    expect(find.text('Resume'), findsNothing);
  });

  testWidgets('destroying a provider-issued card confirms then cancels', (
    tester,
  ) async {
    stubLoaded(externalReferenceId: 'flw-1');
    when(() => repo.cancel('card_1')).thenAnswer(
      (_) async => sampleCard(
        id: 'card_1',
        status: CardStatus.cancelled,
        externalReferenceId: 'flw-1',
      ),
    );

    await pumpScreen(tester);
    await tester.tap(find.text('Destroy'));
    await tester.pumpAndSettle();

    expect(find.text('Destroy card?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Destroy'));
    await tester.pumpAndSettle();

    verify(() => repo.cancel('card_1')).called(1);
    expect(find.text('Destroyed'), findsOneWidget);
  });

  testWidgets('a card without an external reference cannot be destroyed', (
    tester,
  ) async {
    stubLoaded();

    await pumpScreen(tester);
    await tester.tap(find.text('Destroy'));
    await tester.pumpAndSettle();

    expect(find.text('Destroy card?'), findsNothing);
    verifyNever(() => repo.cancel(any()));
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
        theme: BondeTheme.dark(),
        scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
        home: CardDetailsScreen(cardId: 'card_1', cubit: cubit),
      ),
    );
    await tester.pump();

    expect(find.byType(SkeletonBox), findsWidgets);

    completer.complete(sampleCard(id: 'card_1'));
    await tester.pumpAndSettle();

    expect(find.text('Weekend spending'), findsOneWidget);
  });
}
