import 'dart:async';

import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/finance/finance_repository.dart';
import 'package:bonde/features/home/data/home_models.dart';
import 'package:bonde/features/wallet/data/wallet_insights.dart';
import 'package:bonde/features/wallet/data/wallet_repository.dart';
import 'package:bonde/features/wallet/presentation/wallet_budget_screen.dart';
import 'package:bonde/features/wallet/presentation/wallet_flow_screens.dart';
import 'package:bonde/features/wallet/presentation/wallet_screen.dart';
import 'package:bonde/features/wallet/presentation/widgets/wallet_transaction_tile.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/passcode_entry_fakes.dart';
import '../../helpers/viewport.dart';
import 'wallet_screens_test.dart' as fixture;

WalletBudget budget(String amount) => WalletBudget.fromJson({
  'currency': 'NGN',
  'monthlyBudget': amount,
  'spent': '0.00',
  'resetAt': '2027-01-01T00:00:00Z',
  'daysRemaining': 12,
  'allocations': <dynamic>[],
});
void main() {
  WidgetController.hitTestWarningShouldBeFatal = true;
  late fixture.MockRepo repo;
  late EntrySession session;
  setUp(() {
    repo = fixture.MockRepo();
    session = EntrySession(unlocked: true);
    GetIt.I.registerSingleton<UiFeedbackService>(UiFeedbackService());
    when(repo.wallet).thenAnswer((_) async => fixture.wallet());
    when(repo.transactions).thenAnswer((_) async => []);
    when(repo.budget).thenAnswer((_) async => budget('100.00'));
    when(repo.banks).thenAnswer((_) async => [fixture.bank]);
  });
  tearDown(() async {
    await session.close();
    await GetIt.I.reset();
  });
  Future<void> mount(WidgetTester t, Widget screen) async {
    setDesignViewport(t);
    mockImageAssets(t);
    await t.pumpWidget(
      BlocProvider<SessionCubit>.value(
        value: session.cubit,
        child: MaterialApp(
          theme: BondeTheme.dark(),
          scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
          home: screen,
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> amount(WidgetTester t) async {
    await fixture.safeTap(t, find.text('₦50.00'));
    await t.pumpAndSettle();
    await fixture.safeTap(t, find.text('Continue'));
    await t.pumpAndSettle();
  }

  Future<void> selectBank(WidgetTester t) async {
    await fixture.safeTap(t, find.text('Choose bank'));
    await t.pumpAndSettle();
    await fixture.safeTap(t, find.text(fixture.bank.name));
    await t.pumpAndSettle();
  }

  testWidgets('one fee lookup while Continue is pending', (t) async {
    final gate = Completer<String>();
    when(
      () => repo.withdrawalFee(amount: any(named: 'amount')),
    ).thenAnswer((_) => gate.future);
    await mount(
      t,
      WithdrawAmountScreen(
        repository: repo,
        wallet: fixture.wallet(),
        account: fixture.account,
      ),
    );
    await amount(t);
    final button = t.widget<BondeButton>(
      find.widgetWithText(BondeButton, 'Please wait…'),
    );
    expect(button.onPressed, isNull);
    verify(() => repo.withdrawalFee(amount: '50.00')).called(1);
    gate.complete('1.00');
    await t.pumpAndSettle();
    expect(find.text('Confirm withdrawal'), findsOneWidget);
  });
  for (final abandon in ['session', 'cover', 'background']) {
    testWidgets('late fee cannot open review after $abandon', (t) async {
      final gate = Completer<String>();
      when(
        () => repo.withdrawalFee(amount: any(named: 'amount')),
      ).thenAnswer((_) => gate.future);
      await mount(
        t,
        WithdrawAmountScreen(
          repository: repo,
          wallet: fixture.wallet(),
          account: fixture.account,
        ),
      );
      await amount(t);
      if (abandon == 'session') {
        session.replace(id: 'other');
      }
      if (abandon == 'cover') {
        unawaited(
          Navigator.of(t.element(find.byType(WithdrawAmountScreen))).push(
            MaterialPageRoute<void>(
              builder: (_) => const Scaffold(body: Text('Other page')),
            ),
          ),
        );
      }
      if (abandon == 'background') {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      }
      await t.pumpAndSettle();
      gate.complete('1.00');
      await t.pumpAndSettle();
      if (abandon == 'background') {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await t.pumpAndSettle();
      }
      expect(find.text('Confirm withdrawal'), findsNothing);
      expect(t.takeException(), isNull);
    });
  }
  testWidgets(
    'mismatched bank resolution stays blocked with persistent error',
    (t) async {
      when(() => repo.resolve(fixture.bank, any())).thenAnswer(
        (_) async => const WithdrawalAccount(
          bank: fixture.bank,
          number: '1111111111',
          name: 'Wrong result',
        ),
      );
      await mount(t, AddBankDetailsScreen(repository: repo));
      await selectBank(t);
      await t.enterText(find.byType(TextField), '0690000034');
      await t.pumpAndSettle();
      expect(find.textContaining('could not be verified'), findsOneWidget);
      expect(
        t
            .widget<BondeButton>(find.widgetWithText(BondeButton, 'Continue'))
            .onPressed,
        isNull,
      );
    },
  );
  testWidgets('old bank response cannot replace current typed account', (
    t,
  ) async {
    final old = Completer<WithdrawalAccount>();
    when(
      () => repo.resolve(fixture.bank, '0690000034'),
    ).thenAnswer((_) => old.future);
    when(() => repo.resolve(fixture.bank, '1111111111')).thenAnswer(
      (_) async => const WithdrawalAccount(
        bank: fixture.bank,
        number: '1111111111',
        name: 'Current owner',
      ),
    );
    await mount(t, AddBankDetailsScreen(repository: repo));
    await selectBank(t);
    await t.enterText(find.byType(TextField), '0690000034');
    await t.pump();
    await t.enterText(find.byType(TextField), '1111111111');
    await t.pumpAndSettle();
    old.complete(fixture.account);
    await t.pumpAndSettle();
    expect(find.text('Current owner'), findsOneWidget);
    expect(find.text(fixture.account.name), findsNothing);
  });
  testWidgets('replaced session removes private wallet content', (t) async {
    await mount(t, WalletScreen(repository: repo));
    expect(find.text('AVAILABLE WALLET BALANCE'), findsOneWidget);
    session.replace(id: 'other');
    await t.pumpAndSettle();
    expect(find.text('AVAILABLE WALLET BALANCE'), findsNothing);
    expect(find.textContaining('session changed'), findsOneWidget);
  });
  testWidgets('activity outage is unavailable instead of false empty', (
    t,
  ) async {
    when(repo.transactions).thenAnswer(
      (_) async => throw const ApiFailure(
        kind: FailureKind.network,
        message: 'Activity unavailable',
      ),
    );
    await mount(t, WalletScreen(repository: repo));
    expect(find.text('No transactions yet'), findsNothing);
    await t.scrollUntilVisible(
      find.text('Recent activity could not be refreshed.'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('Recent activity could not be refreshed.'),
      findsOneWidget,
    );
  });
  testWidgets('refresh failure does not leave an empty success claim', (
    t,
  ) async {
    await mount(t, WalletScreen(repository: repo));
    await t.scrollUntilVisible(
      find.text('No transactions yet'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    when(repo.transactions).thenAnswer(
      (_) async =>
          throw const ApiFailure(kind: FailureKind.network, message: 'offline'),
    );
    walletRevision.value++;
    await t.pumpAndSettle();
    expect(find.text('No transactions yet'), findsNothing);
    expect(
      find.text('Recent activity could not be refreshed.'),
      findsOneWidget,
    );
  });
  testWidgets('unconfirmed budget amount cannot display success', (t) async {
    when(
      () => repo.updateBudget('100.00'),
    ).thenAnswer((_) async => budget('200.00'));
    await mount(
      t,
      EditWalletBudgetScreen(repository: repo, budget: budget('100.00')),
    );
    await fixture.safeTap(t, find.text('Continue'));
    await t.pumpAndSettle();
    expect(find.text('Budget Updated'), findsNothing);
    expect(find.byType(EditWalletBudgetScreen), findsOneWidget);
  });
  testWidgets('successful provider row with pending approval stays Pending', (
    t,
  ) async {
    final transaction = HomeTransaction.fromJson({
      'id': 'request-1',
      'type': 'PAYMENT',
      'status': 'SUCCESS',
      'approvalStatus': 'PENDING',
      'amount': '10.00',
      'currency': 'NGN',
      'description': 'Pending card request',
      'createdAt': '2026-12-27T12:00:00Z',
    });
    await mount(t, Scaffold(body: walletTransactionTile(transaction)));
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Successful'), findsNothing);
  });
  testWidgets(
    'record handoff is exact and repeated taps push one destination',
    (t) async {
      final transaction = HomeTransaction.fromJson({
        'id': 'record-42',
        'type': 'PAYMENT',
        'status': 'SUCCESS',
        'approvalStatus': 'APPROVED',
        'amount': '10.00',
        'currency': 'NGN',
        'description': 'Exact record',
        'createdAt': '2026-12-27T12:00:00Z',
      });
      var visits = 0;
      final router = GoRouter(
        initialLocation: '/wallet-test',
        routes: [
          GoRoute(
            path: '/wallet-test',
            builder: (_, _) =>
                Scaffold(body: walletTransactionTile(transaction)),
          ),
          GoRoute(
            path: '/app/transactions/:id',
            builder: (_, state) {
              visits++;
              return Scaffold(
                body: Text("Receipt ${state.pathParameters['id']}"),
              );
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      setDesignViewport(t);
      mockImageAssets(t);
      await t.pumpWidget(
        BlocProvider<SessionCubit>.value(
          value: session.cubit,
          child: MaterialApp.router(
            theme: BondeTheme.dark(),
            routerConfig: router,
          ),
        ),
      );
      await t.pumpAndSettle();
      final callback = t.widget<InkWell>(find.byType(InkWell).first).onTap!;
      callback();
      callback();
      await t.pumpAndSettle();
      expect(find.text('Receipt record-42'), findsOneWidget);
      expect(visits, 1);
      router.pop();
      await t.pumpAndSettle();
      expect(find.text('Exact record'), findsOneWidget);
      expect(router.canPop(), isFalse);
    },
  );
  test(
    'inactive request scope rejects withdrawal and writes before API',
    () async {
      final api = fixture.MockApi();
      final repository = WalletRepository(api);
      final scope = FinanceRequestScope(
        cancel: CancelToken(),
        isActive: () => false,
        owner: 'old',
      );
      for (final action in <Future<Object?> Function()>[
        () => repository.withdraw(
          account: fixture.account,
          amount: '50.00',
          currency: 'NGN',
          passcode: '1234',
          fee: '1.00',
        ),
        () => repository.updateBudget('100.00'),
        () => repository.saveAccount(fixture.account),
        () => repository.removeSavedAccount('sample'),
        () => repository.operation('sample'),
      ]) {
        await expectLater(
          withFinanceHandoff(scope, action),
          throwsA(isA<ApiFailure>()),
        );
      }
      verifyZeroInteractions(api);
    },
  );
}
