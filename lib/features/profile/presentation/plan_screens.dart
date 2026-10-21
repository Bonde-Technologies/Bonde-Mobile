import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'billing_common.dart';
import 'profile_widgets.dart';
import 'support_screens.dart';

class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key});
  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  bool annual = false;
  @override
  Widget build(BuildContext context) => ProfilePage(
    title: 'Your plan',
    load: loadBilling,
    builder: (context, p, r, refresh) {
      final premium =
          (p['catalog'] as Map<String, dynamic>)['premium']
              as Map<String, dynamic>;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ProfileCopy('Choose a plan that works for you', heading: true),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Monthly')),
              ButtonSegment(value: true, label: Text('Annual')),
            ],
            selected: {annual},
            onSelectionChanged: (s) => setState(() => annual = s.first),
          ),
          SizedBox(height: context.dsH(20)),
          if (annual)
            const ProfileNotice(
              'Annual billing is not available yet. You can choose the monthly plan.',
            ),
          ProfileGroup(
            children: [
              const ProfileTile('Free', value: '₦0 / month'),
              for (final text in [
                'Wallet access and transaction history',
                'Basic budgeting tools',
                '1 Standard card + 2 rule-based cards',
                '100 one-time welcome AI credits',
                'Buy more AI credits without upgrading',
                '2% deposit fee',
              ])
                ProfileTile(text),
              ProfileTile(
                p['plan'] == 'FREE'
                    ? 'Your current plan'
                    : 'Available when your paid period ends',
                icon: 'renew',
              ),
            ],
          ),
          ProfileGroup(
            children: [
              ProfileTile(
                'Bonde Premium',
                icon: 'renew',
                value: '${billingMoney(premium['amount'])} / month',
              ),
              ProfileTile(
                '${premium['credits']} AI credits every monthly billing period',
              ),
              const ProfileTile('Up to 15 active cards'),
              const ProfileTile('Advanced budgeting & spending trends'),
              const ProfileTile('Expanded AI-assisted workflows'),
              const ProfileTile('2% deposit fee'),
              Padding(
                padding: EdgeInsets.all(context.dsW(16)),
                child: BondeButton.primary(
                  borderRadius: 28,
                  onPressed: annual || p['plan'] == 'PREMIUM'
                      ? null
                      : () => context.push('/app/profile/upgrade'),
                  label: p['plan'] == 'PREMIUM'
                      ? 'Current plan'
                      : 'Upgrade to Premium',
                ),
              ),
            ],
          ),
          ProfileGroup(
            title: 'AI credits',
            children: [
              ProfileTile(
                'Need more AI credits?',
                icon: 'ai_credit',
                subtitle: 'Buy a one-time pack, with or without Premium.',
                onTap: () => context.push('/app/profile/buy-credits'),
              ),
            ],
          ),
          const ProfileCopy(
            'Cancel before your next billing date to stop renewal. Paid benefits remain available until the end of your current period.',
          ),
        ],
      );
    },
  );
}

class UpgradeScreen extends StatefulWidget {
  const UpgradeScreen({super.key});
  @override
  State<UpgradeScreen> createState() => _UpgradeScreenState();
}

class _UpgradeScreenState extends State<UpgradeScreen> {
  bool consent = false;
  @override
  Widget build(BuildContext context) => ProfilePage(
    title: 'Review upgrade',
    load: loadBilling,
    builder: (context, p, r, refresh) {
      final premium = Map<String, dynamic>.from(
        (p['catalog'] as Map<String, dynamic>)['premium']
            as Map<String, dynamic>,
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ProfileNotice(
            'BONDE Premium · Monthly\nYour current plan won’t change until payment is confirmed.',
          ),
          ProfileGroup(
            title: 'Premium benefits',
            children: [
              ProfileTile(
                'AI credits',
                subtitle:
                    '${premium['credits']} AI credits each monthly billing period',
              ),
              const ProfileTile(
                'Active cards',
                subtitle: 'Up to 15 active cards',
              ),
              const ProfileTile(
                'Budget & trends',
                subtitle: 'Advanced budgeting and spending trends',
              ),
              const ProfileTile(
                'AI-assisted workflows',
                subtitle:
                    'Expanded supported purchase and automation workflows',
              ),
            ],
          ),
          ProfileGroup(
            title: 'Order summary',
            children: [
              ProfileTile(
                'Monthly price',
                value: '${billingMoney(premium['amount'])}/month',
              ),
            ],
          ),
          ProfileCopy(
            'Your first charge is ${billingMoney(premium['amount'])}. Premium renews monthly on your billing date until you cancel. Cancel in Subscription & billing before renewal to stop future charges.',
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: consent,
            onChanged: (v) => setState(() => consent = v ?? false),
            title: Text(
              'I agree to recurring monthly billing and the subscription terms.',
              style: TextStyle(fontSize: context.dsSp(12)),
            ),
          ),
          BondeButton.text(
            onPressed: () => openProfileLegal(
              context,
              ((p['catalog'] as Map<String, dynamic>)['legal']
                      as Map<String, dynamic>)['subscription']
                  as String?,
            ),
            label: 'Review subscription terms',
          ),
          BondeButton.primary(
            borderRadius: 28,
            onPressed: consent
                ? () => context.push(
                    '/app/profile/purchase/${premium['id']}?consent=true',
                  )
                : null,
            label: 'Upgrade to Premium',
          ),
          SizedBox(height: context.dsH(12)),
          const ProfileCopy(
            'No charge yet. Confirm your payment on the next step.',
          ),
        ],
      );
    },
  );
}
