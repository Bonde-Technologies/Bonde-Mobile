import 'package:flutter/material.dart';
import 'package:bonde/core/widgets/bonde_segmented_control.dart';
import 'billing_common.dart';
import 'package:bonde/features/profile/presentation/profile_widgets.dart';
import 'package:bonde/features/profile/presentation/support_screens.dart';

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
          ((p['catalog'] as Map<String, dynamic>)[annual
                      ? 'annual'
                      : 'premium'] ??
                  (p['catalog'] as Map<String, dynamic>)['premium'])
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
          if (annual &&
              (p['catalog'] as Map<String, dynamic>)['annual'] == null)
            const ProfileNotice('Annual Premium is currently unavailable.'),
          if (annual &&
              (p['catalog'] as Map<String, dynamic>)['annual'] != null)
            ProfileNotice(
              'Annual Premium is billed once per year. ${creditCount(premium['monthlyCredits'])} AI credits are released each month and expire at the end of that month.',
            ),
          _PlanCard(
            title: 'Free',
            badge: p['plan'] == 'FREE' ? 'Current plan' : null,
            price: '₦0 / month',
            description:
                'Useful for everyday wallet management. No monthly plan renewal charge.',
            benefits: [
              'Wallet creation, balance and bank-transfer funding',
              'Transaction history and status',
              'Wallet deposits: 2% Bonde fee, plus applicable provider fees and VAT',
              'View, freeze, unfreeze, and manage existing cards',
              'Basic budgeting',
              '1 active Standard Card plus 2 active rule-based cards',
              'BONDE AI while credits are available',
              '${welcomeCreditsDescription(p)}; no monthly renewal',
              'Buy more AI credits without upgrading',
            ],
            label: p['plan'] == 'FREE' ? 'Stay on Free' : 'Manage subscription',
            onPressed: p['plan'] == 'FREE'
                ? null
                : () => profilePush<void>(context, '/app/profile/billing'),
          ),
          _PlanCard(
            title: 'Premium',
            badge: p['plan'] == 'PREMIUM' ? 'Current plan' : 'Upgrade',
            price:
                annual &&
                    (p['catalog'] as Map<String, dynamic>)['annual'] == null
                ? 'Unavailable'
                : '${billingMoney(premium['amount'])} / ${annual ? 'year' : 'month'}',
            description: annual
                ? 'Annual billing. Wallet subscriptions renew yearly until cancelled.'
                : 'Monthly billing. Wallet subscriptions renew until cancelled.',
            accent: true,
            benefits: [
              'Everything in Free, including the same wallet deposit fees',
              'Up to 15 active cards',
              'Advanced budgeting',
              'Spending trends and analytics',
              'Expanded supported AI purchase and automation workflows',
              annual
                  ? '${creditCount(premium['monthlyCredits'])} AI credits each month'
                  : '${creditCount(premium['credits'])} AI credits per monthly billing period',
            ],
            label: p['plan'] == 'PREMIUM'
                ? 'Current plan'
                : 'Upgrade to Premium',
            onPressed:
                p['plan'] == 'PREMIUM' ||
                    (annual &&
                        (p['catalog'] as Map<String, dynamic>)['annual'] ==
                            null)
                ? null
                : () => profilePush<void>(
                    context,
                    '/app/profile/upgrade?interval=${annual ? 'annual' : 'monthly'}',
                  ),
          ),
          ProfileGroup(
            children: [
              ProfileTile(
                'AI credits',
                value: 'Buy more',
                onTap: () =>
                    profilePush<void>(context, '/app/profile/buy-credits'),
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
          child: ProfileButton.primary(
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
  const UpgradeScreen({super.key, this.annual = false});
  final bool annual;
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
      final product =
          (p['catalog'] as Map<String, dynamic>)[widget.annual
              ? 'annual'
              : 'premium'];
      if (product is! Map<String, dynamic>) return const SizedBox.shrink();
      final premium = product;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProfileButton.primary(
            borderRadius: 28,
            onPressed: consent
                ? () => profilePush<void>(
                    context,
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
      final product =
          (p['catalog'] as Map<String, dynamic>)[widget.annual
              ? 'annual'
              : 'premium'];
      if (product is! Map<String, dynamic>) {
        return const ProfileNotice('This plan is currently unavailable.');
      }
      final premium = Map<String, dynamic>.from(product);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProfileNotice(
            'A pending upgrade from Free. Your current plan won’t change until payment is confirmed.',
            title: 'BONDE Premium · ${widget.annual ? 'Annual' : 'Monthly'}',
            icon: 'renew',
          ),
          ProfileGroup(
            title: 'Premium benefits',
            children: [
              ProfileTile(
                'AI credits',
                subtitle:
                    '${creditCount(widget.annual ? premium['monthlyCredits'] : premium['credits'])} AI credits each month. Unused monthly credits expire at month end.',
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
                widget.annual ? 'Annual price' : 'Monthly price',
                subtitle: 'Charged after confirmation',
                value:
                    '${billingMoney(premium['amount'])}/${widget.annual ? 'year' : 'month'}',
              ),
            ],
          ),
          ProfileCopy(
            'Your first charge is ${billingMoney(premium['amount'])} when you confirm. Premium then renews for ${billingMoney(premium['amount'])} every ${widget.annual ? 'year' : 'month'} until you cancel when paid by wallet. Bank-transfer payments cover one paid period and require a new checkout to renew.',
          ),
          const ProfileCopy(
            'Cancel in Subscription & billing before renewal to stop future charges. Paid benefits continue through the paid period.',
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: consent,
            onChanged: (v) => setState(() => consent = v ?? false),
            title: Text(
              'I accept the ${widget.annual ? 'annual' : 'monthly'} subscription terms and automatic wallet renewal. Bank transfers cover one paid period.',
              style: TextStyle(fontSize: context.dsSp(12)),
            ),
          ),
          ProfileButton.text(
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
