import 'package:flutter/material.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'billing_common.dart';
import 'package:bonde/features/profile/presentation/profile_widgets.dart';
export 'package:bonde/features/profile/presentation/payment_method_screens.dart';
export 'plan_screens.dart';
export 'purchase_screen.dart';

class BillingScreen extends StatelessWidget {
  const BillingScreen({super.key});
  @override
  Widget build(BuildContext context) => ProfilePage(
    title: 'Subscription & billing',
    load: loadBilling,
    builder: (context, p, r, refresh) {
      final c = p['credits'] as Map<String, dynamic>;
      final annual = p['billingInterval'] == 'ANNUAL';
      final catalog = p['catalog'] as Map<String, dynamic>;
      final product = catalog[annual ? 'annual' : 'premium'] as Map?;
      final price = product == null
          ? ''
          : '${billingMoney(product['amount'])}/${annual ? 'year' : 'month'}. ';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProfileGroup(
            children: [
              Padding(
                padding: EdgeInsets.all(context.dsW(20)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Image.asset(
                        'assets/icons/profile/renew.png',
                        width: context.dsR(24),
                        height: context.dsR(24),
                        color: Colors.deepOrange,
                      ),
                    ),
                    SizedBox(height: context.dsH(16)),
                    const ProfileCopy('YOUR CURRENT PLAN'),
                    ProfileCopy(
                      p['plan'] == 'PREMIUM' ? 'Bonde Premium' : 'Bonde Free',
                      heading: true,
                    ),
                    ProfileCopy(
                      p['plan'] == 'PREMIUM'
                          ? '${price}Active subscription with AI credits and card allowance.'
                          : 'Basic wallet and cards. ${welcomeCreditsDescription(p)}. No monthly plan charge.',
                    ),
                    ProfileButton.primary(
                      borderRadius: 28,
                      onPressed: () =>
                          profilePush<void>(context, '/app/profile/credits'),
                      label: 'Manage AI credits',
                    ),
                  ],
                ),
              ),
            ],
          ),
          ProfileGroup(
            title: 'Billing details',
            children: [
              ProfileTile(
                p['renewalMethod'] == 'EXTERNAL_MANUAL'
                    ? 'Paid through'
                    : p['cancelAtPeriodEnd'] == true
                    ? 'Benefits end'
                    : 'Next renewal',
                value: p['periodEnd'] == null
                    ? 'No active subscription'
                    : billingDate(p['periodEnd']),
              ),
              ProfileTile(
                'Payment methods',
                icon: 'card',
                subtitle: 'Wallet and secure bank-transfer payments',
                onTap: () =>
                    profilePush<void>(context, '/app/profile/payment-methods'),
              ),
              ProfileTile(
                'Billing email',
                icon: 'email',
                subtitle: '${p['billingEmail']}',
                onTap: () => profilePush<void>(context, '/app/profile/email'),
              ),
            ],
          ),
          ProfileGroup(
            title: 'AI credits',
            children: [
              ProfileTile(
                'Monthly allowance',
                icon: 'plan_credit',
                subtitle:
                    '${creditCount(c['granted'])} credits · ${creditCount(c['used'])} used · ${creditCount(c['plan'])} remaining',
              ),
              ProfileTile(
                'Purchased credits',
                icon: 'file',
                subtitle: '${_count(c['purchased'])} credits',
              ),
              ProfileTile(
                'Welcome credits',
                icon: 'ai_credit',
                value: _count(c['welcome']),
              ),
              ProfileTile(
                'Total available',
                icon: 'file',
                subtitle: '${_count(c['total'])} credits',
              ),
              ProfileTile(
                'Active card allowance',
                icon: 'file',
                subtitle: '${p['activeCardLimit']} active cards',
              ),
            ],
          ),
          ProfileGroup(
            title: 'Actions',
            children: [
              ProfileTile(
                'Buy more credits',
                icon: 'ai_credit',
                subtitle: 'Add purchased credits separately',
                onTap: () =>
                    profilePush<void>(context, '/app/profile/buy-credits'),
              ),
              if (p['renewalRequiresReview'] == true)
                const ProfileNotice(
                  'Your previous Premium offer will not auto-renew. Review the current plan before subscribing again.',
                ),
              if (p['plan'] == 'PREMIUM')
                ProfileTile(
                  p['renewalMethod'] == 'EXTERNAL_MANUAL'
                      ? 'Manual renewal'
                      : p['cancelAtPeriodEnd'] == true
                      ? 'Renewal cancelled'
                      : 'Cancel subscription',
                  icon: 'renew',
                  subtitle: p['renewalMethod'] == 'EXTERNAL_MANUAL'
                      ? 'Your bank-transfer covers this paid period. Start a new checkout to renew.'
                      : 'Stops future renewals. Premium benefits remain until ${billingDate(p['periodEnd'])}.',
                  onTap: p['cancelAtPeriodEnd'] == true
                      ? null
                      : () async {
                          final answer = await profileSheet<bool>(
                            context,
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const ProfileCopy(
                                  'Cancel subscription?',
                                  heading: true,
                                ),
                                ProfileCopy(
                                  'Your benefits will remain active until ${billingDate(p['periodEnd'])}. Your subscription will not renew.',
                                ),
                                ProfileButton.primary(
                                  borderRadius: 28,
                                  onPressed: () => Navigator.pop(context, true),
                                  label: 'Cancel subscription',
                                ),
                                ProfileButton.text(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  label: 'Keep Premium',
                                ),
                              ],
                            ),
                          );
                          if (answer != true) return;
                          try {
                            await r.post('/billing/cancel-subscription');
                            await refresh();
                          } catch (e) {
                            if (context.mounted) {
                              profileMessage(context, profileError(e));
                            }
                          }
                        },
                ),
              if (p['plan'] != 'PREMIUM')
                ProfileTile(
                  'Upgrade your plan',
                  icon: 'renew',
                  onTap: () => profilePush<void>(context, '/app/profile/plan'),
                ),
            ],
          ),
          ProfileGroup(
            title: 'Billing history',
            children: [
              ProfileTile(
                'Billing history',
                icon: 'file',
                subtitle: 'View invoices and renewal records',
                onTap: () =>
                    profilePush<void>(context, '/app/profile/billing-history'),
              ),
            ],
          ),
          const ProfileCopy(
            'Cancellation stops future renewals. Premium benefits remain until the paid period ends, then Free-plan limits apply to new cards. Existing cards are retained. Monthly plan credits expire at the end of their billing period; purchased credits do not expire. Wallet funds and AI credits are separate. Welcome credits are granted once.',
          ),
        ],
      );
    },
  );
}

class CreditsScreen extends StatelessWidget {
  const CreditsScreen({super.key});
  @override
  Widget build(BuildContext context) => ProfilePage(
    title: 'AI Credit',
    load: loadBilling,
    footer: (context, p, r, refresh) => ProfileButton.primary(
      borderRadius: 28,
      onPressed: () => profilePush<void>(context, '/app/profile/buy-credits'),
      label: 'Buy Credits',
    ),
    builder: (context, p, r, refresh) {
      final c = p['credits'] as Map<String, dynamic>;
      final granted = c['granted'] as num;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ProfileCopy('Your AI Credit, at a glance', heading: true),
          const ProfileCopy(
            'Track your allowance, see how you’ve used your credits, and get more when you need them.',
          ),
          ProfileGroup(
            children: [
              Padding(
                padding: EdgeInsets.all(context.dsW(20)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Total available credits',
                      style: TextStyle(
                        fontSize: context.dsSp(12),
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    SizedBox(height: context.dsH(8)),
                    Text(
                      creditCount(c['total']),
                      style: TextStyle(
                        fontSize: context.dsSp(26),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: context.dsH(6)),
                    Row(
                      children: [
                        Icon(
                          Icons.bolt_outlined,
                          size: context.dsR(14),
                          color: const Color(0xFFFF4500),
                        ),
                        SizedBox(width: context.dsW(6)),
                        Expanded(
                          child: Text(
                            'Ready to use with BONDE AI',
                            style: TextStyle(
                              fontSize: context.dsSp(11),
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          ProfileGroup(
            title: 'Credit breakdown',
            uppercaseTitle: false,
            children: [
              ProfileTile(
                'Plan credits',
                icon: 'plan_credit',
                subtitle:
                    '${creditCount(c['granted'])} granted this billing period\n${creditCount(c['used'])} used · ${creditCount(c['plan'])} remaining',
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: context.dsW(16)),
                child: LinearProgressIndicator(
                  value: granted == 0
                      ? 0
                      : ((c['plan'] as num) / granted).clamp(0, 1).toDouble(),
                  minHeight: context.dsH(4),
                ),
              ),
              ProfileTile(
                'Purchased credits',
                icon: 'purchased_credit',
                subtitle:
                    'Credits bought separately\n${(c['purchased'] as num) == 0 ? 'You haven’t purchased AI credits' : '${c['purchased']} credits available'}',
              ),
              ProfileTile(
                'Welcome credits',
                icon: 'ai_credit',
                value: '${c['welcome']}',
              ),
              Padding(
                padding: EdgeInsets.all(context.dsW(16)),
                child: const ProfileCopy(
                  'Plan credits expire at the end of each billing period. Purchased credits do not expire.',
                ),
              ),
            ],
          ),
        ],
      );
    },
  );
}

class CreditPacksScreen extends StatefulWidget {
  const CreditPacksScreen({super.key});
  @override
  State<CreditPacksScreen> createState() => _CreditPacksScreenState();
}

class _CreditPacksScreenState extends State<CreditPacksScreen> {
  String? selected;
  @override
  Widget build(BuildContext context) => ProfilePage(
    title: 'Buy Credit',
    load: (r) => r.get('/billing/catalog'),
    footer: (context, p, r, refresh) => ProfileButton.primary(
      borderRadius: 28,
      onPressed: selected == null
          ? null
          : () => profilePush<void>(context, '/app/profile/purchase/$selected'),
      label: 'Continue',
    ),
    builder: (context, p, r, refresh) {
      final packs = (p['packs'] as List).cast<Map<String, dynamic>>();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ProfileCopy(
            'Choose a credit pack that works for you. Your purchase is separate from your subscription.',
          ),
          for (final pack in packs)
            GestureDetector(
              onTap: () => setState(() => selected = pack['id'] as String),
              child: Container(
                margin: EdgeInsets.only(bottom: context.dsH(16)),
                padding: EdgeInsets.all(context.dsW(20)),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(context.dsR(16)),
                  border: Border.all(
                    color: selected == pack['id']
                        ? Colors.deepOrange
                        : Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            pack == packs.first
                                ? 'Starter pack'
                                : 'Larger pack',
                            style: TextStyle(
                              color: Colors.deepOrange,
                              fontSize: context.dsSp(12),
                            ),
                          ),
                        ),
                        Text(
                          billingMoney(pack['amount']),
                          style: TextStyle(
                            fontSize: context.dsSp(16),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: context.dsH(12)),
                    Text(
                      '${pack['credits']} credits',
                      style: TextStyle(
                        fontSize: context.dsSp(24),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: context.dsH(6)),
                    Text(
                      '${billingMoney((double.parse('${pack['amount']}') / (pack['credits'] as num)).toStringAsFixed(2))} per credit',
                      style: TextStyle(fontSize: context.dsSp(11)),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}

class BillingHistoryScreen extends StatelessWidget {
  const BillingHistoryScreen({super.key});
  @override
  Widget build(BuildContext context) => ProfilePage(
    title: 'Billing history',
    load: (r) async => {'orders': await r.list('/billing/history')},
    builder: (context, p, r, refresh) => ProfileGroup(
      children: [
        if (((p['orders'] as List).cast<Map<String, dynamic>>()).isEmpty)
          const ProfileTile(
            'No billing activity yet',
            subtitle:
                'Your purchases and subscription payments will appear here.',
          ),
        for (final o in (p['orders'] as List).cast<Map<String, dynamic>>())
          ProfileTile(
            o['kind'] == 'PREMIUM' ? 'BONDE Premium' : 'AI credits',
            icon: o['kind'] == 'PREMIUM' ? 'renew' : 'ai_credit',
            subtitle: '${billingDate(o['createdAt'])} · ${o['status']}',
            value: billingMoney(o['amount']),
            onTap: o['transactionId'] == null
                ? o['status'] == 'PENDING'
                      ? () async {
                          final cancel = await profileSheet<bool>(
                            context,
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const ProfileCopy(
                                  'Pending purchase',
                                  heading: true,
                                ),
                                const ProfileCopy(
                                  'No confirmed payment has been recorded for this order.',
                                ),
                                ProfileButton.primary(
                                  borderRadius: 28,
                                  onPressed: () => Navigator.pop(context, true),
                                  label: 'Cancel pending purchase',
                                ),
                              ],
                            ),
                          );
                          if (cancel != true) return;
                          try {
                            await r.post('/billing/orders/${o['id']}/cancel');
                            await refresh();
                          } catch (e) {
                            if (context.mounted) {
                              profileMessage(context, profileError(e));
                            }
                          }
                        }
                      : null
                : () => profilePush(
                    context,
                    AppRoutes.transactionDetail.withArg(
                      o['transactionId'] as String,
                    ),
                  ),
          ),
      ],
    ),
  );
}

String _count(dynamic value) => creditCount(value);
