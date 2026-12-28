import 'package:flutter/material.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_palette.dart';
import '../../approvals/presentation/approval_action_owner.dart';
import 'billing_common.dart';
import 'payment_method_screens.dart';
import 'profile_widgets.dart';

export 'payment_method_screens.dart';
export 'plan_screens.dart';
export 'purchase_screen.dart';

class BillingScreen extends StatefulWidget {
  const BillingScreen({super.key});
  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  bool cancelling = false;
  String? cancellationError;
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
          if (cancellationError != null) ...[
            BillingFeedback(cancellationError!),
            ProfileButton.text(
              label: 'Check subscription status',
              onPressed: cancelling
                  ? null
                  : () async {
                      setState(() => cancelling = true);
                      try {
                        await r.get('/billing/summary');
                        await refresh();
                        if (mounted) setState(() => cancellationError = null);
                      } catch (_) {
                        if (mounted) {
                          setState(
                            () => cancellationError =
                                'Subscription status is still unavailable. Check again before retrying cancellation.',
                          );
                        }
                      } finally {
                        if (mounted) setState(() => cancelling = false);
                      }
                    },
            ),
          ],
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
                          billingOpen(context, '/app/profile/credits', refresh),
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
                onTap: () => billingOpen(
                  context,
                  '/app/profile/payment-methods',
                  refresh,
                ),
              ),
              ProfileTile(
                'Billing email',
                icon: 'email',
                subtitle: '${p['billingEmail']}',
                onTap: () =>
                    billingOpen(context, '/app/profile/email', refresh),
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
                    billingOpen(context, '/app/profile/buy-credits', refresh),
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
                  onTap:
                      cancelling ||
                          cancellationError != null ||
                          (p['cancelAtPeriodEnd'] == true &&
                              p['renewalMethod'] != 'EXTERNAL_MANUAL')
                      ? null
                      : p['renewalMethod'] == 'EXTERNAL_MANUAL'
                      ? () => profileSheet<void>(
                          context,
                          const BankTransferPaymentSheet(),
                        )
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
                          if (!mounted) return;
                          setState(() => cancelling = true);
                          try {
                            await r.post('/billing/cancel-subscription');
                            await refresh();
                          } catch (e) {
                            if (context.mounted) {
                              setState(
                                () => cancellationError =
                                    'The cancellation result could not be confirmed. Check your subscription status before trying again.',
                              );
                            }
                          } finally {
                            if (mounted) setState(() => cancelling = false);
                          }
                        },
                ),
              if (p['plan'] != 'PREMIUM')
                ProfileTile(
                  'Upgrade your plan',
                  icon: 'renew',
                  onTap: () =>
                      billingOpen(context, '/app/profile/plan', refresh),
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
                onTap: () => billingOpen(
                  context,
                  '/app/profile/billing-history',
                  refresh,
                ),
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
      onPressed: () =>
          billingOpen(context, '/app/profile/buy-credits', refresh),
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
      onPressed:
          selected == null ||
              !(p['packs'] as List).any(
                (pack) => (pack as Map<String, dynamic>)['id'] == selected,
              )
          ? null
          : () => billingOpen(
              context,
              '/app/profile/purchase/$selected',
              refresh,
            ),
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
          if (packs.isEmpty)
            const ProfileNotice(
              'No credit packs are available right now. Pull down to refresh or return to your AI credits.',
            ),
          for (final pack in packs)
            Semantics(
              checked: selected == pack['id'],
              inMutuallyExclusiveGroup: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => setState(() => selected = pack['id'] as String),
                child: Container(
                  constraints: BoxConstraints(
                    minHeight: selected == pack['id'] ? 127 : 147,
                  ),
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFF1B1B1D)
                        : Theme.of(context).colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: selected == pack['id']
                          ? Brand.primary
                          : Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          spacing: 16,
                          runSpacing: 8,
                          alignment: WrapAlignment.spaceBetween,
                          children: [
                            Text(
                              pack == packs.first
                                  ? 'Starter pack'
                                  : 'Larger pack',
                              style: const TextStyle(
                                color: Brand.primary,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              billingMoney(pack['amount']),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: selected == pack['id'] ? 6 : 16),
                      Text(
                        '${pack['credits']} credits',
                        style: const TextStyle(
                          fontSize: 28,
                          height: 1,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: selected == pack['id'] ? 6 : 16),
                      Text(
                        '${billingMoney((double.parse('${pack['amount']}') / (pack['credits'] as num)).toStringAsFixed(2))} per credit',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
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
            onTap: o['transactionId'] != null
                ? () => billingOpen(
                    context,
                    AppRoutes.transactionDetail.withArg(
                      o['transactionId'] as String,
                    ),
                    refresh,
                  )
                : () async {
                    final lease = ApprovalSessionLease(context);
                    await profileNavigate<void>(
                      context,
                      () => Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) => BillingOrderScreen(
                            orderId: o['id'] as String,
                            openingLease: lease,
                          ),
                        ),
                      ),
                    );
                    if (context.mounted) await refresh();
                  },
          ),
      ],
    ),
  );
}

String _count(dynamic value) => creditCount(value);

/// A read-only history extension; payment is never inferred from a return URL.
class BillingOrderScreen extends StatefulWidget {
  const BillingOrderScreen({
    super.key,
    required this.orderId,
    required this.openingLease,
  });
  final String orderId;
  final ApprovalSessionLease openingLease;
  @override
  State<BillingOrderScreen> createState() => _BillingOrderScreenState();
}

class _BillingOrderScreenState extends State<BillingOrderScreen> {
  bool busy = false;
  String? notice;
  Map<String, dynamic> checked(Map<String, dynamic> order) {
    if (order['id'] != widget.orderId) {
      throw const FormatException(
        'This purchase could not be verified. Return to billing history.',
      );
    }
    return order;
  }

  @override
  Widget build(BuildContext context) => ProfilePage(
    title: 'Billing purchase',
    load: (r) async {
      if (!widget.openingLease.active) {
        throw const FormatException(
          'Your session changed. Reopen billing history.',
        );
      }
      return checked(await r.get('/billing/orders/${widget.orderId}'));
    },
    builder: (context, order, r, refresh) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfileGroup(
          children: [
            ProfileTile(
              order['kind'] == 'PREMIUM' ? 'Bonde Premium' : 'AI credits',
              subtitle: 'Purchase status',
              value: '${order['status']}',
            ),
            ProfileTile('Amount', value: billingMoney(order['amount'])),
            ProfileTile('Date', value: billingDate(order['createdAt'])),
            ProfileTile(
              'Payment method',
              value: switch (order['paymentMethod']) {
                'WALLET' => 'Bonde wallet',
                'BANK_TRANSFER' => 'Bank transfer',
                'CARD' => 'Bonde card',
                _ => 'Unavailable',
              },
            ),
          ],
        ),
        if (notice != null) BillingFeedback(notice!),
        const ProfileCopy(
          'A pending purchase is not a confirmed payment. Check its current status before starting another checkout.',
        ),
        ProfileButton.primary(
          label: 'Check current status',
          borderRadius: 28,
          onPressed: busy
              ? null
              : () async {
                  setState(() => busy = true);
                  try {
                    // Read only: provider reconciliation belongs to the purchase flow.
                    final current = checked(
                      await r.get('/billing/orders/${widget.orderId}'),
                    );
                    if (mounted) {
                      setState(
                        () => notice =
                            'Latest recorded status: ${current['status']}.',
                      );
                    }
                    await refresh();
                  } catch (_) {
                    if (mounted) {
                      setState(
                        () => notice =
                            'Status could not be confirmed. Your purchase has been retained. Check again before paying.',
                      );
                    }
                  } finally {
                    if (mounted) setState(() => busy = false);
                  }
                },
        ),
        if (order['transactionId'] is String)
          ProfileButton.text(
            label: 'View receipt',
            onPressed: () => billingOpen(
              context,
              AppRoutes.transactionDetail.withArg(
                order['transactionId'] as String,
              ),
              refresh,
            ),
          ),
        if (order['status'] == 'PENDING')
          ProfileButton.text(
            label: 'Cancel pending purchase',
            onPressed: busy
                ? null
                : () async {
                    final confirmed = await profileSheet<bool>(
                      context,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const ProfileCopy(
                            'Cancel pending purchase?',
                            heading: true,
                          ),
                          const ProfileCopy(
                            'We will check the current status first. A completed payment cannot be cancelled here.',
                          ),
                          ProfileButton.primary(
                            label: 'Cancel purchase',
                            borderRadius: 28,
                            onPressed: () => Navigator.pop(context, true),
                          ),
                          ProfileButton.text(
                            label: 'Keep purchase',
                            onPressed: () => Navigator.pop(context, false),
                          ),
                        ],
                      ),
                    );
                    if (confirmed != true || !mounted) return;
                    setState(() => busy = true);
                    try {
                      var current = checked(
                        await r.get('/billing/orders/${widget.orderId}'),
                      );
                      if (current['status'] == 'PENDING') {
                        current = checked(
                          await r.post(
                            '/billing/orders/${widget.orderId}/cancel',
                          ),
                        );
                      }
                      if (mounted) {
                        setState(
                          () => notice =
                              'Latest recorded status: ${current['status']}.',
                        );
                      }
                      await refresh();
                    } catch (_) {
                      if (mounted) {
                        setState(
                          () => notice =
                              'Cancellation could not be confirmed. Check the current status before retrying.',
                        );
                      }
                    } finally {
                      if (mounted) setState(() => busy = false);
                    }
                  },
          ),
      ],
    ),
  );
}
