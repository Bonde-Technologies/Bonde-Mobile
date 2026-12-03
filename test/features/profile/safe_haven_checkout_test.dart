import 'package:bonde/features/profile/presentation/hosted_checkout_screen.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> checkout() => {
  'environment': 'sandbox',
  'clientId': 'public-client',
  'referenceCode': 'bonde-billing-11111111-1111-4111-8111-111111111111',
  'currency': 'NGN',
  'amount': 72000,
  'feeBearer': 'account',
  'customer': {
    'firstName': 'Test',
    'lastName': 'Buyer',
    'emailAddress': 'buyer@example.test',
    'phoneNumber': '+2348000000000',
  },
  'settlementAccount': {'bankCode': '999240', 'accountNumber': '0000000000'},
  'redirectUrl': 'https://api.example.test/api/billing/checkout/return',
  'webhookUrl': 'https://api.example.test/api/billing/webhooks/safe-haven',
};
void main() {
  test(
    'checkout escapes customer text and excludes unexpected credentials from HTML',
    () {
      final input = checkout();
      (input['customer'] as Map)['firstName'] =
          '</script><script>alert(1)</script>';
      input['accessToken'] = 'secret-that-must-not-leave-the-app';
      final html = safeHavenCheckoutHtml(input, 'api.example.test');
      expect(
        html,
        contains('https://checkout.safehavenmfb.com/assets/checkout.min.js'),
      );
      expect(html, contains(r'\u003c/script>'));
      expect(html, isNot(contains('</script><script>alert(1)')));
      expect(html, isNot(contains('secret-that-must-not-leave-the-app')));
      expect(html, contains('"amount":72000'));
    },
  );
  test(
    'checkout refuses arbitrary callback destinations and live bank codes in sandbox',
    () {
      for (final change in [
        {'redirectUrl': 'https://attacker.example/api/billing/checkout/return'},
        {
          'webhookUrl':
              'http://api.example.test/api/billing/webhooks/safe-haven',
        },
        {
          'settlementAccount': {
            'bankCode': '090286',
            'accountNumber': '0000000000',
          },
        },
        {'feeBearer': 'customer'},
      ]) {
        expect(
          () => safeHavenCheckoutHtml({
            ...checkout(),
            ...change,
          }, 'api.example.test'),
          throwsFormatException,
        );
      }
    },
  );
}
