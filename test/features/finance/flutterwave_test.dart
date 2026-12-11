import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/features/finance/finance_repository.dart';
import 'package:bonde/features/finance/finance_setup_screen.dart';
import 'package:bonde/features/profile/presentation/hosted_checkout_screen.dart';
import 'package:bonde/features/wallet/data/wallet_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockApi extends Mock implements ApiClient {}

class BankRepository extends FinanceRepository {
  BankRepository(super.api);
  Map<String, dynamic>? submitted;
  @override
  Future<Map<String, dynamic>> overview() async => {
    'userId': 'test',
    'capabilities': {
      'bankingProvider': 'flutterwave',
      'bankingConfigured': true,
      'configured': false,
    },
    'customer': {'bankStatus': submitted == null ? 'PENDING' : 'PROCESSING'},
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
  Future<Map<String, dynamic>> profile() async => {'phone': '+2348000000001'};
  @override
  Future<Map<String, dynamic>> post(
    String resource,
    Map<String, dynamic> body,
  ) async {
    expect(resource, 'identity/bank/flutterwave');
    submitted = body;
    return {'processing': true};
  }
}

void main() {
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
      MaterialApp(home: FinanceSetupScreen(repository: repo)),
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
