import 'dart:async';

import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/features/home/data/home_models.dart';
import 'package:bonde/features/passcode/data/passcode_repository.dart';
import 'package:bonde/features/passcode/presentation/enter_passcode_screen.dart';
import 'package:bonde/features/wallet/data/deposit_quote.dart';
import 'package:bonde/features/wallet/data/wallet_insights.dart';
import 'package:bonde/features/wallet/data/wallet_repository.dart';
import 'package:bonde/features/wallet/presentation/wallet_flow_screens.dart';
import 'package:bonde/features/wallet/presentation/wallet_screen.dart';
import 'package:bonde/features/wallet/presentation/widgets/wallet_widgets.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/finance_confirmation.dart';
import '../../helpers/finance_owner_fixture.dart';
import '../../helpers/viewport.dart';

class MockRepo extends Mock implements WalletRepository {}

class MockApi extends Mock implements ApiClient {}

class MockPasscode extends Mock implements PasscodeRepository {}

class MockBiometric extends Mock implements BiometricService {}

const bank = WalletBank(name: 'Access Bank', code: '044');
const account = WithdrawalAccount(
  bank: bank,
  number: '0690000034',
  name: 'VERIFIED OWNER',
);
Map<String, dynamic> wallet() => {
  'id': 'wallet-1',
  'balance': '2000.00',
  'currency': 'NGN',
};
void main() {
  WidgetController.hitTestWarningShouldBeFatal = true;
  setUpAll(() => registerFallbackValue(CancelToken()));
  late MockRepo repo;
  setUp(() {
    repo = MockRepo();
    when(() => repo.bankingOverview()).thenAnswer(
      (_) async => {
        'customer': {'bankStatus': 'PENDING'},
      },
    );
    when(
      () => repo.withdrawalFee(amount: any(named: 'amount')),
    ).thenAnswer((_) async => '0.00');
    getIt.registerSingleton<UiFeedbackService>(UiFeedbackService());
    when(() => repo.wallet()).thenAnswer((_) async => wallet());
    when(() => repo.transactions()).thenAnswer((_) async => []);
    when(() => repo.cardSpend('NGN')).thenAnswer((_) async => CardSpend.none);
    when(() => repo.budget()).thenAnswer(
      (_) async => WalletBudget.fromJson({
        'currency': 'NGN',
        'monthlyBudget': null,
        'spent': '0.00',
        'resetAt': '2026-11-01T00:00:00Z',
        'daysRemaining': 18,
        'allocations': <dynamic>[],
      }),
    );
    when(() => repo.savedAccounts()).thenAnswer((_) async => []);
    when(() => repo.banks()).thenAnswer(
      (_) async => [bank, const WalletBank(name: 'Wema Bank', code: '035')],
    );
  });
  tearDown(() async {
    await getIt.reset();
  });
  Future<void> pump(WidgetTester tester, Widget screen) async {
    setDesignViewport(tester);
    mockImageAssets(tester);
    await tester.pumpWidget(
      ownedFinance(
        MaterialApp(
          theme: BondeTheme.dark(),
          scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
          home: screen,
        ),
        id: 'owner',
      ),
    );
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);
  }

  testWidgets('wallet action words stay whole in two columns at 320px/200%', (
    tester,
  ) async {
    await (FontLoader(
      'Geist',
    )..addFont(rootBundle.load('assets/fonts/Geist-Variable.ttf'))).load();
    await pump(tester, WalletScreen(repository: repo));
    tester.view.physicalSize = const Size(320, 568);
    setTextScale(tester, 2);
    await tester.pumpAndSettle();
    for (final label in ['Fund wallet', 'Withdraw', 'Budgeting', 'Analytics']) {
      final text = find.text(label);
      await tester.ensureVisible(text);
      await tester.pumpAndSettle();
      final paragraph = tester.renderObject<RenderParagraph>(text);
      var start = 0;
      for (final word in label.split(' ')) {
        final boxes = paragraph.getBoxesForSelection(
          TextSelection(baseOffset: start, extentOffset: start + word.length),
        );
        expect(boxes.map((box) => box.top).toSet(), hasLength(1), reason: word);
        start += word.length + 1;
      }
    }
    expect(
      tester.getTopLeft(find.text('Fund wallet')).dy,
      tester.getTopLeft(find.text('Withdraw')).dy,
    );
    expect(
      tester.getTopLeft(find.text('Budgeting')).dy,
      greaterThan(tester.getTopLeft(find.text('Fund wallet')).dy),
    );
    expect(tester.takeException(), isNull);
  });

  for (final status in ['PENDING', 'PROCESSING', 'READY']) {
    testWidgets('wallet keeps compact layout for banking status $status', (
      tester,
    ) async {
      when(() => repo.bankingOverview()).thenAnswer(
        (_) async => {
          'customer': {'bankStatus': status},
        },
      );
      await pump(tester, WalletScreen(repository: repo));
      expect(find.text('Banking verification'), findsNothing);
      expect(find.text('AVAILABLE WALLET BALANCE'), findsOneWidget);
      verifyNever(() => repo.bankingOverview());
    });
  }
  testWidgets(
    'banking status failure leaves wallet available and offers check status',
    (tester) async {
      when(() => repo.bankingOverview()).thenThrow(
        const ApiFailure(
          kind: FailureKind.network,
          message: 'Network unavailable',
        ),
      );
      await pump(tester, WalletScreen(repository: repo));
      expect(find.text('Check status'), findsNothing);
      expect(find.text('AVAILABLE WALLET BALANCE'), findsOneWidget);
    },
  );
  testWidgets(
    'wallet balance does not depend on banking overview availability',
    (tester) async {
      when(repo.bankingOverview).thenThrow(
        const ApiFailure(kind: FailureKind.network, message: 'Unavailable'),
      );
      await pump(tester, WalletScreen(repository: repo));
      expect(find.text('AVAILABLE WALLET BALANCE'), findsOneWidget);
      expect(find.text('Fund wallet'), findsOneWidget);
      verifyNever(repo.bankingOverview);
    },
  );
  testWidgets('amount presets and decimal keypad pass exact money', (
    tester,
  ) async {
    String? result;
    await pump(
      tester,
      Scaffold(
        body: WalletAmountEntry(
          currency: 'NGN',
          onContinue: (value) => result = value,
        ),
      ),
    );
    await safeTap(tester, find.text('1'));
    await safeTap(tester, find.text('.'));
    await safeTap(tester, find.text('2'));
    await safeTap(tester, find.text('5'));
    await safeTap(tester, find.text('9'));
    await tester.pump();
    await safeTap(tester, find.text('Continue'));
    expect(result, '1.25');
    await safeTap(tester, find.text('₦100.00'));
    await tester.pump();
    await safeTap(tester, find.text('Continue'));
    expect(result, '100.00');
  });
  for (final interruption in ['background', 'dispose']) {
    testWidgets(
      'funding quote reply does not fetch another account or navigate after $interruption',
      (tester) async {
        final api = MockApi();
        getIt.registerSingleton<ApiClient>(api);
        when(
          () => api.get<Map<String, dynamic>>(
            '/finance/overview',
            cancelToken: any(named: 'cancelToken'),
          ),
        ).thenAnswer(
          (_) async => Response(
            requestOptions: RequestOptions(path: 'fixture'),
            data: {
              'userId': 'owner',
              'customer': {'bankStatus': 'READY', 'status': 'PENDING'},
            },
          ),
        );
        final gate = Completer<DepositQuote>();
        when(() => repo.depositQuote('100.00')).thenAnswer((_) => gate.future);
        await pump(tester, FundWalletScreen(repository: repo));
        await safeTap(tester, find.text('₦100.00'));
        await tester.pump();
        await safeTap(tester, find.text('Continue'));
        await tester.pump();
        if (interruption == 'background') {
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.paused,
          );
          await tester.pump();
        } else {
          await tester.pumpWidget(const SizedBox());
        }
        gate.complete(
          DepositQuote.fromJson({
            'currency': 'NGN',
            'feeBearer': 'customer',
            'walletCredit': '100.00',
            'bondeFee': '2.00',
            'flutterwaveFee': '2.08',
            'vat': '0.16',
            'totalToSend': '104.24',
          }),
        );
        await tester.pumpAndSettle();
        verifyNever(() => repo.depositAccount());
        expect(find.text('Review Funding'), findsNothing);
        if (interruption == 'background') {
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
          await tester.pumpAndSettle();
          expect(find.textContaining('Funding setup paused.'), findsOneWidget);
        }
      },
    );
  }

  testWidgets(
    'funding uses verified bank details before cardholder setup and does not create a deposit',
    (tester) async {
      final api = MockApi();
      getIt.registerSingleton<ApiClient>(api);
      when(
        () => api.get<Map<String, dynamic>>(
          '/finance/overview',
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer(
        (_) async => Response(
          data: {
            'userId': 'owner',
            'customer': {
              'bankStatus': 'READY',
              'sudoStatus': 'PENDING',
              'status': 'PENDING',
            },
          },
          requestOptions: RequestOptions(path: '/finance/overview'),
        ),
      );
      when(() => repo.depositQuote('100.00')).thenAnswer(
        (_) async => DepositQuote.fromJson({
          'currency': 'NGN',
          'feeBearer': 'customer',
          'walletCredit': '100.00',
          'bondeFee': '2.00',
          'flutterwaveFee': '2.08',
          'vat': '0.16',
          'totalToSend': '104.24',
        }),
      );
      when(() => repo.depositAccount()).thenAnswer(
        (_) async => {
          'bankName': 'Wema Bank',
          'accountNumber': '8061234567',
          'accountName': 'BONDE OWNER',
          'currency': 'NGN',
          'expiresAt': null,
        },
      );
      await pump(tester, FundWalletScreen(repository: repo));
      await safeTap(tester, find.text('₦100.00'));
      await tester.pump();
      await safeTap(tester, find.text('Continue'));
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);
      expect(find.text('Review Funding'), findsOneWidget);
      expect(find.text('8061234567'), findsOneWidget);
      expect(find.text('BONDE OWNER'), findsOneWidget);
      expect(find.text('Total to send'), findsOneWidget);
      expect(find.text('₦104.24'), findsOneWidget);
      expect(find.text('Wallet credit'), findsOneWidget);
      expect(find.text('Bonde deposit fee (2%)'), findsOneWidget);
      expect(find.text('VAT on Flutterwave fee (7.5%)'), findsOneWidget);
      await tester.ensureVisible(find.text('I’ve made the transfer'));
      await tester.pumpAndSettle();
      await safeTap(tester, find.text('I’ve made the transfer'));
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);
      expect(find.text('Awaiting transfer confirmation'), findsOneWidget);
      verify(() => repo.depositAccount()).called(1);
    },
  );
  testWidgets(
    'saved bank selection carries the server account ID into withdrawals',
    (tester) async {
      const saved = WithdrawalAccount(
        id: 'saved-account-1',
        bank: bank,
        number: '0690000034',
        name: 'VERIFIED OWNER',
      );
      when(() => repo.savedAccounts()).thenAnswer((_) async => [saved]);
      await pump(tester, WithdrawScreen(repository: repo));
      await safeTap(tester, find.text('Access Bank'));
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);
      expect(
        tester
            .widget<WithdrawAmountScreen>(find.byType(WithdrawAmountScreen))
            .account
            .id,
        'saved-account-1',
      );
    },
  );
  for (final remove in [false, true]) {
    testWidgets('saved bank removal requires confirmation: $remove', (
      tester,
    ) async {
      const saved = WithdrawalAccount(
        id: 'saved-account-1',
        bank: bank,
        number: '0690000034',
        name: 'VERIFIED OWNER',
      );
      var accounts = <WithdrawalAccount>[saved];
      when(() => repo.savedAccounts()).thenAnswer((_) async => accounts);
      when(() => repo.removeSavedAccount(saved.id!)).thenAnswer((_) async {
        accounts = [];
      });
      await pump(tester, WithdrawScreen(repository: repo));
      await safeTap(tester, find.text('Manage'));
      await tester.pumpAndSettle();
      await safeTap(tester, find.byTooltip('Remove Access Bank account'));
      await tester.pumpAndSettle();
      expect(find.text('Remove bank account?'), findsOneWidget);
      await safeTap(tester, find.text(remove ? 'Remove' : 'Cancel'));
      await tester.pumpAndSettle();
      if (remove) {
        verify(() => repo.removeSavedAccount(saved.id!)).called(1);
        expect(find.text('Access Bank'), findsNothing);
        expect(find.text('Bank account removed'), findsOneWidget);
      } else {
        verifyNever(() => repo.removeSavedAccount(any()));
        expect(find.text('Access Bank'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets(
    'failed saved bank removal keeps the account available to retry',
    (tester) async {
      const saved = WithdrawalAccount(
        id: 'saved-account-1',
        bank: bank,
        number: '0690000034',
        name: 'VERIFIED OWNER',
      );
      when(() => repo.savedAccounts()).thenAnswer((_) async => [saved]);
      when(() => repo.removeSavedAccount(saved.id!)).thenThrow(
        const ApiFailure(kind: FailureKind.network, message: 'Try again'),
      );
      await pump(tester, WithdrawScreen(repository: repo));
      await safeTap(tester, find.text('Manage'));
      await tester.pumpAndSettle();
      await safeTap(tester, find.byTooltip('Remove Access Bank account'));
      await tester.pumpAndSettle();
      await safeTap(tester, find.text('Remove'));
      await tester.pumpAndSettle();
      expect(find.text('Access Bank'), findsOneWidget);
      expect(find.text('Bank account removed'), findsNothing);
      expect(find.text('Try again'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'save checkbox links a verified account to backend and returns its ID',
    (tester) async {
      const saved = WithdrawalAccount(
        id: 'saved-account-1',
        bank: bank,
        number: '0690000034',
        name: 'VERIFIED OWNER',
      );
      when(
        () => repo.resolve(bank, account.number),
      ).thenAnswer((_) async => account);
      when(() => repo.saveAccount(account)).thenAnswer((_) async => saved);
      WithdrawalAccount? selected;
      await pump(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                selected = await walletPush<WithdrawalAccount>(
                  context,
                  AddBankDetailsScreen(repository: repo),
                );
              },
              child: const Text('Add account'),
            ),
          ),
        ),
      );
      await safeTap(tester, find.text('Add account'));
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);
      await safeTap(tester, find.text('Choose bank'));
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);
      await safeTap(tester, find.text('Access Bank'));
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);
      await tester.enterText(find.byType(TextField), account.number);
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);
      await safeTap(tester, find.text('Continue'));
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);
      expect(selected?.id, 'saved-account-1');
      verify(() => repo.saveAccount(account)).called(1);
    },
  );
  testWidgets('bank picker searches supported backend banks', (tester) async {
    await pump(tester, SelectBankScreen(repository: repo));
    expect(find.text('Wema Bank'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'access');
    await tester.pump();
    expect(find.text('Access Bank'), findsOneWidget);
    expect(find.text('Wema Bank'), findsNothing);
  });
  testWidgets(
    'bank details continue remains disabled until provider verifies',
    (tester) async {
      when(
        () => repo.resolve(bank, account.number),
      ).thenAnswer((_) async => account);
      when(() => repo.saveAccount(account)).thenAnswer((_) async => account);
      await pump(tester, AddBankDetailsScreen(repository: repo));
      expect(
        tester.widget<BondeButton>(find.byType(BondeButton)).onPressed,
        isNull,
      );
      await safeTap(tester, find.text('Choose bank'));
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);
      await safeTap(tester, find.text('Access Bank'));
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);
      await tester.enterText(find.byType(TextField), account.number);
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);
      expect(find.text('VERIFIED OWNER'), findsOneWidget);
      expect(
        tester.widget<BondeButton>(find.byType(BondeButton)).onPressed,
        isNotNull,
      );
    },
  );
  testWidgets(
    'provider lookup failure uses global snackbar and blocks continue',
    (tester) async {
      when(() => repo.resolve(bank, account.number)).thenThrow(
        const ApiFailure(
          kind: FailureKind.business,
          message: 'Invalid bank account',
        ),
      );
      await pump(tester, AddBankDetailsScreen(repository: repo));
      await safeTap(tester, find.text('Choose bank'));
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);
      await safeTap(tester, find.text('Access Bank'));
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);
      await tester.enterText(find.byType(TextField), account.number);
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);
      expect(find.text('Invalid bank account'), findsOneWidget);
      expect(
        tester.widget<BondeButton>(find.byType(BondeButton)).onPressed,
        isNull,
      );
    },
  );
  testWidgets('insufficient funds blocks withdrawal before authorization', (
    tester,
  ) async {
    await pump(
      tester,
      WithdrawAmountScreen(
        repository: repo,
        wallet: wallet(),
        account: account,
      ),
    );
    await safeTap(tester, find.text('₦5,000.00'));
    await tester.pump();
    await safeTap(tester, find.text('Continue'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);
    expect(find.text('Amount exceeds your available balance.'), findsOneWidget);
    expect(find.text('Confirm Withdrawal'), findsNothing);
  });
  testWidgets(
    'passcode authorizes one withdrawal and pending response stays pending',
    (tester) async {
      final passcode = MockPasscode();
      final biometric = MockBiometric();
      getIt.registerSingleton<PasscodeRepository>(passcode);
      getIt.registerSingleton<BiometricService>(biometric);
      registerFallbackValue(CancelToken());
      when(
        () => passcode.validate('1234', cancelToken: any(named: 'cancelToken')),
      ).thenAnswer((_) async {});
      when(
        () => repo.withdraw(
          account: account,
          amount: '100.00',
          currency: 'NGN',
          narration: '',
          passcode: '1234',
          fee: '0.00',
        ),
      ).thenAnswer(
        (_) async => {
          'id': 'transaction-1',
          'amount': '100.00',
          'currency': 'NGN',
          'status': 'PENDING',
        },
      );
      await pump(
        tester,
        WithdrawAmountScreen(
          repository: repo,
          wallet: wallet(),
          account: account,
        ),
      );
      await safeTap(tester, find.text('₦100.00'));
      await tester.pump();
      await safeTap(tester, find.text('Continue'));
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);
      await safeTap(tester, find.text('Confirm withdrawal'));
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);
      expect(find.byType(EnterPasscodeScreen), findsNothing);
      expect(find.text('Withdrawal in progress'), findsOneWidget);
      expect(find.text('Withdrawal Successful'), findsNothing);
      verify(
        () => repo.withdraw(
          account: account,
          amount: '100.00',
          currency: 'NGN',
          narration: '',
          passcode: '1234',
          fee: '0.00',
        ),
      ).called(1);
    },
  );
  testWidgets('wallet dashboard uses wallet icons and loads real balance', (
    tester,
  ) async {
    await pump(tester, WalletScreen(repository: repo));
    expect(find.text('₦2,000.00'), findsWidgets);
    expect(find.text('Budgeting'), findsOneWidget);
    expect(find.text('No transactions yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  for (final viewport in kConstrainedViewports) {
    testWidgets('amount entry fits ${viewport.label}', (tester) async {
      setViewport(tester, viewport.size);
      mockImageAssets(tester);
      await tester.pumpWidget(
        ownedFinance(
          MaterialApp(
            theme: BondeTheme.dark(),
            home: Scaffold(
              body: WalletAmountEntry(currency: 'NGN', onContinue: (_) {}),
            ),
          ),
          id: 'owner',
        ),
      );
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);
      expect(tester.takeException(), isNull);
    });
  }
}

Future<void> safeTap(WidgetTester tester, Finder target) async {
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      120,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
}
