import 'dart:async';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/features/cards/cards_detail_cubit.dart';
import 'package:bonde/features/cards/data/card_access.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'cards_samples.dart';

class _MockRepo extends Mock implements CardsRepository {}

class _MockLog extends Mock implements LoggingService {}

void main() {
  late _MockRepo repo;
  late _MockLog log;
  late CardDetailCubit cubit;

  setUp(() {
    repo = _MockRepo();
    when(
      () => repo.availability(any()),
    ).thenAnswer((_) async => const CardAvailability('NONE'));
    log = _MockLog();
    when(() => log.error(any(), any(), any())).thenReturn(null);
    cubit = CardDetailCubit(repo, log);
    addTearDown(cubit.close);
  });

  PaginatedResponse<CardTransaction> txnPage() =>
      const PaginatedResponse<CardTransaction>(
        items: <CardTransaction>[],
        total: 0,
        page: 1,
        pageSize: 20,
        totalPages: 0,
      );

  void stubHappyPath({String id = 'card_1', String? externalReferenceId}) {
    when(() => repo.get(id)).thenAnswer(
      (_) async => sampleCard(id: id, externalReferenceId: externalReferenceId),
    );
    when(() => repo.locks(id)).thenAnswer((_) async => const <CardLockDto>[]);
    when(
      () => repo.merchants(id),
    ).thenAnswer((_) async => const <CardMerchantDto>[]);
    when(
      () => repo.categories(id),
    ).thenAnswer((_) async => const <CardCategoryDto>[]);
    when(
      () => repo.history(id),
    ).thenAnswer((_) async => const <CardHistoryDto>[]);
    when(() => repo.transactions(id)).thenAnswer((_) async => txnPage());
  }

  test(
    'pending pause keeps the real state and rejects duplicate mutation',
    () async {
      stubHappyPath();
      await cubit.load('card_1');
      final pending = Completer<CardDto>();
      when(
        () => repo.pause('card_1', passcode: '1234'),
      ).thenAnswer((_) => pending.future);
      final first = cubit.setPaused(paused: true, passcode: '1234');
      expect((cubit.state as CardDetailLoaded).card.status, CardStatus.active);
      expect(await cubit.setPaused(paused: true, passcode: '1234'), false);
      pending.complete(sampleCard());
      expect(await first, true);
      expect((cubit.state as CardDetailLoaded).card.status, CardStatus.active);
      verify(() => repo.pause('card_1', passcode: '1234')).called(1);
    },
  );
  test(
    'disposed detail discards the fatal read before subresource fanout',
    () async {
      final gate = Completer<CardDto>();
      when(() => repo.get('card_1')).thenAnswer((_) => gate.future);
      var alive = true;
      cubit.isSessionActive = () => alive;
      final pending = cubit.load('card_1');
      alive = false;
      gate.complete(sampleCard());
      await pending;
      expect(cubit.state, isA<CardDetailLoading>());
      verifyNever(() => repo.locks(any()));
    },
  );

  test(
    'load fans out the card and all sub-resources into one loaded state',
    () async {
      when(() => repo.get('card_1')).thenAnswer((_) async => sampleCard());
      when(() => repo.locks('card_1')).thenAnswer(
        (_) async => <CardLockDto>[sampleLock(lockType: CardLockType.category)],
      );
      when(
        () => repo.merchants('card_1'),
      ).thenAnswer((_) async => <CardMerchantDto>[sampleMerchant()]);
      when(
        () => repo.categories('card_1'),
      ).thenAnswer((_) async => <CardCategoryDto>[sampleCategory()]);
      when(
        () => repo.history('card_1'),
      ).thenAnswer((_) async => <CardHistoryDto>[sampleHistory()]);
      when(() => repo.transactions('card_1')).thenAnswer(
        (_) async => PaginatedResponse<CardTransaction>(
          items: <CardTransaction>[sampleTransaction()],
          total: 1,
          page: 1,
          pageSize: 20,
          totalPages: 1,
        ),
      );

      await cubit.load('card_1');

      final state = cubit.state as CardDetailLoaded;
      expect(state.card.id, 'card_1');
      expect(state.variant, CardVariant.categoryLocked);
      expect(state.locks, hasLength(1));
      expect(state.merchants.single.merchantName, 'Google');
      expect(state.categories.single.label, 'Travel & Hotels');
      expect(state.history.single.event, 'update');
      expect(state.transactions.single.title, 'Spotify');
    },
  );

  test('a failed card fetch emits a failure state', () async {
    when(() => repo.get('card_1')).thenThrow(
      const ApiFailure(kind: FailureKind.network, message: 'Offline'),
    );
    when(() => repo.locks(any())).thenThrow(
      const ApiFailure(kind: FailureKind.network, message: 'Offline'),
    );

    await cubit.load('card_1');

    expect(cubit.state, isA<CardDetailFailure>());
    expect((cubit.state as CardDetailFailure).failure.message, 'Offline');
  });

  test('failed sub-resources degrade to empty lists, not failure', () async {
    when(() => repo.get('card_1')).thenAnswer((_) async => sampleCard());
    when(() => repo.locks('card_1')).thenThrow(
      const ApiFailure(kind: FailureKind.network, message: 'Offline'),
    );
    when(() => repo.merchants('card_1')).thenThrow(
      const ApiFailure(kind: FailureKind.server, message: 'Server down'),
    );
    when(
      () => repo.categories('card_1'),
    ).thenAnswer((_) async => <CardCategoryDto>[sampleCategory()]);
    when(
      () => repo.history('card_1'),
    ).thenAnswer((_) async => const <CardHistoryDto>[]);
    when(() => repo.transactions('card_1')).thenAnswer((_) async => txnPage());

    await cubit.load('card_1');

    final state = cubit.state as CardDetailLoaded;
    expect(state.locks, isEmpty);
    expect(state.merchants, isEmpty);
    expect(state.categories, hasLength(1));
    expect(state.variant, CardVariant.standard);
  });

  test('setPaused publishes the confirmed provider state', () async {
    stubHappyPath();
    await cubit.load('card_1');

    when(
      () => repo.pause('card_1', passcode: '1234'),
    ).thenAnswer((_) async => sampleCard(status: CardStatus.paused));

    final ok = await cubit.setPaused(paused: true, passcode: '1234');

    expect(ok, isTrue);
    final state = cubit.state as CardDetailLoaded;
    expect(state.card.status, CardStatus.paused);
    verify(() => repo.pause('card_1', passcode: '1234')).called(1);
  });

  test('a failed pause preserves the real state and returns false', () async {
    stubHappyPath();
    await cubit.load('card_1');

    when(() => repo.pause('card_1', passcode: '1234')).thenThrow(
      const ApiFailure(
        kind: FailureKind.business,
        message: 'Card is cancelled',
      ),
    );

    final ok = await cubit.setPaused(paused: true, passcode: '1234');

    expect(ok, isFalse);
    final state = cubit.state as CardDetailLoaded;
    expect(state.card.status, CardStatus.active);
    expect(state.error, 'Card is cancelled');
  });

  test('destroy replaces the card with the server CANCELLED record', () async {
    stubHappyPath(externalReferenceId: 'flw-1');
    await cubit.load('card_1');

    when(() => repo.retire('card_1', passcode: '1234')).thenAnswer(
      (_) async => sampleCard(
        status: CardStatus.cancelled,
        externalReferenceId: 'flw-1',
      ),
    );

    final ok = await cubit.destroy(
      passcode: '1234',
      cancellationReason: 'lost',
    );

    expect(ok, isTrue);
    final state = cubit.state as CardDetailLoaded;
    expect(state.card.status, CardStatus.cancelled);
    verify(() => repo.retire('card_1', passcode: '1234')).called(1);
  });

  test('a failed destroy keeps the card and surfaces the error', () async {
    stubHappyPath(externalReferenceId: 'flw-1');
    await cubit.load('card_1');

    when(() => repo.retire('card_1', passcode: '1234')).thenThrow(
      const ApiFailure(
        kind: FailureKind.business,
        message: 'Balance outstanding',
      ),
    );

    final ok = await cubit.destroy(
      passcode: '1234',
      cancellationReason: 'lost',
    );

    expect(ok, isFalse);
    final state = cubit.state as CardDetailLoaded;
    expect(state.card.status, CardStatus.active);
    expect(state.error, 'Balance outstanding');
  });
}
