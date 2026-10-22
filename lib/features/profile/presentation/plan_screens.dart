import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/bonde_segmented_control.dart';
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
          const ProfileCopy('Your plan', heading: true),
          const ProfileCopy(
            'Compare Free and Premium, upgrade to more cards, advanced budgeting, and recurring AI credits, or stay on Free with one-time credit purchases.',
          ),
          BondeSegmentedTabs(
            options: const [
              BondeSegmentOption('Monthly'),
              BondeSegmentOption('Annual billing'),
            ],
            selectedIndex: annual ? 1 : 0,
            onChanged: (index) => setState(() => annual = index == 1),
            selectedColor: const Color(0xFF321B10),
            selectedTextColor: Colors.white,
            backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
          ),
          SizedBox(height: context.dsH(20)),
          if (annual)
            const ProfileNotice(
              'Annual billing is not available yet. You can choose the monthly plan.',
            ),
          _PlanCard(
            title: 'Free',
            badge: p['plan'] == 'FREE' ? 'Current plan' : null,
            price: '₦0 / month',
            description:
                'Useful for everyday wallet management. No monthly plan renewal charge.',
            benefits: const [
              'Wallet creation, balance and bank-transfer funding',
              'Transaction history and status',
              'View, freeze, unfreeze, and manage existing cards',
              'Basic budgeting',
              '1 active Standard Card plus 2 active rule-based cards',
              'BONDE AI while credits are available',
              '100 AI credits — one-time welcome grant with no monthly renewal',
              'Buy more AI credits without upgrading',
              '2% deposit fee unchanged',
            ],
            label: p['plan'] == 'FREE' ? 'Stay on Free' : 'Manage subscription',
            onPressed: p['plan'] == 'FREE'
                ? null
                : () => context.push('/app/profile/billing'),
          ),
          _PlanCard(
            title: 'Premium',
            badge: p['plan'] == 'PREMIUM' ? 'Current plan' : 'Upgrade',
            price: '${billingMoney(premium['amount'])} / month',
            description:
                'Monthly billing. Your subscription renews until you cancel.',
            accent: true,
            benefits: [
              'Everything in Free',
              'Up to 15 active cards',
              'Advanced budgeting',
              'Spending trends and analytics',
              'Expanded supported AI purchase and automation workflows',
              '${creditCount(premium['credits'])} AI credits per monthly billing period',
              '2% deposit fee unchanged',
            ],
            label: p['plan'] == 'PREMIUM'
                ? 'Current plan'
                : 'Upgrade to Premium',
            onPressed: annual || p['plan'] == 'PREMIUM'
                ? null
                : () => context.push('/app/profile/upgrade'),
          ),
          ProfileGroup(
            children: [
              ProfileTile(
                'AI credits',
                value: 'Buy more',
                onTap: () => context.push('/app/profile/buy-credits'),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: context.dsW(16)),
                child: const ProfileCopy(
                  'Credit purchases are separate from your subscription. Use them for AI workflows without upgrading your plan.',
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: context.dsW(16)),
                child: const ProfileNotice(
                  'Buy more credits when you need them, even on Free. No recurring plan required.',
                  title: 'Standalone access',
                ),
              ),
            ],
          ),
          const ProfileCopy(
            'Cancel a paid plan before its next renewal. Your wallet remains available on Free. Benefits continue until the end of the paid period, subject to final billing policy.',
          ),
        ],
      );
    },
  );
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.title,
    required this.price,
    required this.description,
    required this.benefits,
    required this.label,
    this.badge,
    this.onPressed,
    this.accent = false,
  });
  final String title, price, description, label;
  final String? badge;
  final List<String> benefits;
  final VoidCallback? onPressed;
  final bool accent;
  @override
  Widget build(BuildContext context) => Container(
    margin: EdgeInsets.only(bottom: context.dsH(20)),
    padding: EdgeInsets.symmetric(vertical: context.dsH(18)),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainer,
      borderRadius: BorderRadius.circular(context.dsR(16)),
      border: Border.all(
        color: accent
            ? Colors.deepOrange
            : Theme.of(context).colorScheme.outlineVariant,
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: context.dsW(16)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: context.dsSp(20),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (badge != null)
                    Text(
                      badge!.toUpperCase(),
                      style: TextStyle(
                        fontSize: context.dsSp(11),
                        color: accent
                            ? Colors.deepOrange
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
              SizedBox(height: context.dsH(14)),
              Text(
                price,
                style: TextStyle(
                  fontSize: context.dsSp(26),
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: context.dsH(12)),
              ProfileCopy(description),
              const Divider(),
            ],
          ),
        ),
        for (final benefit in benefits)
          ProfileCheckRow(benefit, accent: accent),
        Padding(
          padding: EdgeInsets.fromLTRB(
            context.dsW(16),
            context.dsH(14),
            context.dsW(16),
            0,
          ),
          child: BondeButton.primary(
            label: label,
            borderRadius: 28,
            onPressed: onPressed,
          ),
        ),
      ],
    ),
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
    footer: (context, p, r, refresh) {
      final premium =
          (p['catalog'] as Map<String, dynamic>)['premium']
              as Map<String, dynamic>;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
    builder: (context, p, r, refresh) {
      final premium = Map<String, dynamic>.from(
        (p['catalog'] as Map<String, dynamic>)['premium']
            as Map<String, dynamic>,
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ProfileNotice(
            'A pending upgrade from Free. Your current plan won’t change until payment is confirmed.',
            title: 'BONDE Premium · Monthly',
            icon: 'renew',
          ),
          ProfileGroup(
            title: 'Premium benefits',
            children: [
              ProfileTile(
                'AI credits',
                subtitle:
                    '${creditCount(premium['credits'])} AI credits each monthly billing period',
              ),
              const ProfileTile(
                'Active cards',
                subtitle: 'Up to 15 active cards',
              ),
              const ProfileTile(
                'Budgeting & trends',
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
                'Proposed monthly price',
                subtitle: 'Pending final pricing',
                value: '${billingMoney(premium['amount'])}/month',
              ),
            ],
          ),
          ProfileCopy(
            'Your first charge is ${billingMoney(premium['amount'])} when you confirm. Premium then renews for ${billingMoney(premium['amount'])} every month on the same billing date until you cancel.',
          ),
          const ProfileCopy(
            'Cancel in Subscription & billing before renewal to stop future charges. Paid benefits continue through the paid period subject to final policy.',
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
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
        ],
      );
    },
  );
}
