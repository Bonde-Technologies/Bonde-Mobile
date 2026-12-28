import 'dart:async';

import 'package:flutter/material.dart';

import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/features/finance/finance_confirmation.dart';
import 'package:bonde/features/wallet/data/wallet_repository.dart';
import '../data/chat_models.dart';
import '../data/chats_repository.dart';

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
  bool _busy = false, _refreshing = false, _reminded = false;
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    _order = widget.existingOrder;
    if (_order != null) {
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
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final recovered = await widget.repository.recoverServiceOrder(
        widget.quote['id'] as String,
      );
      if (!mounted) return;
      if (recovered != null) {
        setState(() => _order = recovered);
        _timer = Timer.periodic(const Duration(seconds: 3), (_) => _refresh());
        await _refresh();
        return;
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is ApiFailure
              ? error.message
              : 'Could not check the purchase status. Please retry.',
        );
      }
      return;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    final expiry = DateTime.tryParse('${widget.quote['expiresAt']}');
    if (expiry == null || !expiry.isAfter(DateTime.now())) {
      setState(
        () => _error =
            'This quote has expired. Request a fresh quote before paying.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final code = await confirmFinance(
        context,
        reason: 'Confirm this service, beneficiary and total',
      );
      if (!mounted || code == null) return;
      final id = widget.quote['id'] as String;
      final proof = await widget.repository.serviceProof(id, code);
      final order = await widget.repository.purchaseService(
        id,
        proof['proof'] as String,
        'service_${id.replaceAll('-', '')}',
      );
      if (!mounted) return;
      setState(() => _order = order);
      walletRevision.value++;
      _timer = Timer.periodic(const Duration(seconds: 3), (_) => _refresh());
      await _refresh();
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is ApiFailure
              ? error.message
              : 'Could not confirm the order. Retry to recover its status.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _refresh() async {
    if (_order == null || _refreshing) return;
    _refreshing = true;
    try {
      final order = await widget.repository.serviceOrder(
        _order!['id'] as String,
      );
      if (!mounted) return;
      if (_order?['status'] != order['status']) walletRevision.value++;
      setState(() {
        _order = order;
        _error = null;
      });
      if (['SUCCEEDED', 'FAILED'].contains(order['status'])) _timer?.cancel();
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is ApiFailure
              ? error.message
              : 'Could not refresh the order. Your purchase is still tracked in activity.',
        );
      }
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _remind() async {
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime.now().add(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (date == null || !mounted) return;
    try {
      await widget.repository.remindService(
        _order!['id'] as String,
        date.add(const Duration(hours: 9)),
      );
      if (mounted) setState(() => _reminded = true);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is ApiFailure
              ? error.message
              : 'Could not save this reminder.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.quote;
    final status = _order?['status'] as String?;
    return BondeScaffold(
      title: 'Review bill payment',
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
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
          Text('Amount: ${chatMoney('${q['amount']}', 'NGN')}'),
          Text('Fee: ${chatMoney('${q['fee']}', 'NGN')}'),
          Text(
            'Total: ${chatMoney('${q['total']}', 'NGN')}',
            style: Theme.of(context).textTheme.titleLarge,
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
                onPressed: _reminded ? null : _remind,
                label: _reminded
                    ? 'Reminder scheduled'
                    : 'Set payment reminder',
              ),
          ],
        ],
      ),
    );
  }
}
