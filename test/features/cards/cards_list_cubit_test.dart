import 'dart:async';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/features/cards/cards_list_cubit.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'cards_samples.dart';

class _MockRepo extends Mock implements CardsRepository {}

class _MockLog extends Mock implements LoggingService {}

PaginatedResponse<CardDto> _page(
  List<CardDto> items, {
  int page = 1,
  bool hasNext = false,
}) => PaginatedResponse<CardDto>(
  items: items,
  total: items.length,
  page: page,
  pageSize: 20,
  totalPages: hasNext ? page + 1 : page,
);

void main() {
  late _MockRepo repo;
  late _MockLog log;
  late CardsListCubit cubit;

  setUp(() {
    repo = _MockRepo();
    log = _MockLog();
    when(() => log.error(any(), any(), any())).thenReturn(null);
    when(
      () => repo.list(
        page: any(named: 'page'),
        pageSize: any(named: 'pageSize'),
        q: any(named: 'q'),
        filter: any(named: 'filter'),
      ),
    ).thenAnswer((_) async => _page(<CardDto>[]));
    cubit = CardsListCubit(repo, log);
    addTearDown(cubit.close);
  });

  test('detached session discards response before lock fanout', () async {
    final gate = Completer<PaginatedResponse<CardDto>>();
    when(
      () => repo.list(page: 1, pageSize: 20, q: '', filter: null),
    ).thenAnswer((_) => gate.future);
    final token = Object();
    cubit.attachOwner(token, 'old-account', 1, () => true);
    final loading = cubit.load();
    cubit.detachOwner(token);
    gate.complete(_page([sampleCard()]));
    await loading;
    expect(cubit.state, isA<CardsListInitial>());
    verifyNever(() => repo.locks(any()));
    await cubit.load();
    verify(
      () => repo.list(page: 1, pageSize: 20, q: '', filter: null),
    ).called(1);
  });

  test(
    'previous owner cannot detach the new account or publish its response',
    () async {
      final gate = Completer<PaginatedResponse<CardDto>>();
      var calls = 0;
      when(
        () => repo.list(page: 1, pageSize: 20, q: '', filter: null),
      ).thenAnswer((_) => ++calls == 1 ? gate.future : Future.value(_page([])));
      final old = Object(), current = Object();
      cubit.attachOwner(old, 'first', 1, () => true);
      final pending = cubit.load();
      cubit.attachOwner(current, 'second', 2, () => true);
      await cubit.load();
      cubit.detachOwner(old);
      gate.complete(_page([sampleCard()]));
      await pending;
      expect((cubit.state as CardsListLoaded).items, isEmpty);
      verifyNever(() => repo.locks(any()));
    },
  );

  test(
    'load fetches the first page and fans out one locks call per card',
    () async {
      when(
        () => repo.list(page: 1, pageSize: 20, q: '', filter: null),
      ).thenAnswer(
        (_) async =>
            _page(<CardDto>[sampleCard(id: 'a1'), sampleCard(id: 'a2')]),
      );
      when(() => repo.locks('a1')).thenAnswer(
        (_) async => <CardLockDto>[sampleLock(lockType: CardLockType.merchant)],
      );
      when(() => repo.locks('a2')).thenAnswer(
        (_) async => <CardLockDto>[sampleLock(lockType: CardLockType.time)],
      );

      await cubit.load();

      verify(
        () => repo.list(page: 1, pageSize: 20, q: '', filter: null),
      ).called(1);
      verify(() => repo.locks('a1')).called(1);
      verify(() => repo.locks('a2')).called(1);

      final state = cubit.state as CardsListLoaded;
      expect(state.items, hasLength(2));
      expect(state.variantOf(state.items[0]), CardVariant.merchantLocked);
      expect(state.variantOf(state.items[1]), CardVariant.timeLocked);
      expect(state.hasMore, isFalse);
    },
  );

  test(
    'a failed locks call degrades that card to Standard, not to failure',
    () async {
      when(
        () => repo.list(page: 1, pageSize: 20, q: '', filter: null),
      ).thenAnswer(
        (_) async =>
            _page(<CardDto>[sampleCard(id: 'a1'), sampleCard(id: 'a2')]),
      );
      when(() => repo.locks('a1')).thenThrow(
        const ApiFailure(kind: FailureKind.network, message: 'Offline'),
      );
      when(() => repo.locks('a2')).thenAnswer(
        (_) async => <CardLockDto>[sampleLock(lockType: CardLockType.budget)],
      );

      await cubit.load();

      final state = cubit.state as CardsListLoaded;
      expect(state.items, hasLength(2));
      expect(state.variantOf(state.items[0]), CardVariant.standard);
      expect(state.variantOf(state.items[1]), CardVariant.budgetLocked);
    },
  );

  test('load passes the selected status filter to the repository', () async {
    when(
      () => repo.list(
        page: 1,
        pageSize: 20,
        q: '',
        filter: 'effectiveStatus:PAUSED',
      ),
    ).thenAnswer((_) async => _page(<CardDto>[sampleCard(id: 'a1')]));
    when(() => repo.locks('a1')).thenAnswer((_) async => const <CardLockDto>[]);

    await cubit.load(
      filter: const CardsFilter(status: CardsStatusFilter.paused),
    );

    verify(
      () => repo.list(
        page: 1,
        pageSize: 20,
        q: '',
        filter: 'effectiveStatus:PAUSED',
      ),
    ).called(1);
  });

  test('search sends the query text to the repository', () async {
    when(
      () => repo.list(page: 1, pageSize: 20, q: 'weekend', filter: null),
    ).thenAnswer((_) async => _page(<CardDto>[sampleCard(id: 'a1')]));
    when(() => repo.locks('a1')).thenAnswer((_) async => const <CardLockDto>[]);

    await cubit.search('  weekend  ');

    verify(
      () => repo.list(page: 1, pageSize: 20, q: 'weekend', filter: null),
    ).called(1);
  });

  test('loadMore appends the next page and its variants', () async {
    when(
      () => repo.list(page: 1, pageSize: 20, q: '', filter: null),
    ).thenAnswer(
      (_) async => _page(<CardDto>[sampleCard(id: 'a1')], hasNext: true),
    );
    when(
      () => repo.list(page: 2, pageSize: 20, q: '', filter: null),
    ).thenAnswer((_) async => _page(<CardDto>[sampleCard(id: 'a2')]));
    when(
      () => repo.locks(any()),
    ).thenAnswer((_) async => const <CardLockDto>[]);

    await cubit.load();
    await cubit.loadMore();

    final state = cubit.state as CardsListLoaded;
    expect(state.items.map((c) => c.id), <String>['a1', 'a2']);
    expect(state.hasMore, isFalse);
  });

  test('refresh keeps data and clears the refreshing flag', () async {
    when(
      () => repo.list(page: 1, pageSize: 20, q: '', filter: null),
    ).thenAnswer((_) async => _page(<CardDto>[sampleCard(id: 'a1')]));
    when(() => repo.locks('a1')).thenAnswer((_) async => const <CardLockDto>[]);

    await cubit.load();
    await cubit.refresh();

    final state = cubit.state as CardsListLoaded;
    expect(state.items, hasLength(1));
    expect(state.isRefreshing, isFalse);
    verify(
      () => repo.list(page: 1, pageSize: 20, q: '', filter: null),
    ).called(2);
  });

  test('a first-page failure with no data emits a failure state', () async {
    when(() => repo.list(page: 1, pageSize: 20, q: '', filter: null)).thenThrow(
      const ApiFailure(kind: FailureKind.network, message: 'Offline'),
    );

    await cubit.load();

    expect(cubit.state, isA<CardsListFailure>());
    expect((cubit.state as CardsListFailure).failure.message, 'Offline');
  });

  test(
    'a load failure with data preserves the list and surfaces the error',
    () async {
      when(
        () => repo.list(page: 1, pageSize: 20, q: '', filter: null),
      ).thenAnswer((_) async => _page(<CardDto>[sampleCard(id: 'a1')]));
      when(
        () => repo.locks('a1'),
      ).thenAnswer((_) async => const <CardLockDto>[]);
      await cubit.load();

      when(
        () => repo.list(
          page: 1,
          pageSize: 20,
          q: '',
          filter: 'effectiveStatus:ACTIVE',
        ),
      ).thenThrow(
        const ApiFailure(kind: FailureKind.network, message: 'Offline'),
      );
      await cubit.load(
        filter: const CardsFilter(status: CardsStatusFilter.active),
      );

      final state = cubit.state as CardsListLoaded;
      expect(state.error, 'Offline');
      expect(state.items, hasLength(1));
    },
  );
}
