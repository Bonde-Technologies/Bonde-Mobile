import 'dart:async';

import 'package:flutter/material.dart';

import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/features/passcode/presentation/enter_passcode_screen.dart';
import 'package:bonde/features/wallet/data/wallet_repository.dart';
import 'package:bonde/features/chats/data/chat_models.dart';
import 'package:bonde/features/chats/data/chats_repository.dart';
import 'package:bonde/features/chats/presentation/ai_action_owner.dart';
import 'package:bonde/features/chats/presentation/widgets/ai_checkout_widgets.dart';

class ServicePurchaseScreen extends StatefulWidget {
  const ServicePurchaseScreen({
    super.key,
    required this.quote,
    required this.repository,
    this.existingOrder,
  });
  final Map<String, dynamic> quote;
  final ChatsRepository repository;
  final Map<String, dynamic>? existingOrder;
  @override
  State<ServicePurchaseScreen> createState() => _ServicePurchaseScreenState();
}

class _ServicePurchaseScreenState extends State<ServicePurchaseScreen> {
  Map<String, dynamic>? _order;
  String? _error;
  bool _busy = false,
      _refreshing = false,
      _reminded = false,
      _reminding = false;
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    _order = widget.existingOrder;
    if (_order != null &&
        !['SUCCEEDED', 'FAILED'].contains(_order?['status'])) {
      _timer = Timer.periodic(const Duration(seconds: 3), (_) => _refresh());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _buy() async {
    if (_busy || _order != null) return;
    final owner = AiActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final id = widget.quote['id'] as String;
      final recovered = await widget.repository.recoverServiceOrder(id);
      if (!owner.active) return;
      if (recovered != null) {
        setState(() => _order = recovered);
        _watch();
        await _refresh();
        return;
      }
      final expiry = DateTime.tryParse('${widget.quote['expiresAt']}');
      if (expiry == null || !expiry.isAfter(DateTime.now())) {
        setState(
          () => _error =
              'This quote has expired. Request a fresh quote before paying.',
        );
        return;
      }
      var completed = false;
      final code = await owner.navigate(
        () => Navigator.of(context).push<String>(
          MaterialPageRoute(
            builder: (auth) => EnterPasscodeScreen(
              allowBiometrics: false,
              reason: 'Confirm this service, beneficiary and total',
              onValidated: (code) {
                if (completed ||
                    !owner.owned ||
                    ModalRoute.of(auth)?.isCurrent != true) {
                  return;
                }
                completed = true;
                Navigator.of(auth).pop(code);
              },
            ),
          ),
        ),
      );
      if (!owner.active || code == null) return;
      final proof = await widget.repository.serviceProof(id, code);
      if (!owner.active) return;
      final order = await widget.repository.purchaseService(
        id,
        proof['proof'] as String,
        'service_${id.replaceAll('-', '')}',
      );
      if (!owner.active) return;
      setState(() => _order = order);
      walletRevision.value++;
      _watch();
      await _refresh();
    } catch (error) {
      if (owner.active) {
        setState(
          () => _error = error is ApiFailure
              ? error.message
              : 'Could not confirm the order. Retry to recover its status.',
        );
      }
    } finally {
      owner.dispose();
      if (mounted) setState(() => _busy = false);
    }
  }

  void _watch() {
    _timer?.cancel();
    if (!['SUCCEEDED', 'FAILED'].contains(_order?['status'])) {
      _timer = Timer.periodic(const Duration(seconds: 3), (_) => _refresh());
    }
  }

  Future<void> _refresh() async {
    if (_order == null || _refreshing) return;
    final owner = AiActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    _refreshing = true;
    try {
      final order = await widget.repository.serviceOrder(
        _order!['id'] as String,
      );
      if (!owner.active) return;
      if (_order?['status'] != order['status']) walletRevision.value++;
      setState(() {
        _order = order;
        _error = null;
      });
      if (['SUCCEEDED', 'FAILED'].contains(order['status'])) _timer?.cancel();
    } catch (error) {
      if (owner.active) {
        setState(
          () => _error = error is ApiFailure
              ? error.message
              : 'Could not refresh the order. Your purchase is still tracked in activity.',
        );
      }
    } finally {
      owner.dispose();
      _refreshing = false;
    }
  }

  Future<void> _remind() async {
    if (_reminding || _reminded || _order?['status'] != 'SUCCEEDED') return;
    final owner = AiActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    setState(() => _reminding = true);
    try {
      final date = await owner.navigate(
        () => showDatePicker(
          context: context,
          firstDate: DateTime.now().add(const Duration(days: 1)),
          lastDate: DateTime.now().add(const Duration(days: 730)),
        ),
      );
      if (!owner.active || date == null) return;
      await widget.repository.remindService(
        _order!['id'] as String,
        date.add(const Duration(hours: 9)),
      );
      if (owner.active) setState(() => _reminded = true);
    } catch (error) {
      if (owner.active) {
        setState(
          () => _error = error is ApiFailure
              ? error.message
              : 'Could not save this reminder.',
        );
      }
    } finally {
      owner.dispose();
      if (mounted) setState(() => _reminding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.quote;
    final status = _order?['status'] as String?;
    return BondeScaffold(
      title: status == null ? 'Review bill payment' : 'Payment status',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_order != null) ...[
              Icon(
                status == 'SUCCEEDED'
                    ? Icons.check_circle_outline
                    : status == 'FAILED'
                    ? Icons.error_outline
                    : Icons.hourglass_top,
                color: status == 'FAILED' ? Brand.error : Brand.primary,
                size: 48,
              ),
              const SizedBox(height: 12),
              Text(
                status == 'SUCCEEDED'
                    ? 'Payment completed'
                    : status == 'FAILED'
                    ? 'Payment unsuccessful'
                    : 'Payment in progress',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 20),
              AiPanel(
                child: Column(
                  children: [
                    const AiStage(
                      'Order recorded',
                      'Your order is tracked by Bonde.',
                      complete: true,
                    ),
                    AiStage(
                      'Provider confirmation',
                      status == 'SUCCEEDED'
                          ? 'Delivery confirmed by the provider.'
                          : status == 'FAILED'
                          ? 'The provider did not complete this payment.'
                          : 'Waiting for the provider. Leaving this screen will not cancel the order.',
                      complete: status == 'SUCCEEDED',
                      failed: status == 'FAILED',
                    ),
                  ],
                ),
              ),
            ],
            Text(
              '${q['name']}',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 20),
            Text('Beneficiary: ${q['beneficiary']}'),
            if (q['beneficiaryName'] != null)
              Text('Account name: ${q['beneficiaryName']}'),
            Text('Contact phone: ${q['phone']}'),
            const SizedBox(height: 16),
            Text(
              'Amount: ${chatMoney('${q['amount']}', 'NGN')}',
              style: const TextStyle(fontFamilyFallback: ['Inter']),
            ),
            Text(
              'Fee: ${chatMoney('${q['fee']}', 'NGN')}',
              style: const TextStyle(fontFamilyFallback: ['Inter']),
            ),
            Text(
              'Total: ${chatMoney('${q['total']}', 'NGN')}',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontFamilyFallback: const ['Inter'],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Paid from your wallet. AI credits are separate. Every purchase needs your approval; reminders never authorize a payment.',
            ),
            const SizedBox(height: 24),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            if (_order == null)
              BondeButton.primary(
                onPressed: _busy ? null : _buy,
                label: 'Approve and pay',
                isLoading: _busy,
                showProcessing: false,
              )
            else ...[
              Text(switch (status) {
                'SUCCEEDED' =>
                  'Purchase successful. The provider confirmed delivery.',
                'FAILED' =>
                  'Purchase failed. Your reserved funds have been returned.',
                _ =>
                  'Awaiting provider confirmation. Funds are reserved. This order will continue if you leave this screen.',
              }),
              Text('Order: ${_order!['id']}'),
              if (status == 'SUCCEEDED' &&
                  _order!['rechargeToken'] is String) ...[
                const Text('Prepaid token'),
                SelectableText(_order!['rechargeToken'] as String),
              ],
              if (_order!['providerTransactionId'] != null)
                Text('Receipt: ${_order!['providerTransactionId']}'),
              const SizedBox(height: 16),
              if (!['SUCCEEDED', 'FAILED'].contains(status))
                BondeButton.outlined(
                  onPressed: _refresh,
                  label: 'Refresh status',
                ),
              if (status == 'SUCCEEDED')
                BondeButton.outlined(
                  onPressed: _reminded || _reminding ? null : _remind,
                  label: _reminding
                      ? 'Saving reminder…'
                      : _reminded
                      ? 'Reminder scheduled'
                      : 'Set payment reminder',
                ),
            ],
          ],
        ),
      ),
    );
  }
}
