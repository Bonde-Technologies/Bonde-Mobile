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
      'bankingProvider': 'paystack',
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
    expect(resource, 'identity/bank/paystack');
    submitted = body;
    return {'processing': true};
  }
}

void main() {
  test('Paystack checkout accepts only the exact HTTPS checkout host', () {
    expect(
      paystackCheckoutUrl({
        'authorizationUrl': 'https://checkout.paystack.com/abc',
      }).host,
      'checkout.paystack.com',
    );
    for (final url in [
      'http://checkout.paystack.com/abc',
      'https://checkout.paystack.com.evil.test/abc',
      'https://user@checkout.paystack.com/abc',
      'https://checkout.paystack.com:8443/abc',
      'https://evil.test/abc',
      'javascript:alert(1)',
      'https://checkout.paystack.com/',
    ]) {
      expect(
        () => paystackCheckoutUrl({'authorizationUrl': url}),
        throwsFormatException,
      );
    }
  });
  test(
    'withdrawal quotes include the amount band and stamp duty without floating point',
    () async {
      final api = MockApi();
      when(() => api.get<Map<String, dynamic>>('/finance/overview')).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(),
          data: {
            'userId': 'test',
            'capabilities': {'withdrawalFeeMode': 'PAYSTACK_BANDS'},
          },
        ),
      );
      final repository = WalletRepository(api);
      for (final (amount, expected) in [
        ('5000.00', '10.00'),
        ('5000.01', '25.00'),
        ('9999.99', '25.00'),
        ('10000.00', '75.00'),
        ('50000.00', '75.00'),
        ('50000.01', '100.00'),
      ]) {
        expect(await repository.withdrawalFee(amount: amount), expected);
      }
    },
  );
  testWidgets(
    'Paystack setup collects a linked bank and consent without an OTP',
    (tester) async {
      final repo = BankRepository(MockApi());
      await tester.pumpWidget(
        MaterialApp(home: FinanceSetupScreen(repository: repo)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Complete banking verification'));
      await tester.pumpAndSettle();
      expect(find.text('Your existing bank'), findsOneWidget);
      expect(find.text('NIN'), findsNothing);
      expect(find.textContaining('verification code'), findsNothing);
      expect(find.textContaining('I consent to Paystack'), findsOneWidget);
      expect(repo.submitted, isNull);
    },
  );
}
