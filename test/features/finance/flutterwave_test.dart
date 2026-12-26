import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/features/finance/finance_repository.dart';
import 'package:bonde/features/finance/finance_setup_screen.dart';
import 'package:bonde/features/profile/presentation/hosted_checkout_screen.dart';
import 'package:bonde/features/wallet/data/wallet_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/finance_owner_fixture.dart';

class MockApi extends Mock implements ApiClient {}

class BankRepository extends FinanceRepository {
  BankRepository(super.api);
  Map<String, dynamic>? submitted;
  String status = 'PENDING';
  bool completeOnRefresh = false;
  bool reject = false;
  int reconciles = 0;
  int starts = 0;
  static const consentUrl =
      'https://nibss-bvn-consent-management.myflutterwave.com/cms/test';
  @override
  Future<Map<String, dynamic>> bankConsent() async => {
    'processing': true,
    'consentUrl': consentUrl,
  };
  @override
  Future<Map<String, dynamic>> overview() async => {
    'userId': 'test',
    'capabilities': {
      'bankingProvider': 'flutterwave',
      'bankingConfigured': true,
      'configured': false,
    },
    'customer': {'bankStatus': status},
  };
  @override
  Future<List<Map<String, dynamic>>> list(String resource) async =>
      resource == 'banks'
      ? [
          {'name': 'Test Bank', 'code': '044'},
        ]
      : [];
  @override
  Future<Map<String, dynamic>?> pending() async => null;
  @override
  Future<Map<String, dynamic>> profile() async => {
    'id': 'test',
    'emailVerified': true,
    'phone': '+2348000000001',
  };
  @override
  Future<Map<String, dynamic>> post(
    String resource,
    Map<String, dynamic> body,
  ) async {
    if (resource == 'identity/reconcile') {
      reconciles++;
      if (completeOnRefresh) status = 'READY';
      return {'reconciled': completeOnRefresh};
    }
    expect(resource, 'identity/bank/flutterwave');
    starts++;
    if (reject) {
      throw const ApiFailure(
        kind: FailureKind.server,
        message: 'Flutterwave could not accept BVN verification.',
      );
    }
    submitted = body;
    status = 'PROCESSING';
    return {'processing': true, 'consentUrl': consentUrl};
  }
}

Future<void> selectIdentityDob(WidgetTester tester) async {
  final field = find.byKey(const ValueKey('identity-dob'));
  await tester.ensureVisible(field);
  await tester.tap(field);
  await tester.pumpAndSettle();
  expect(find.byType(DatePickerDialog), findsOneWidget);
  await tester.scrollUntilVisible(
    find.text('1990'),
    -300,
    scrollable: find.descendant(
      of: find.byType(YearPicker),
      matching: find.byType(Scrollable),
    ),
  );
  await tester.tap(find.text('1990'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('1').last);
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

Future<void> submitIdentity(WidgetTester tester) async {
  await tester.tap(find.text('Complete banking verification'));
  await tester.pumpAndSettle();
  for (final entry in {
    'firstName': 'Nibby',
    'lastName': 'Certifier',
    'identityNumber': '22222223883',
    'line1': 'Fixture Street',
    'city': 'Lagos',
    'state': 'Lagos',
    'postalCode': '100001',
  }.entries) {
    final field = find.byKey(ValueKey('identity-${entry.key}'));
    await tester.ensureVisible(field);
    await tester.enterText(field, entry.value);
  }
  tester.testTextInput.hide();
  await tester.pumpAndSettle();
  await selectIdentityDob(tester);
  final consent = find.byType(CheckboxListTile);
  await tester.ensureVisible(consent);
  await tester.tap(consent);
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Continue verification'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Continue verification'));
  await tester.pumpAndSettle();
}

void main() {
  test(
    'consent destinations reject credentials, ports and unrelated hosts',
    () {
      expect(flutterwaveConsentUri(BankRepository.consentUrl).scheme, 'https');
      for (final url in [
        'http://myflutterwave.com/a',
        'https://myflutterwave.com.evil.test/a',
        'https://user@myflutterwave.com/a',
        'https://myflutterwave.com:8443/a',
        'javascript:alert(1)',
      ]) {
        expect(() => flutterwaveConsentUri(url), throwsFormatException);
      }
    },
  );
  testWidgets(
    'filled form launches consent and resume reconciles the existing request',
    (tester) async {
      final repo = BankRepository(MockApi());
      final opened = <Uri>[];
      await tester.pumpWidget(
        ownedFinance(
          MaterialApp(
            home: FinanceSetupScreen(
              repository: repo,
              openConsent: (uri) async {
                opened.add(uri);
                return true;
              },
            ),
          ),
          id: 'test',
        ),
      );
      await tester.pumpAndSettle();
      await submitIdentity(tester);
      expect(repo.submitted?['consent'], true);
      expect(repo.submitted?['dob'], matches(r'^1990-\d{2}-01$'));
      expect(opened, isEmpty);
      await tester.tap(find.text('Continue Flutterwave consent'));
      await tester.pumpAndSettle();
      expect(opened.single.toString(), BankRepository.consentUrl);
      expect(find.text('Verification processing'), findsOneWidget);
      expect(find.text('Continue Flutterwave consent'), findsOneWidget);
      repo.completeOnRefresh = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(
        find.text('Bank account verified'),
        findsOneWidget,
        reason:
            'reconciles=${repo.reconciles} status=${repo.status} visible=${tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).toList()}',
      );
      expect(find.text('Continue Flutterwave consent'), findsNothing);
      expect(repo.starts, 1);
      expect(repo.reconciles, 1);
    },
  );
  testWidgets(
    'returning while the consent launcher is finishing still refreshes',
    (tester) async {
      final repo = BankRepository(MockApi());
      await tester.pumpWidget(
        ownedFinance(
          MaterialApp(
            home: FinanceSetupScreen(
              repository: repo,
              openConsent: (_) async {
                repo.completeOnRefresh = true;
                tester.binding.handleAppLifecycleStateChanged(
                  AppLifecycleState.inactive,
                );
                tester.binding.handleAppLifecycleStateChanged(
                  AppLifecycleState.resumed,
                );
                return true;
              },
            ),
          ),
          id: 'test',
        ),
      );
      await tester.pumpAndSettle();
      await submitIdentity(tester);
      await tester.tap(find.text('Continue Flutterwave consent'));
      await tester.pumpAndSettle();
      expect(find.text('Bank account verified'), findsOneWidget);
      expect(repo.starts, 1);
      expect(repo.reconciles, 1);
    },
  );
  testWidgets(
    'provider rejection stays visible after the form closes and permits retry',
    (tester) async {
      final repo = BankRepository(MockApi())..reject = true;
      await tester.pumpWidget(
        ownedFinance(
          MaterialApp(home: FinanceSetupScreen(repository: repo)),
          id: 'test',
        ),
      );
      await tester.pumpAndSettle();
      await submitIdentity(tester);
      expect(
        find.text(
          'We could not confirm submission. Refresh status before trying again.',
        ),
        findsOneWidget,
      );
      expect(find.text('Check status'), findsOneWidget);
      expect(repo.status, 'PENDING');
      await tester.ensureVisible(find.text('Refresh status'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Refresh status'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Complete banking verification'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Complete banking verification'));
      await tester.pumpAndSettle();
      expect(find.text('Identity & bank setup'), findsOneWidget);
      expect(
        tester
            .widget<TextFormField>(
              find.byKey(const ValueKey('identity-firstName')),
            )
            .controller!
            .text,
        'Nibby',
      );
      expect(
        tester
            .widget<TextFormField>(
              find.byKey(const ValueKey('identity-identityNumber')),
            )
            .controller!
            .text,
        '22222223883',
      );
    },
  );
  testWidgets(
    'reopening pending setup restores consent without another initiation',
    (tester) async {
      final repo = BankRepository(MockApi())..status = 'PROCESSING';
      var opened = 0;
      await tester.pumpWidget(
        ownedFinance(
          MaterialApp(
            home: FinanceSetupScreen(
              repository: repo,
              openConsent: (_) async {
                opened++;
                return true;
              },
            ),
          ),
          id: 'test',
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue Flutterwave consent'));
      await tester.pumpAndSettle();
      expect(opened, 1);
      expect(repo.starts, 0);
      expect(repo.reconciles, 0);
    },
  );
  testWidgets('uncertain setup offers refresh and cannot be resubmitted', (
    tester,
  ) async {
    final repo = BankRepository(MockApi())..status = 'REVIEW';
    await tester.pumpWidget(
      ownedFinance(
        MaterialApp(home: FinanceSetupScreen(repository: repo)),
        id: 'test',
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.text('Complete banking verification'),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();
    expect(find.text('Identity & bank setup'), findsNothing);
    expect(repo.starts, 0);
  });
  testWidgets(
    'DOB uses a calendar and incomplete BVN explains the digit count',
    (tester) async {
      final repo = BankRepository(MockApi());
      await tester.pumpWidget(
        ownedFinance(
          MaterialApp(home: FinanceSetupScreen(repository: repo)),
          id: 'test',
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Complete banking verification'));
      await tester.pumpAndSettle();
      final dob = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const ValueKey('identity-dob')),
          matching: find.byType(TextField),
        ),
      );
      expect(dob.readOnly, isTrue);
      await selectIdentityDob(tester);
      final bvn = find.byKey(const ValueKey('identity-identityNumber'));
      await tester.ensureVisible(bvn);
      await tester.enterText(bvn, '12345678');
      await tester.pumpAndSettle();
      expect(
        find.text('Your BVN must contain exactly 11 digits. You entered 8.'),
        findsOneWidget,
      );
      expect(repo.starts, 0);
    },
  );
  test('Flutterwave checkout accepts only the exact HTTPS checkout host', () {
    expect(
      flutterwaveCheckoutUrl({
        'authorizationUrl': 'https://checkout.flutterwave.com/abc',
      }).host,
      'checkout.flutterwave.com',
    );
    for (final url in [
      'http://checkout.flutterwave.com/abc',
      'https://checkout.flutterwave.com.evil.test/abc',
      'https://user@checkout.flutterwave.com/abc',
      'https://checkout.flutterwave.com:8443/abc',
      'https://evil.test/abc',
      'javascript:alert(1)',
      'https://checkout.flutterwave.com/',
    ]) {
      expect(
        () => flutterwaveCheckoutUrl({'authorizationUrl': url}),
        throwsFormatException,
      );
    }
  });
  test('Flutterwave sandbox checkout host requires explicit test mode', () {
    const sandbox =
        'https://checkout-v2.dev-flutterwave.com/v3/hosted/pay/test';
    expect(
      flutterwaveCheckoutUrl({
        'authorizationUrl': sandbox,
        'environment': 'test',
      }).host,
      'checkout-v2.dev-flutterwave.com',
    );
    for (final mode in [null, 'live']) {
      expect(
        () => flutterwaveCheckoutUrl({
          'authorizationUrl': sandbox,
          'environment': mode,
        }),
        throwsFormatException,
      );
    }
    expect(
      () => flutterwaveCheckoutUrl({
        'authorizationUrl':
            'https://checkout-v2.dev-flutterwave.com.evil.test/pay',
        'environment': 'test',
      }),
      throwsFormatException,
    );
  });
  test('withdrawal fees use the server provider quote', () async {
    final api = MockApi();
    when(
      () => api.get<Map<String, dynamic>>(
        '/finance/withdrawal-fee',
        queryParameters: {'amount': '5000.00'},
      ),
    ).thenAnswer(
      (_) async =>
          Response(requestOptions: RequestOptions(), data: {'fee': '10.75'}),
    );
    expect(
      await WalletRepository(api).withdrawalFee(amount: '5000.00'),
      '10.75',
    );
  });
  testWidgets('Flutterwave setup explains hosted BVN consent', (tester) async {
    final repo = BankRepository(MockApi());
    await tester.pumpWidget(
      ownedFinance(
        MaterialApp(home: FinanceSetupScreen(repository: repo)),
        id: 'test',
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Complete banking verification'));
    await tester.pumpAndSettle();
    expect(find.text('Your existing bank'), findsNothing);
    expect(find.text('NIN'), findsNothing);
    expect(find.textContaining('verification code'), findsNothing);
    expect(find.textContaining('I consent to Flutterwave'), findsOneWidget);
    expect(repo.submitted, isNull);
  });
}
