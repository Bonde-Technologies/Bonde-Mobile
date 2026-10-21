import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/utils/money_formatter.dart';
import 'profile_widgets.dart';

class BillingCardPicker extends StatefulWidget {
  const BillingCardPicker({super.key});
  @override
  State<BillingCardPicker> createState() => _BillingCardPickerState();
}

class _BillingCardPickerState extends State<BillingCardPicker> {
  Map<String, dynamic>? selected;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: MediaQuery.sizeOf(context).height * .6,
    child: ProfilePage(
      title: 'Choose an existing card',
      load: (r) => r.get('/cards?pageSize=100'),
      builder: (context, p, r, refresh) => ProfileGroup(
        children: [
          const ProfileTile(
            'Use an Agent Card you’ve already created for this purchase.',
          ),
          for (final card
              in (p['items'] as List).cast<Map<String, dynamic>>().where(
                (c) => c['status'] == 'ACTIVE',
              ))
            ProfileTile(
              '${card['nickname'] ?? 'Bonde card'}',
              icon: 'card',
              subtitle: '•••• ${card['cardNumberLast4'] ?? ''}',
              trailing: Icon(
                selected?['id'] == card['id']
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                color: selected?['id'] == card['id'] ? Colors.deepOrange : null,
              ),
              onTap: () => setState(() => selected = card),
            ),
          if ((p['items'] as List).isEmpty)
            const ProfileTile('No cards available'),
          Padding(
            padding: EdgeInsets.all(context.dsW(16)),
            child: BondeButton.primary(
              borderRadius: 28,
              onPressed: selected == null
                  ? null
                  : () => Navigator.pop(context, selected),
              label: selected == null
                  ? 'Choose a card'
                  : 'Continue with •••• ${selected!['cardNumberLast4']}',
            ),
          ),
        ],
      ),
    ),
  );
}

class NewBillingCardSheet extends StatelessWidget {
  const NewBillingCardSheet({super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const ProfileCopy('Enter new card', heading: true),
      const ProfileCopy('Enter a new card detail'),
      const ProfileNotice(
        'New-card payments will be available once secure card processing is connected. Your card details cannot be saved or charged yet.',
      ),
      for (final label in [
        'Card number',
        'Expiry date',
        'CVV',
        'Cardholder name',
      ])
        Padding(
          padding: EdgeInsets.only(bottom: context.dsH(16)),
          child: TextField(
            enabled: false,
            decoration: InputDecoration(labelText: label),
          ),
        ),
      const BondeButton.primary(
        borderRadius: 28,
        onPressed: null,
        label: 'Continue',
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
      'cards': await r.get('/cards?pageSize=100'),
    },
    builder: (context, p, r, refresh) {
      final wallet = p['wallet'] as Map<String, dynamic>;
      final cards = ((p['cards'] as Map<String, dynamic>)['items'] as List)
          .cast<Map<String, dynamic>>();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProfileGroup(
            title: 'Wallet',
            children: [
              ProfileTile(
                'Bonde wallet',
                icon: 'ai_credit',
                subtitle: 'Available for subscription and credit purchases',
                value: MoneyFormatter.format(
                  '${wallet['balance']}',
                  prefix: MoneyFormatter.prefixFor('${wallet['currency']}'),
                ),
              ),
            ],
          ),
          const ProfileNotice(
            'Card payments are not available yet. Your card details are never saved through this screen.',
          ),
          ProfileGroup(
            title: 'Your Bonde cards',
            children: [
              if (cards.isEmpty) const ProfileTile('No cards yet'),
              for (final card in cards)
                ProfileTile(
                  '${card['nickname'] ?? 'Bonde card'}',
                  icon: 'card',
                  subtitle:
                      '•••• ${card['cardNumberLast4'] ?? ''} · ${card['status']}',
                  onTap: () => context.push(
                    AppRoutes.cardDetail.withArg(card['id'] as String),
                  ),
                ),
            ],
          ),
          BondeButton.outlined(
            onPressed: () =>
                profileSheet<void>(context, const NewBillingCardSheet()),
            label: 'Add a payment card',
          ),
        ],
      );
    },
  );
}
