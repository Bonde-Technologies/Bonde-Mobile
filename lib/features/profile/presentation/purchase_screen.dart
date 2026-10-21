import 'dart:math';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/di.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/biometric_approval.dart';
import '../../../core/services/biometric_service.dart';
import '../../../core/widgets/bonde_detail_row.dart';
import '../../wallet/data/wallet_repository.dart';
import 'billing_common.dart';
import 'payment_method_screens.dart';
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

class PurchaseScreen extends StatefulWidget {
  const PurchaseScreen({
    super.key,
    required this.productId,
    this.consent = false,
  });
  final String productId;
  final bool consent;
  @override
  State<PurchaseScreen> createState() => _PurchaseScreenState();
}

class _PurchaseScreenState extends State<PurchaseScreen> {
  late final String keyId;
  @override
  void initState() {
    super.initState();
    final saved =
        ProfilePreferences.instance.value['purchase.${widget.productId}'];
    keyId = saved is Map<String, dynamic>
        ? saved['key'] as String
        : newPurchaseKey();
    if (saved is Map<String, dynamic>) {
      orderId = saved['id'] as String?;
      method = saved['method'] as String?;
    }
  }

  Future<void> remember() => ProfilePreferences.instance.local(
    'purchase.${widget.productId}',
    {'key': keyId, 'id': orderId, 'method': method},
  );

  String? method, cardId, orderId;
  Map<String, dynamic>? order;
  bool busy = false;
  bool presentingResult = false;
  @override
  Widget build(BuildContext context) => ProfilePage(
    title: 'Review purchase',
    load: (r) async {
      final data = await loadBilling(r);
      if (orderId != null) order = await r.get('/billing/orders/$orderId');
      return data;
    },
    builder: (context, p, r, refresh) {
      final catalog = p['catalog'] as Map<String, dynamic>;
      final products = <Map<String, dynamic>>[
        catalog['premium'] as Map<String, dynamic>,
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
      final premium = widget.productId == 'premium-monthly';
      final amount = billingMoney(product['amount']);
      final c = p['credits'] as Map<String, dynamic>;
      final methods = catalog['methods'] as Map<String, dynamic>;
      Future<void> pay() async {
        setState(() => busy = true);
        try {
          // Reconcile the same order after an interrupted response before offering retry.
          if (orderId != null) {
            order = await r.get('/billing/orders/$orderId');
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
          orderId = order!['id'] as String;
          await remember();
          if (!await confirmBiometricApproval(
            () => getIt<BiometricService>(),
          )) {
            throw const FormatException(
              'Biometric confirmation was not completed. No charge was made.',
            );
          }
          if (!context.mounted) return;
          setState(() => busy = false);
          final result = await profileSheet<Map<String, dynamic>>(
            context,
            ProfilePasscode(
              onSubmit: (pin) async {
                final paid = await r.post('/billing/orders/$orderId/confirm', {
                  'passcode': pin,
                });
                if (context.mounted) Navigator.pop(context, paid);
              },
            ),
          );
          if (result != null) {
            setState(() {
              order = result;
              presentingResult = true;
            });
            if (result['status'] == 'SUCCESS') {
              walletRevision.value++;
              await refresh();
            }
            if (!context.mounted) return;
            final next = await profileSheet<String>(
              context,
              _PurchaseResult(
                order: result,
                premium: premium,
                onRetry: () => Navigator.pop(context, 'retry'),
                onChange: () => Navigator.pop(context, 'change'),
              ),
            );
            if (!mounted) return;
            setState(() => presentingResult = false);
            if (next == 'retry') {
              setState(() => order = null);
              await pay();
            }
            if (next == 'change') {
              setState(() {
                order = null;
                method = null;
                cardId = null;
              });
            }
          }
        } catch (e) {
          if (context.mounted) profileMessage(context, profileError(e));
        } finally {
          if (mounted) setState(() => busy = false);
        }
      }

      if (!presentingResult &&
          (order?['status'] == 'SUCCESS' || order?['status'] == 'FAIL')) {
        return _PurchaseResult(
          order: order!,
          premium: premium,
          onRetry: () {
            setState(() => order = null);
            pay();
          },
          onChange: () {
            setState(() {
              order = null;
              method = null;
              cardId = null;
            });
          },
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: context.dsH(24)),
          Center(
            child: Image.asset(
              'assets/icons/profile/${premium ? 'renew' : 'ai_credit'}.png',
              width: context.dsR(56),
              height: context.dsR(56),
            ),
          ),
          SizedBox(height: context.dsH(20)),
          Center(
            child: ProfileCopy(
              premium ? 'BONDE Premium' : '${product['credits']} AI credits',
              heading: true,
            ),
          ),
          ProfileCopy(
            premium
                ? 'Monthly subscription. Your current plan stays active until payment is confirmed.'
                : 'One-time credit pack. Separate from your wallet and subscription.',
          ),
          ProfileGroup(
            children: [
              ProfileTile(
                premium ? 'Plan' : 'Credit pack',
                value: premium
                    ? 'Premium · Monthly'
                    : '${product['credits']} credits',
              ),
              ProfileTile('Total', value: amount),
              ProfileTile(
                'Payment method',
                value: method == null
                    ? 'Choose payment method'
                    : method == 'WALLET'
                    ? 'Bonde wallet'
                    : method == 'CARD'
                    ? 'Bonde card'
                    : 'New card',
              ),
              ProfileTile('Current balance', value: '${c['total']} credits'),
            ],
          ),
          ProfileGroup(
            title: 'Payment method',
            children: [
              ProfileTile(
                'Enter card details',
                icon: 'card',
                subtitle: methods['newCard'] == true
                    ? 'Pay with a new card'
                    : 'Card payments are not available yet',
                onTap: () =>
                    profileSheet<void>(context, const NewBillingCardSheet()),
              ),
              ProfileTile(
                'Use a Bonde card',
                icon: 'card',
                subtitle: 'Choose from your existing cards',
                onTap: () async {
                  final chosen = await profileSheet<Map<String, dynamic>>(
                    context,
                    const BillingCardPicker(),
                  );
                  if (chosen != null) {
                    setState(() {
                      method = 'CARD';
                      cardId = chosen['id'] as String;
                    });
                    if (context.mounted && methods['card'] != true) {
                      profileMessage(
                        context,
                        'Bonde card payments are not available yet. Choose your wallet to continue.',
                      );
                    }
                  }
                },
              ),
              ProfileTile(
                'Bonde wallet',
                icon: 'ai_credit',
                subtitle: 'Pay from your wallet balance',
                trailing: method == 'WALLET'
                    ? const Icon(Icons.check, color: Colors.deepOrange)
                    : null,
                onTap: () => setState(() {
                  method = 'WALLET';
                  cardId = null;
                }),
              ),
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
          BondeButton.primary(
            borderRadius: 28,
            isLoading: busy,
            onPressed: method == 'WALLET' && methods['wallet'] == true
                ? pay
                : null,
            label: 'Pay $amount',
          ),
          if (orderId != null)
            BondeButton.text(
              onPressed: () async {
                try {
                  final latest = await r.get('/billing/orders/$orderId');
                  if (latest['status'] == 'SUCCESS') {
                    if (mounted) setState(() => order = latest);
                    walletRevision.value++;
                    await refresh();
                    return;
                  }
                  if (latest['status'] == 'PENDING') {
                    await r.post('/billing/orders/$orderId/cancel');
                  }
                  if (mounted) {
                    setState(() {
                      orderId = null;
                      order = null;
                    });
                  }
                  await remember();
                } catch (e) {
                  if (context.mounted) profileMessage(context, profileError(e));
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
    required this.onRetry,
    required this.onChange,
  });
  final Map<String, dynamic> order;
  final bool premium;
  final VoidCallback onRetry, onChange;
  @override
  Widget build(BuildContext context) {
    final success = order['status'] == 'SUCCESS';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: context.dsH(28)),
        if (success)
          Center(
            child: Image.asset(
              'assets/icons/wallet/withdrawal_successful.png',
              width: context.dsR(86),
              height: context.dsR(86),
            ),
          )
        else
          Icon(
            Icons.error_outline,
            color: Theme.of(context).colorScheme.error,
            size: context.dsR(72),
          ),
        SizedBox(height: context.dsH(24)),
        Center(
          child: ProfileCopy(
            premium ? 'BONDE Premium' : 'AI credits',
            heading: true,
          ),
        ),
        Center(
          child: ProfileCopy(
            success
                ? '${premium ? 'Subscription' : 'Credit package purchase'} successful'
                : 'Payment failed',
          ),
        ),
        Center(
          child: ProfileCopy(
            '${success ? '-' : ''}${billingMoney(order['amount'])}',
            heading: true,
          ),
        ),
        if (!success)
          ProfileNotice(
            '${order['failureReason'] ?? 'The payment was not completed. Your plan and credit balance are unchanged.'}',
          ),
        ProfileGroup(
          title: 'Transaction activity',
          children: [
            ProfileTile(
              'Transaction type',
              value: premium ? 'Premium subscription' : 'AI credit purchase',
            ),
            ProfileTile(
              'Package',
              value: '${order['productName'] ?? order['productId']}',
            ),
            ProfileTile(
              'Credits ${success ? 'purchased' : 'requested'}',
              value: '${order['credits']} credits',
            ),
            ProfileTile(
              success ? 'Total charged' : 'Amount',
              value: billingMoney(order['amount']),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: context.dsW(16)),
              child: BondeDetailRow(
                label: 'Transaction ID',
                value: '${order['transactionId'] ?? order['id']}',
                copy: true,
                fontSize: 11,
              ),
            ),
            ProfileTile(
              'Payment method',
              value: order['paymentMethod'] == 'WALLET'
                  ? 'BONDE Wallet'
                  : '${order['paymentMethod']}',
            ),
          ],
        ),
        if (success) ...[
          BondeButton.primary(
            borderRadius: 28,
            onPressed: () async {
              await ProfilePreferences.instance.local(
                'purchase.${order['productId']}',
                null,
              );
              if (context.mounted) {
                context.go('/app/profile/${premium ? 'billing' : 'credits'}');
              }
            },
            label: 'Done',
          ),
          BondeButton.text(
            onPressed: () => context.push(
              AppRoutes.transactionReceipt.withArg(
                order['transactionId'] as String,
              ),
            ),
            label: 'View receipt',
          ),
        ] else ...[
          BondeButton.primary(
            borderRadius: 28,
            onPressed: onRetry,
            label: 'Try again',
          ),
          BondeButton.text(onPressed: onChange, label: 'Change payment method'),
        ],
      ],
    );
  }
}
