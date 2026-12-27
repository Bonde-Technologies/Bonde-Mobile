import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/di/di.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/biometric_approval.dart';
import '../../../core/services/biometric_service.dart';
import '../../../core/widgets/bonde_detail_row.dart';
import '../../approvals/presentation/approval_action_owner.dart';
import '../../wallet/data/wallet_repository.dart';
import 'billing_common.dart';
import 'hosted_checkout_screen.dart';
import 'profile_preferences.dart';
import 'profile_widgets.dart';
import 'security_screens.dart';

String newPurchaseKey() {
  final r = Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 15) | 64;
  b[8] = (b[8] & 63) | 128;
  final s = b.map((n) => n.toRadixString(16).padLeft(2, '0')).join();
  return '${s.substring(0, 8)}-${s.substring(8, 12)}-${s.substring(12, 16)}-${s.substring(16, 20)}-${s.substring(20)}';
}

class PurchaseScreen extends StatelessWidget {
  const PurchaseScreen({
    super.key,
    required this.productId,
    this.consent = false,
  });
  final String productId;
  final bool consent;
  @override
  Widget build(BuildContext context) => _PurchaseContent(
    key: ValueKey((productId, consent)),
    productId: productId,
    consent: consent,
  );
}

class _PurchaseContent extends StatefulWidget {
  const _PurchaseContent({
    super.key,
    required this.productId,
    required this.consent,
  });
  final String productId;
  final bool consent;
  @override
  State<_PurchaseContent> createState() => _PurchaseScreenState();
}

class _PurchaseScreenState extends State<_PurchaseContent> {
  late String keyId;
  @override
  void initState() {
    super.initState();
    final saved =
        ProfilePreferences.instance.value['purchase.${widget.productId}'];
    keyId =
        saved is Map &&
            saved['key'] is String &&
            (saved['key'] as String).isNotEmpty
        ? saved['key'] as String
        : newPurchaseKey();
    if (saved is Map<String, dynamic>) {
      orderId = saved['id'] is String ? saved['id'] as String : null;
      method = ['WALLET', 'BANK_TRANSFER', 'CARD'].contains(saved['method'])
          ? saved['method'] as String
          : null;
    }
  }

  Future<void> remember() => profileLocal('purchase.${widget.productId}', {
    'key': keyId,
    'id': orderId,
    'method': method,
  });

  Map<String, dynamic> checkedOrder(Map<String, dynamic> record) {
    if (record['productId'] != widget.productId ||
        record['id'] is! String ||
        (record['id'] as String).trim().isEmpty ||
        (orderId != null && record['id'] != orderId)) {
      throw const FormatException(
        'This purchase could not be verified. Reopen billing to check its status.',
      );
    }
    return record;
  }

  String? method, cardId, orderId;
  Map<String, dynamic>? order;
  bool busy = false, payIntent = false;
  String? recovery;

  @override
  Widget build(BuildContext context) => ProfilePage(
    title: 'Review Purchase',
    titleBuilder: (_) => order?['status'] == 'SUCCESS'
        ? 'Purchase successful'
        : order?['status'] == 'FAIL'
        ? 'Purchase failed'
        : 'Review Purchase',
    load: (r) async {
      final data = await loadBilling(r);
      if (orderId != null) {
        order = checkedOrder(await r.get('/billing/orders/$orderId'));
      }
      return data;
    },
    builder: (context, p, r, refresh) {
      final catalog = p['catalog'] as Map<String, dynamic>;
      final products = <Map<String, dynamic>>[
        catalog['premium'] as Map<String, dynamic>,
        if (catalog['annual'] is Map) catalog['annual'] as Map<String, dynamic>,
        ...(catalog['packs'] as List).cast<Map<String, dynamic>>(),
      ];
      final matches = products
          .where((product) => product['id'] == widget.productId)
          .toList();
      if (matches.isEmpty) {
        return const ProfileNotice(
          'This product is no longer available. Choose a current plan or credit pack.',
        );
      }
      final product = matches.first;
      final premium = widget.productId.startsWith('premium-');
      final pricing = method == 'BANK_TRANSFER'
          ? (order != null
                    ? order!['checkoutPricing']
                    : product['bankTransferQuote'])
                as Map?
          : null;
      final amount = billingMoney(
        pricing?['totalToSend'] ?? order?['amount'] ?? product['amount'],
      );
      final c = p['credits'] as Map<String, dynamic>;
      final methods = catalog['methods'] as Map<String, dynamic>;
      Future<void> changeMethod() async {
        if (busy || payIntent) return;
        setState(() => busy = true);
        try {
          if (orderId != null) {
            final current = checkedOrder(
              await r.get('/billing/orders/$orderId'),
            );
            if (current['status'] == 'SUCCESS') {
              if (mounted) setState(() => order = current);
              await refresh();
              return;
            }
            if (current['status'] == 'PENDING') {
              final cancelled = checkedOrder(
                await r.post('/billing/orders/$orderId/cancel', {}),
              );
              if (cancelled['status'] != 'CANCELLED') {
                if (mounted) setState(() => order = cancelled);
                await refresh();
                return;
              }
            }
          }
          if (!mounted) return;
          setState(() {
            order = null;
            orderId = null;
            keyId = newPurchaseKey();
            recovery = null;
            method = null;
            cardId = null;
          });
          await remember();
        } catch (error) {
          if (mounted) {
            setState(
              () => recovery =
                  'The purchase could not be confirmed. Check its status before changing payment methods.',
            );
          }
        } finally {
          if (mounted) setState(() => busy = false);
        }
      }

      Future<void> pay() async {
        if (busy ||
            payIntent ||
            (recovery != null && orderId != null) ||
            catalog['billingEnabled'] != true ||
            !((method == 'WALLET' && methods['wallet'] == true) ||
                (method == 'BANK_TRANSFER' &&
                    methods['bankTransfer'] == true))) {
          return;
        }
        setState(() {
          busy = true;
          payIntent = true;
        });
        try {
          final currentCatalog = await r.get('/billing/catalog');
          final currentMethods = currentCatalog['methods'] as Map? ?? {};
          if (currentCatalog['billingEnabled'] != true ||
              (method == 'WALLET' && currentMethods['wallet'] != true) ||
              (method == 'BANK_TRANSFER' &&
                  currentMethods['bankTransfer'] != true)) {
            await refresh();
            if (context.mounted) {
              profileMessage(
                context,
                'This payment method is currently unavailable.',
              );
            }
            return;
          }
          // Reconcile the same order after an interrupted response before offering retry.
          if (orderId != null) {
            order = checkedOrder(await r.get('/billing/orders/$orderId'));
            if (order!['status'] == 'SUCCESS') {
              await refresh();
              return;
            }
          }
          await remember();
          if (order == null || order!['status'] != 'PENDING') {
            order = await r.post('/billing/orders', {
              'idempotencyKey': keyId,
              'productId': widget.productId,
              'paymentMethod': method,
              'recurringConsent': widget.consent,
              if (cardId != null) 'cardId': cardId,
            });
          }
          order = checkedOrder(order!);
          orderId = order!['id'] as String;
          await remember();
          if (!await confirmBiometricApproval(
            () => getIt<BiometricService>(),
          )) {
            throw const FormatException(
              'Biometric confirmation was not completed. Check any pending purchase before retrying.',
            );
          }
          if (!context.mounted) return;
          setState(() => busy = false);
          var result = await profileSheet<Map<String, dynamic>>(
            context,
            ProfilePasscode(
              subtitle: method == 'BANK_TRANSFER'
                  ? 'Pay ${billingMoney(order!['amount'])} by secure bank transfer${order!['checkoutPricing'] != null ? ' (includes processing fees and VAT)' : ''}'
                  : 'Enter your passcode to confirm this purchase',
              onSubmit: (pin) async {
                final paid = checkedOrder(
                  await r.post('/billing/orders/$orderId/confirm', {
                    'passcode': pin,
                    if (order!['checkoutPricing'] != null)
                      'acceptedPaymentAmount': order!['amount'],
                  }),
                );
                if (context.mounted) Navigator.pop(context, paid);
              },
            ),
          );
          if (result != null &&
              result['checkout'] is Map &&
              result['status'] == 'PENDING') {
            if (!context.mounted) return;
            final openingLease = ApprovalSessionLease(context);
            await profileNavigate<void>(
              context,
              () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => HostedCheckoutScreen(
                    openingLease: openingLease,
                    checkout: Map<String, dynamic>.from(
                      result!['checkout'] as Map,
                    ),
                    returnHost: Uri.parse(getIt<AppConfig>().apiBaseUrl).host,
                  ),
                ),
              ),
            );
            try {
              result = checkedOrder(
                await r.post('/billing/orders/$orderId/reconcile', {}),
              );
            } catch (_) {
              if (mounted) {
                setState(
                  () => recovery =
                      'Payment is not confirmed yet. Check its status before making another purchase.',
                );
              }
            }
          }
          if (result != null &&
              !['SUCCESS', 'FAIL'].contains(result['status'])) {
            setState(() => order = checkedOrder(result!));
            await refresh();
            if (context.mounted) {
              profileMessage(
                context,
                'Payment is still pending. Resume this checkout or check its status before making another purchase.',
              );
            }
            return;
          }
          if (result != null) {
            final confirmed = checkedOrder(result);
            setState(() => order = confirmed);
            if (confirmed['status'] == 'SUCCESS') walletRevision.value++;
            await refresh();
          }
        } catch (e) {
          if (mounted) {
            setState(
              () => recovery = orderId == null
                  ? 'The purchase request could not be confirmed. Retrying will check the same purchase identity.'
                  : 'The purchase result could not be confirmed. Check its status before paying again.',
            );
          }
        } finally {
          if (mounted) {
            setState(() {
              busy = false;
              payIntent = false;
            });
          }
        }
      }

      if (order?['status'] == 'SUCCESS' || order?['status'] == 'FAIL') {
        return _PurchaseResult(
          order: order!,
          premium: premium,
          currentPlan: p['plan'] as String? ?? 'FREE',
          currentBalance: creditCount(c['total']),
          nextBillingDate: p['periodEnd'] as String?,
          manualRenewal: p['renewalMethod'] == 'EXTERNAL_MANUAL',
          onRetry:
              catalog['billingEnabled'] == true &&
                  !busy &&
                  ((method == 'WALLET' && methods['wallet'] == true) ||
                      (method == 'BANK_TRANSFER' &&
                          methods['bankTransfer'] == true))
              ? () async {
                  setState(() => order = null);
                  await pay();
                }
              : null,
          onChange: changeMethod,
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (recovery != null) BillingFeedback(recovery!),
          SizedBox(height: context.dsH(24)),
          Center(
            child: Image.asset(
              premium
                  ? 'assets/icons/chat/payment_image.png'
                  : 'assets/icons/profile/ai_credit.png',
              width: context.dsR(56),
              height: context.dsR(56),
            ),
          ),
          SizedBox(height: context.dsH(20)),
          Center(
            child: ProfileCopy(
              premium ? 'Move to premium' : '${product['credits']} AI Credits',
              heading: true,
            ),
          ),
          Text(
            premium
                ? 'Premium is not active yet. Your current ${p['plan'] == 'PREMIUM' ? 'Premium' : 'Free'} plan stays active until payment is confirmed.'
                : 'One-time credit pack. Separate from your wallet and subscription.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: context.dsSp(12),
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          SizedBox(height: context.dsH(24)),
          _PurchaseSummary(
            children: [
              _PurchaseDetail(
                premium ? 'Current plan' : 'Credit pack',
                value: premium
                    ? '${p['plan'] == 'PREMIUM' ? 'Premium' : 'Free'} · Active'
                    : '${product['credits']} credits',
              ),
              if (pricing != null) ...[
                _PurchaseDetail(
                  'Product price',
                  value: billingMoney(pricing['productAmount']),
                ),
                _PurchaseDetail(
                  'Flutterwave fee',
                  value: billingMoney(pricing['flutterwaveFee']),
                ),
                _PurchaseDetail(
                  'VAT on processing fee',
                  value: billingMoney(pricing['vat']),
                ),
              ],
              _PurchaseDetail('Total', value: amount),
              _PurchaseDetail(
                'Payment method',
                value: method == null
                    ? 'Choose payment method'
                    : method == 'WALLET'
                    ? 'Bonde wallet'
                    : method == 'BANK_TRANSFER'
                    ? 'Bank transfer'
                    : 'Bonde card',
              ),
              if (!premium)
                _PurchaseDetail(
                  'Current balance',
                  value: '${c['total']} credits',
                ),
            ],
          ),
          ProfileGroup(
            title: 'Payment Method',
            uppercaseTitle: false,
            children: [
              if (method != null) ...[
                ProfileTile(
                  method == 'WALLET'
                      ? 'Bonde wallet'
                      : method == 'BANK_TRANSFER'
                      ? 'Bank transfer'
                      : 'Bonde card',
                  subtitle: method == 'WALLET'
                      ? 'Pay from your wallet balance'
                      : method == 'BANK_TRANSFER'
                      ? 'Transfer from your bank using the displayed account details'
                      : 'Selected Agent Card',
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: busy || payIntent || recovery != null
                        ? null
                        : changeMethod,
                    child: const Text('Change'),
                  ),
                ),
              ] else ...[
                ProfileTile(
                  'Bank transfer',
                  subtitle: methods['bankTransfer'] == true
                      ? 'Transfer from your bank using the displayed account details.'
                      : 'secure bank-transfer checkout is not configured',
                  onTap:
                      catalog['billingEnabled'] == true &&
                          methods['bankTransfer'] == true
                      ? () => setState(() {
                          method = 'BANK_TRANSFER';
                          cardId = null;
                        })
                      : null,
                ),
                ProfileTile(
                  'Bonde wallet',
                  subtitle: 'Pay from your wallet balance',
                  trailing: method == 'WALLET'
                      ? const Icon(Icons.check, color: Colors.deepOrange)
                      : null,
                  onTap:
                      methods['wallet'] == true &&
                          catalog['billingEnabled'] == true
                      ? () => setState(() {
                          method = 'WALLET';
                          cardId = null;
                        })
                      : null,
                ),
              ],
            ],
          ),
          if (catalog['billingEnabled'] != true)
            const ProfileNotice(
              'Payments are temporarily unavailable. No charge will be made.',
            ),
          if (method == 'CARD' && methods['card'] != true)
            const ProfileNotice(
              'Bonde card payment processing is not configured. You can pay with your wallet.',
            ),
          SizedBox(height: context.dsH(32)),
          ProfileButton.primary(
            borderRadius: 28,
            isLoading: busy,
            showProcessing: false,
            onPressed:
                !busy &&
                    !payIntent &&
                    (recovery == null || orderId == null) &&
                    catalog['billingEnabled'] == true &&
                    ((method == 'WALLET' && methods['wallet'] == true) ||
                        (method == 'BANK_TRANSFER' &&
                            methods['bankTransfer'] == true))
                ? pay
                : null,
            label: method == 'BANK_TRANSFER' && order?['status'] == 'PENDING'
                ? 'Resume checkout'
                : 'Pay $amount',
          ),
          if (orderId != null)
            ProfileButton.text(
              label: 'Check payment status',
              onPressed: busy || payIntent
                  ? null
                  : () async {
                      setState(() => busy = true);
                      try {
                        final checked = checkedOrder(
                          method == 'BANK_TRANSFER'
                              ? await r.post(
                                  '/billing/orders/$orderId/reconcile',
                                  {},
                                )
                              : await r.get('/billing/orders/$orderId'),
                        );
                        if (mounted) {
                          setState(() {
                            order = checked;
                            recovery = null;
                          });
                        }
                        if (checked['status'] == 'SUCCESS') {
                          walletRevision.value++;
                        }
                        await refresh();
                      } catch (_) {
                        if (mounted) {
                          setState(
                            () => recovery =
                                'Status could not be confirmed. Your purchase is retained. Check again before paying.',
                          );
                        }
                      } finally {
                        if (mounted) setState(() => busy = false);
                      }
                    },
            ),
          if (orderId != null)
            ProfileButton.text(
              onPressed: busy || payIntent || recovery != null
                  ? null
                  : () async {
                      setState(() => busy = true);
                      try {
                        var latest = checkedOrder(
                          await r.get('/billing/orders/$orderId'),
                        );
                        if (latest['status'] == 'PENDING') {
                          latest = checkedOrder(
                            await r.post('/billing/orders/$orderId/cancel'),
                          );
                        }
                        if (!mounted) return;
                        // The server may report SUCCESS after cancellation races payment.
                        // Never discard that outcome or clear an unknown purchase.
                        setState(() => order = latest);
                        if (latest['status'] == 'CANCELLED') {
                          setState(() {
                            orderId = null;
                            order = null;
                            keyId = newPurchaseKey();
                          });
                          await remember();
                        } else {
                          if (latest['status'] == 'SUCCESS') {
                            walletRevision.value++;
                          }
                          await refresh();
                        }
                      } catch (_) {
                        if (mounted) {
                          setState(
                            () => recovery =
                                'Cancellation could not be confirmed. Check the current status before trying again.',
                          );
                        }
                      } finally {
                        if (mounted) setState(() => busy = false);
                      }
                    },
              label: 'Cancel pending purchase',
            ),
        ],
      );
    },
  );
}

class _PurchaseResult extends StatelessWidget {
  const _PurchaseResult({
    required this.order,
    required this.premium,
    required this.currentPlan,
    required this.currentBalance,
    required this.onRetry,
    required this.onChange,
    this.nextBillingDate,
    this.manualRenewal = false,
  });
  final Map<String, dynamic> order;
  final bool premium;
  final String currentPlan, currentBalance;
  final String? nextBillingDate;
  final bool manualRenewal;
  final FutureOr<void> Function()? onRetry;
  final FutureOr<void> Function() onChange;
  @override
  Widget build(BuildContext context) {
    if (order['status'] != 'SUCCESS') {
      return _PurchaseFailure(
        order: order,
        premium: premium,
        currentPlan: currentPlan,
        currentBalance: currentBalance,
        onRetry: onRetry,
        onChange: onChange,
      );
    }
    Future<void> navigate(String path, {bool replace = false}) async {
      final router = GoRouter.of(context);
      if (ModalRoute.of(context) is PopupRoute) Navigator.pop(context);
      if (replace) {
        router.go(path);
      } else {
        await profilePush<void>(context, path);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: context.dsH(28)),
        Center(
          child: Image.asset(
            'assets/icons/wallet/withdrawal_successful.png',
            width: BondeMetrics.sheetIconSize(context),
            height: BondeMetrics.sheetIconSize(context),
          ),
        ),
        SizedBox(height: context.dsH(24)),
        Center(
          child: ProfileCopy(
            premium ? 'BONDE Premium' : 'AI Credits',
            heading: true,
          ),
        ),
        Center(
          child: ProfileCopy(
            premium
                ? 'Premium subscription · ${order['productId'] == 'premium-annual' ? 'Annual' : 'Monthly'}'
                : 'Credit package purchase',
          ),
        ),
        Center(
          child: ProfileCopy(
            '-${billingMoney(order['amount'])}',
            heading: true,
          ),
        ),
        const Center(
          child: Text('Successful', style: TextStyle(color: Color(0xFF43B02A))),
        ),
        SizedBox(height: context.dsH(20)),
        _PurchaseSummary(
          title: 'Transaction activity',
          plain: true,
          children: [
            _PurchaseDetail(
              'Transaction type',
              value: premium ? 'Premium subscription' : 'AI credit purchase',
            ),
            _PurchaseDetail(
              premium ? 'Service provider' : 'Package',
              value: premium
                  ? 'BONDE'
                  : '${order['productName'] ?? order['productId']}',
            ),
            if (!premium)
              _PurchaseDetail(
                'Credits purchased',
                value: '${order['credits']} credits',
              ),
            _PurchaseDetail(
              'Total charged',
              value: billingMoney(order['amount']),
              emphasized: true,
            ),
            if (premium && nextBillingDate != null)
              _PurchaseDetail(
                manualRenewal ? 'Paid through' : 'Next billing date',
                value: billingDate(nextBillingDate),
              ),
            BondeDetailRow(
              label: order['transactionId'] is String
                  ? 'Transaction ID'
                  : 'Purchase ID',
              value: '${order['transactionId'] ?? order['id']}',
              copy: true,
              fontSize: 12,
              copyButtonSize: 24,
            ),
            _PurchaseDetail(
              'Payment method',
              value: order['paymentMethod'] == 'WALLET'
                  ? 'BONDE Wallet'
                  : '${order['paymentMethod']}',
            ),
          ],
        ),
        ProfileButton.primary(
          borderRadius: 28,
          label: 'Done',
          onPressed: () async {
            await profileLocal('purchase.${order['productId']}', null);
            if (context.mounted) {
              await navigate(
                '/app/profile/${premium ? 'billing' : 'credits'}',
                replace: true,
              );
            }
          },
        ),
        ProfileButton.text(
          label: 'View Receipt',
          foregroundColor: Theme.of(context).colorScheme.onSurface,
          onPressed: order['transactionId'] is String
              ? () => navigate(
                  AppRoutes.transactionReceipt.withArg(
                    order['transactionId'] as String,
                  ),
                )
              : null,
        ),
      ],
    );
  }
}

class _PurchaseFailure extends StatelessWidget {
  const _PurchaseFailure({
    required this.order,
    required this.premium,
    required this.currentPlan,
    required this.currentBalance,
    required this.onRetry,
    required this.onChange,
  });
  final Map<String, dynamic> order;
  final bool premium;
  final String currentPlan, currentBalance;
  final FutureOr<void> Function()? onRetry;
  final FutureOr<void> Function() onChange;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Center(
        child: Image.asset(
          'assets/icons/chat/caution_image.png',
          width: BondeMetrics.sheetIconSize(context),
          height: BondeMetrics.sheetIconSize(context),
        ),
      ),
      SizedBox(height: context.dsH(24)),
      Center(
        child: ProfileCopy(
          premium ? 'Upgrade payment failed' : 'Payment failed',
          heading: true,
        ),
      ),
      Text(
        premium
            ? 'Payment is confirmed failed. Your ${currentPlan == 'PREMIUM' ? 'Premium' : 'Free'} plan is unchanged.'
            : 'Your payment is confirmed failed. No AI credits were added.',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: context.dsSp(13),
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
      SizedBox(height: context.dsH(24)),
      _PurchaseSummary(
        children: [
          _PurchaseDetail(
            premium ? 'Current plan' : 'Credit pack',
            value: premium
                ? '${currentPlan == 'PREMIUM' ? 'Premium' : 'Free'} · Active'
                : '${order['credits']} credits',
          ),
          if (premium)
            const _PurchaseDetail(
              'Premium allowance added',
              value: '0 credits added',
            ),
          _PurchaseDetail('Total', value: billingMoney(order['amount'])),
          if (!premium)
            _PurchaseDetail(
              'Current balance',
              value: '$currentBalance credits',
            ),
          _PurchaseDetail(
            'Payment method',
            value: order['paymentMethod'] == 'WALLET'
                ? 'Bonde wallet'
                : '${order['paymentMethod']}',
          ),
        ],
      ),
      ProfileNotice(
        premium
            ? 'You can retry this upgrade safely using the same subscription purchase identity, or update your payment method.'
            : 'Retry is available because failure is confirmed. We reuse the same purchase identity to avoid duplicate charges or credit grants.',
        title: premium
            ? 'No Premium allowance was added'
            : 'It’s safe to retry this purchase',
      ),
      ProfileCopy(
        premium
            ? 'Wallet funding, existing cards and history stay available on Free.'
            : 'Your wallet, cards and subscription have not changed. You can safely return without retrying.',
      ),
      if (onRetry == null)
        const ProfileNotice(
          'Retry is unavailable for this payment method. Check billing availability or choose another method.',
        ),
      ProfileButton.primary(
        borderRadius: 28,
        onPressed: onRetry,
        label: premium ? 'Retry upgrade' : 'Retry payment',
      ),
      ProfileButton.text(
        onPressed: onChange,
        label: 'Change payment method',
        foregroundColor: Theme.of(context).colorScheme.onSurface,
      ),
    ],
  );
}

/// Monetary summaries use compact label/value rows, without navigation styling.
class _PurchaseDetail extends StatelessWidget {
  const _PurchaseDetail(
    this.label, {
    required this.value,
    this.emphasized = false,
  });
  final String label, value;
  final bool emphasized;
  @override
  Widget build(BuildContext context) => BondeDetailRow(
    label: label,
    value: value,
    fontSize: 12,
    emphasized: emphasized,
    valueColor: emphasized ? const Color(0xFF43B02A) : null,
  );
}

class _PurchaseSummary extends StatelessWidget {
  const _PurchaseSummary({
    required this.children,
    this.title,
    this.plain = false,
  });
  final List<Widget> children;
  final String? title;
  final bool plain;
  @override
  Widget build(BuildContext context) {
    final rows = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
    if (!plain) {
      return ProfileGroup(
        children: [
          Padding(padding: EdgeInsets.all(context.dsW(16)), child: rows),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(color: Theme.of(context).colorScheme.outlineVariant),
        if (title != null)
          Padding(
            padding: EdgeInsets.symmetric(vertical: context.dsH(12)),
            child: Text(
              title!,
              style: TextStyle(
                fontSize: context.dsSp(12),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        rows,
        SizedBox(height: context.dsH(20)),
      ],
    );
  }
}
