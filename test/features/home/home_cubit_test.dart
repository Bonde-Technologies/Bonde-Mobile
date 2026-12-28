import 'dart:async';

import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/storage/offline_cache.dart';
import 'package:bonde/features/home/data/home_cache.dart';
import 'package:bonde/features/home/data/home_models.dart';
import 'package:bonde/features/home/data/home_repository.dart';
import 'package:bonde/features/home/presentation/home_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockHomeRepository extends Mock implements HomeRepository {}

class _MockLoggingService extends Mock implements LoggingService {}

class _MemoryCache implements OfflineCache {
  final values = <String, Object?>{};
  @override
  Future<void> init() async {}
  @override
  Future<T?> read<T>(String key) async => values[key] as T?;
  @override
  Future<void> write<T>(String key, T value) async {
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }

  @override
  Future<void> clear() async => values.clear();
}

const UserProfile _profile = UserProfile(
  fullName: 'Ada Lovelace',
  email: 'ada@example.com',
  emailVerified: true,
  phoneVerified: true,
);

const WalletBalance _balance = WalletBalance(
  balance: '125000.50',
  currency: 'NGN',
);

final HomeTransaction _transaction = HomeTransaction(
  id: 'txn_1',
  type: HomeTransactionType.deposit,
  status: HomeTransactionStatus.success,
  approvalStatus: HomeApprovalStatus.approved,
  amount: '5000.00',
  currency: 'NGN',
  createdAt: DateTime.utc(2026, 1, 5, 10),
);

void main() {
  late _MockHomeRepository repository;
  late _MockLoggingService log;
  late HomeCubit cubit;

  setUpAll(() {
    registerFallbackValue(
      const HomeFailure(
        ApiFailure(kind: FailureKind.server, message: 'fallback'),
      ),
    );
  });

  setUp(() {
    repository = _MockHomeRepository();
    log = _MockLoggingService();
    cubit = HomeCubit(repository, log);

    when(() => log.error(any(), any(), any())).thenReturn(null);
    when(repository.wallet).thenAnswer((_) async => _balance);
    when(repository.profile).thenAnswer((_) async => _profile);
    when(
      repository.recentTransactions,
    ).thenAnswer((_) async => <HomeTransaction>[_transaction]);
    when(repository.cardSpend).thenAnswer(
      (_) async => const CardSpend(spent: '8000.00', limit: '50000.00'),
    );
  });

  tearDown(() async => cubit.close());

  test('Profile handoff cannot refresh another Home account', () async {
    await cubit.load(accountId: 'owner');
    clearInteractions(repository);
    await cubit.refreshForAccount('other');
    verifyNever(repository.profile);
  });
  test('Profile handoff refreshes the retained account avatar', () async {
    await cubit.load(accountId: 'owner');
    when(repository.profile).thenAnswer(
      (_) async =>
          _profile.copyWith(avatarUrl: 'https://fixture.example/new.png'),
    );
    await cubit.refreshForAccount('owner');
    expect(
      (cubit.state as HomeLoaded).profile?.avatarUrl,
      'https://fixture.example/new.png',
    );
  });
  test(
    'cached dashboard survives a new cubit and updates after all reads',
    () async {
      final cache = HomeCache(_MemoryCache());
      await cubit.close();
      cubit = HomeCubit(repository, log, cache: cache);
      await cubit.load(accountId: 'ada');
      await cubit.close();
      cubit = HomeCubit(repository, log, cache: cache);
      final wallet = Completer<WalletBalance>();
      when(repository.wallet).thenAnswer((_) => wallet.future);
      final loadedCache = expectLater(
        cubit.stream,
        emitsThrough(
          predicate<HomeLoaded>(
            (state) =>
                state.isRefreshing && state.balance?.balance == '125000.50',
          ),
        ),
      );
      final loading = cubit.load(accountId: 'ada');
      await loadedCache;
      expect((cubit.state as HomeLoaded).transactions.single.id, 'txn_1');
      expect((cubit.state as HomeLoaded).profile?.firstName, 'Ada');
      expect((cubit.state as HomeLoaded).cardSpend?.spent, '8000.00');
      wallet.complete(const WalletBalance(balance: '50.00', currency: 'NGN'));
      await loading;
      expect((cubit.state as HomeLoaded).balance?.balance, '50.00');
      expect((await cache.read('ada'))?.balance?.balance, '50.00');
    },
  );

  test('another account never sees the previous account dashboard', () async {
    final cache = HomeCache(_MemoryCache());
    await cubit.close();
    cubit = HomeCubit(repository, log, cache: cache);
    await cubit.load(accountId: 'ada');
    final pending = Completer<WalletBalance>();
    when(repository.wallet).thenAnswer((_) => pending.future);
    final loading = cubit.load(accountId: 'another-user');
    expect(cubit.state, isA<HomeLoading>());
    expect(await cache.read('another-user'), isNull);
    pending.complete(const WalletBalance(balance: '0.00', currency: 'NGN'));
    await loading;
  });

  test('late requests cannot replace a newer account dashboard', () async {
    final pending = Completer<WalletBalance>();
    when(repository.wallet).thenAnswer((_) => pending.future);
    final old = cubit.load(accountId: 'ada');
    when(repository.wallet).thenAnswer((_) async => WalletBalance.zero);
    await cubit.load(accountId: 'another-user');
    pending.complete(_balance);
    await old;
    expect((cubit.state as HomeLoaded).balance, WalletBalance.zero);
  });

  test('unreadable cache does not prevent live Home data', () async {
    final storage = _MemoryCache()
      ..values['home.finance.v1.ada'] = {'balance': 'broken'};
    await cubit.close();
    cubit = HomeCubit(repository, log, cache: HomeCache(storage));
    await cubit.load(accountId: 'ada');
    expect((cubit.state as HomeLoaded).balance, _balance);
  });

  test(
    'cached Home remains visible when every background request fails',
    () async {
      final cache = HomeCache(_MemoryCache());
      await cache.write(
        'ada',
        HomeSnapshot(
          profile: _profile,
          balance: _balance,
          transactions: [_transaction],
        ),
      );
      await cubit.close();
      cubit = HomeCubit(repository, log, cache: cache);
      const offline = ApiFailure(kind: FailureKind.network, message: 'offline');
      when(repository.wallet).thenThrow(offline);
      when(repository.profile).thenThrow(offline);
      when(repository.recentTransactions).thenThrow(offline);
      when(repository.cardSpend).thenThrow(offline);
      await cubit.load(accountId: 'ada');
      final loaded = cubit.state as HomeLoaded;
      expect(loaded.balance, _balance);
      expect(loaded.profile, _profile);
      expect(loaded.transactions, [_transaction]);
      expect(loaded.isRefreshing, false);
      expect(loaded.error, contains('may be out of date'));
    },
  );

  test('load emits loaded with every section resolved', () async {
    await cubit.load();

    final state = cubit.state;
    expect(state, isA<HomeLoaded>());
    final loaded = state as HomeLoaded;
    // Guards the Future.wait ordering: wallet and profile are easy to swap.
    expect(loaded.balance?.balance, '125000.50');
    expect(loaded.profile?.firstName, 'Ada');
    expect(loaded.transactions, hasLength(1));
    expect(loaded.cardSpend?.limit, '50000.00');
    expect(loaded.isRefreshing, isFalse);
  });

  test('load passes through HomeLoading before the data arrives', () async {
    final expectation = expectLater(
      cubit.stream,
      emitsInOrder(<Matcher>[isA<HomeLoading>(), isA<HomeLoaded>()]),
    );

    await cubit.load();
    await expectation;
  });

  test('a single failing section does not blank the other sections', () async {
    when(repository.recentTransactions).thenThrow(
      const ApiFailure(kind: FailureKind.network, message: 'offline'),
    );

    await cubit.load();

    final loaded = cubit.state as HomeLoaded;
    expect(loaded.balance?.balance, '125000.50');
    expect(loaded.profile?.firstName, 'Ada');
    expect(loaded.transactions, isEmpty);
    expect(loaded.error, isNotNull);
    verify(() => log.error(any(), any(), any())).called(1);
  });

  test(
    'an unexpected error is isolated instead of stranding the skeleton',
    () async {
      when(repository.profile).thenThrow(StateError('boom'));

      await cubit.load();

      final loaded = cubit.state as HomeLoaded;
      expect(loaded.profile, isNull);
      expect(loaded.balance?.balance, '125000.50');
    },
  );

  test(
    'emits HomeFailure only when every section fails on first load',
    () async {
      const failure = ApiFailure(kind: FailureKind.server, message: 'down');
      when(repository.wallet).thenThrow(failure);
      when(repository.profile).thenThrow(failure);
      when(repository.recentTransactions).thenThrow(failure);
      when(repository.cardSpend).thenThrow(failure);

      await cubit.load();

      expect(cubit.state, isA<HomeFailure>());
      // The cubit normalises to its own copy rather than leaking a raw endpoint
      // message to the UI.
      expect(
        (cubit.state as HomeFailure).failure.message,
        'Could not load your home feed.',
      );
    },
  );

  test('refresh keeps existing data on screen and clears the error', () async {
    await cubit.load();
    final before = cubit.state as HomeLoaded;

    when(repository.profile).thenAnswer(
      (_) async => const UserProfile(
        fullName: 'Grace Hopper',
        email: 'grace@example.com',
        emailVerified: true,
        phoneVerified: true,
      ),
    );

    final expectation = expectLater(
      cubit.stream,
      emitsThrough(
        predicate<HomeLoaded>(
          (HomeLoaded s) => s.isRefreshing && s.profile?.firstName == 'Ada',
        ),
      ),
    );

    await cubit.refresh();
    await expectation;

    final after = cubit.state as HomeLoaded;
    expect(after.profile?.firstName, 'Grace');
    // A refresh must never resurrect the pre-refresh balance as a stale value.
    expect(after.balance?.balance, before.balance?.balance);
    expect(after.isRefreshing, isFalse);
  });

  test(
    'failed refresh preserves balance and recovery clears stale notice',
    () async {
      await cubit.load();
      const offline = ApiFailure(kind: FailureKind.network, message: 'offline');
      when(repository.wallet).thenThrow(offline);

      await cubit.refresh();
      final stale = cubit.state as HomeLoaded;
      expect(stale.balance, _balance);
      expect(stale.error, contains('may be out of date'));

      when(repository.wallet).thenAnswer((_) async => _balance);
      await cubit.refresh();
      final recovered = cubit.state as HomeLoaded;
      expect(recovered.balance, _balance);
      expect(recovered.error, isNull);
    },
  );

  test('refresh before any successful load falls back to load', () async {
    final expectation = expectLater(
      cubit.stream,
      emitsInOrder(<Matcher>[isA<HomeLoading>(), isA<HomeLoaded>()]),
    );

    await cubit.refresh();
    await expectation;
  });

  test('a card roll-up without a limit reports hasLimit false', () async {
    when(
      repository.cardSpend,
    ).thenAnswer((_) async => const CardSpend(spent: '0.00', limit: ''));

    await cubit.load();

    expect((cubit.state as HomeLoaded).cardSpend?.hasLimit, isFalse);
  });
}
