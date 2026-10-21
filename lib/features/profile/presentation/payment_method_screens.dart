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
      showHeader: false,
      load: (r) => r.get('/cards?pageSize=100'),
      builder: (context, p, r, refresh) {
        final cards = (p['items'] as List? ?? [])
            .cast<Map<String, dynamic>>()
            .where((card) => card['status'] == 'ACTIVE')
            .toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ProfileCopy('Choose an existing card', heading: true),
            const ProfileCopy(
              'Use an Agent Card you’ve already created for this purchase.',
            ),
            for (final card in cards)
              _BillingCardChoice(
                card: card,
                selected: selected?['id'] == card['id'],
                onTap: () => setState(() => selected = card),
              ),
            if (cards.isEmpty) const ProfileCopy('No cards available'),
            BondeButton.primary(
              borderRadius: 28,
              onPressed: selected == null
                  ? null
                  : () => Navigator.pop(context, selected),
              label: selected == null
                  ? 'Choose a card'
                  : 'Continue with •••• ${selected!['cardNumberLast4']}',
            ),
          ],
        );
      },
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
      const BondeTextFieldDisabled(
        label: 'Card Number',
        icon: Icons.credit_card_outlined,
      ),
      SizedBox(height: context.dsH(16)),
      const Row(
        children: [
          Expanded(
            child: BondeTextFieldDisabled(
              label: 'Expiry Date',
              icon: Icons.calendar_month_outlined,
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: BondeTextFieldDisabled(
              label: 'CVV',
              icon: Icons.lock_outline,
            ),
          ),
        ],
      ),
      SizedBox(height: context.dsH(16)),
      const BondeTextFieldDisabled(label: 'Cardholder Name'),
      const CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        value: false,
        onChanged: null,
        title: Text('Save card for further funding'),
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

class BondeTextFieldDisabled extends StatelessWidget {
  const BondeTextFieldDisabled({super.key, required this.label, this.icon});
  final String label;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: TextStyle(fontSize: context.dsSp(12))),
      SizedBox(height: context.dsH(8)),
      TextField(
        enabled: false,
        decoration: InputDecoration(
          prefixIcon: icon == null ? null : Icon(icon, size: 18),
        ),
      ),
    ],
  );
}

class _BillingCardChoice extends StatelessWidget {
  const _BillingCardChoice({
    required this.card,
    required this.selected,
    required this.onTap,
  });
  final Map<String, dynamic> card;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final limit = double.tryParse('${card['monthlyLimit']}') ?? 0;
    final spent = double.tryParse('${card['totalSpent']}') ?? 0;
    final progress = limit <= 0 ? 0.0 : (spent / limit).clamp(0.0, 1.0);
    final prefix = MoneyFormatter.prefixFor('${card['currency'] ?? 'NGN'}');
    return Container(
      margin: EdgeInsets.only(bottom: context.dsH(12)),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(context.dsR(12)),
        border: Border.all(
          color: selected
              ? Colors.deepOrange
              : Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(context.dsW(12)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: context.dsW(62),
                    height: context.dsW(38),
                    alignment: Alignment.bottomLeft,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.deepOrange,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '•••• ${card['cardNumberLast4']}',
                      style: const TextStyle(fontSize: 9, color: Colors.white),
                    ),
                  ),
                  SizedBox(width: context.dsW(12)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${card['nickname'] ?? 'Bonde card'}',
                          style: TextStyle(
                            fontSize: context.dsSp(14),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          limit > 0
                              ? '${MoneyFormatter.format('$spent', prefix: prefix)} / ${MoneyFormatter.format('$limit', prefix: prefix)}'
                              : '•••• ${card['cardNumberLast4']}',
                          style: TextStyle(fontSize: context.dsSp(12)),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 18),
                ],
              ),
              if (limit > 0) ...[
                SizedBox(height: context.dsH(12)),
                LinearProgressIndicator(value: progress, minHeight: 4),
                SizedBox(height: context.dsH(6)),
                Text(
                  '${(progress * 100).round()}% used',
                  style: TextStyle(fontSize: context.dsSp(11)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
