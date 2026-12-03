import 'package:flutter/material.dart';
import '../../../core/utils/money_formatter.dart';
import 'profile_widgets.dart';

class BankTransferPaymentSheet extends StatelessWidget {
  const BankTransferPaymentSheet({super.key});
  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ProfileCopy('Bank-transfer payments', heading: true),
      ProfileCopy(
        'Choose Safe Haven bank transfer when purchasing credits or Premium. Transfer to the account displayed by Safe Haven. Your purchase activates only after the payment is verified.',
      ),
      ProfileCopy(
        'Bank-transfer payments cover one purchase or subscription period. Renew in the app when the paid period ends.',
      ),
    ],
  );
}

class BillingPaymentMethodsScreen extends StatelessWidget {
  const BillingPaymentMethodsScreen({super.key});
  @override
  Widget build(BuildContext context) => ProfilePage(
    title: 'Payment methods',
    load: (r) async => {
      'wallet': await r.get('/wallet'),
      'catalog': await r.get('/billing/catalog'),
    },
    builder: (context, p, r, refresh) {
      final wallet = p['wallet'] as Map<String, dynamic>;
      final methods =
          (p['catalog'] as Map<String, dynamic>)['methods']
              as Map<String, dynamic>;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProfileGroup(
            title: 'Wallet',
            children: [
              ProfileTile(
                'Bonde wallet',
                icon: 'ai_credit',
                subtitle: methods['wallet'] == true
                    ? 'Available for subscription and credit purchases'
                    : 'Wallet payments are currently unavailable',
                value: MoneyFormatter.format(
                  '${wallet['balance']}',
                  prefix: MoneyFormatter.prefixFor('${wallet['currency']}'),
                ),
              ),
            ],
          ),
          ProfileGroup(
            title: 'Bank transfer',
            children: [
              ProfileTile(
                'Safe Haven bank transfer',
                icon: 'renew',
                subtitle: methods['bankTransfer'] == true
                    ? 'Pay from your bank for Premium or AI credits'
                    : 'Bank-transfer checkout is currently unavailable',
                onTap: () => profileSheet<void>(
                  context,
                  const BankTransferPaymentSheet(),
                ),
              ),
            ],
          ),
          const ProfileNotice(
            'Wallet subscriptions can renew automatically. Bank-transfer purchases cover one paid term and require manual renewal.',
          ),
        ],
      );
    },
  );
}
