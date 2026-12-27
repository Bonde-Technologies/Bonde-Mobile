import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/errors/api_failure.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/bonde_button.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../../passcode/presentation/enter_passcode_screen.dart';
import '../../wallet/data/wallet_repository.dart';
import '../data/chat_models.dart';
import '../data/chats_repository.dart';
import 'ai_account_scope.dart';
import 'ai_action_owner.dart';
import 'widgets/ai_checkout_widgets.dart';
import 'widgets/service_order_widgets.dart';

class ServicePurchaseScreen extends StatelessWidget {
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
  Widget build(BuildContext context) => AiAccountScope(
    page: true,
    child: _ServicePurchaseScreenBody(
      quote: quote,
      repository: repository,
      existingOrder: existingOrder,
    ),
  );
}

class _ServicePurchaseScreenBody extends StatefulWidget {
  const _ServicePurchaseScreenBody({
    required this.quote,
    required this.repository,
    this.existingOrder,
  });
  final Map<String, dynamic> quote;
  final ChatsRepository repository;
  final Map<String, dynamic>? existingOrder;
  @override
  State<_ServicePurchaseScreenBody> createState() =>
      _ServicePurchaseScreenState();
}

class _ServicePurchaseScreenState extends State<_ServicePurchaseScreenBody> {
  Map<String, dynamic>? _order;
  String? _error, _reminderLabel;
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
    if (!mounted || _busy || _order != null) return;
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
        _checkOrder(recovered, quoteId: id);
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
      _checkOrder(order, quoteId: id);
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
    if (!mounted || _order == null || _refreshing) return;
    final owner = AiActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    setState(() => _refreshing = true);
    try {
      final id = _order!['id'] as String;
      final order = await widget.repository.serviceOrder(id);
      if (!owner.active) return;
      _checkOrder(order, orderId: id, quoteId: widget.quote['id'] as String);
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
      if (mounted) setState(() => _refreshing = false);
    }
  }

  void _checkOrder(
    Map<String, dynamic> order, {
    String? orderId,
    required String quoteId,
  }) {
    if ((orderId != null && order['id'] != orderId) ||
        (order['quote'] is Map && (order['quote'] as Map)['id'] != quoteId)) {
      throw const FormatException('Order identity does not match');
    }
  }

  Future<void> _remind() async {
    if (!mounted ||
        _reminding ||
        _reminded ||
        _order?['status'] != 'SUCCEEDED') {
      return;
    }
    final owner = AiActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    setState(() => _reminding = true);
    try {
      final now = DateTime.now();
      final date = await owner.navigate(
        () => showDatePicker(
          context: context,
          initialDate: now.add(const Duration(days: 1)),
          firstDate: DateTime(
            now.year,
            now.month,
            now.day,
          ).add(const Duration(days: 1)),
          lastDate: now.add(const Duration(days: 730)),
          helpText: 'Choose your payment reminder date',
        ),
      );
      if (!owner.active || date == null) return;
      final time = await owner.navigate(
        () => showTimePicker(
          context: context,
          initialTime: const TimeOfDay(hour: 9, minute: 0),
          initialEntryMode: reminderTimeEntryMode(context),
        ),
      );
      if (!mounted || !owner.active || time == null) return;
      final due = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
      if (!due.isAfter(DateTime.now())) {
        setState(() => _error = 'Choose a date and time in the future.');
        return;
      }
      final label =
          '${MaterialLocalizations.of(context).formatShortDate(due)} at ${time.format(context)}';
      final confirmed = await owner.navigate(
        () => showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Schedule payment reminder?'),
            content: Text(
              'Remind you to review this bill on $label. This will not make, repeat or authorize a payment.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: aiPrimaryStyle(),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Schedule'),
              ),
            ],
          ),
        ),
      );
      if (confirmed != true || !owner.active) return;
      await widget.repository.remindService(_order!['id'] as String, due);
      if (owner.active) {
        setState(() {
          _reminded = true;
          _reminderLabel = label;
          _error = null;
        });
      }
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
    final q = _order?['quote'] is Map
        ? Map<String, dynamic>.from(_order!['quote'] as Map)
        : widget.quote;
    final status = _order?['status'] as String?;
    final created = serviceDate(context, _order?['createdAt']);
    final confirmed = serviceDate(context, _order?['confirmedAt']);
    final pending = ['PENDING', 'PROCESSING', 'QUEUED'].contains(status);
    return BondeScaffold(
      leading: serviceBackToHome(context),
      title: _order == null ? 'Review bill payment' : 'Payment status',
      titleStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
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
                color: status == 'FAILED'
                    ? Brand.error
                    : status == 'SUCCEEDED'
                    ? Brand.success
                    : Brand.primary,
                size: 48,
              ),
              const SizedBox(height: 12),
              Text(
                switch (status) {
                  'SUCCEEDED' => 'Payment completed',
                  'FAILED' => 'Payment unsuccessful',
                  _ =>
                    pending
                        ? 'Payment in progress'
                        : 'Payment status unavailable',
                },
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
                    AiStage(
                      'Order recorded',
                      created == null
                          ? 'Your order is tracked by Bonde.'
                          : 'Recorded $created · local time',
                      complete: true,
                    ),
                    AiStage(
                      'Provider confirmation',
                      status == 'SUCCEEDED'
                          ? 'Delivery confirmed by the provider.${confirmed == null ? '' : ' $confirmed · local time'}'
                          : status == 'FAILED'
                          ? 'The provider did not complete this payment.'
                          : pending
                          ? 'Waiting for the provider. Leaving this screen will not cancel the order.'
                          : 'Refresh to check the current provider status.',
                      complete: status == 'SUCCEEDED',
                      failed: status == 'FAILED',
                    ),
                  ],
                ),
              ),
            ],
            AiPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${q['name']}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ServiceDetailField('Beneficiary', '${q['beneficiary']}'),
                  if (q['beneficiaryName'] != null)
                    ServiceDetailField(
                      'Account name',
                      '${q['beneficiaryName']}',
                    ),
                  ServiceDetailField('Contact phone', '${q['phone']}'),
                  const Divider(color: Brand.outline, height: 24),
                  ServiceDetailField(
                    'Amount',
                    chatMoney('${q['amount']}', 'NGN'),
                  ),
                  ServiceDetailField('Fee', chatMoney('${q['fee']}', 'NGN')),
                  ServiceDetailField(
                    'Total',
                    chatMoney('${q['total']}', 'NGN'),
                    emphasis: true,
                  ),
                ],
              ),
            ),
            Text(
              _order == null
                  ? 'Payment will use your wallet. AI credits are separate. Every purchase needs your approval; reminders never authorize a payment.'
                  : 'Wallet-funded bill payment. AI credits are separate; reminders never authorize another payment.',
              style: const TextStyle(
                fontSize: 12,
                color: Brand.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            if (_error != null)
              ServiceReadState(
                title: _order == null
                    ? 'Payment could not be confirmed'
                    : 'Could not update payment',
                detail:
                    '$_error${_order == null ? '' : ' The last recorded status is shown.'}',
                error: true,
              ),
            if (_order == null)
              BondeButton.primary(
                onPressed: _busy ? null : _buy,
                label: 'Approve and pay',
                isLoading: _busy,
                showProcessing: false,
              )
            else ...[
              AiPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ServiceStatusBadge(status),
                    ),
                    const SizedBox(height: 12),
                    Text(switch (status) {
                      'SUCCEEDED' =>
                        'Purchase successful. The provider confirmed delivery.',
                      'FAILED' =>
                        'Purchase failed. Your reserved funds have been returned.',
                      _ =>
                        pending
                            ? 'Awaiting provider confirmation. Funds are reserved. This order will continue if you leave this screen.'
                            : 'The current provider status is unavailable. Refresh before taking further action.',
                    }),
                    const SizedBox(height: 12),
                    ServiceDetailField(
                      'Order',
                      '${_order!['id']}',
                      selectable: true,
                    ),
                    if (created != null)
                      ServiceDetailField('Created · local time', created),
                    if (confirmed != null)
                      ServiceDetailField('Updated · local time', confirmed),
                    if (status == 'SUCCEEDED' &&
                        _order!['rechargeToken'] is String &&
                        (_order!['rechargeToken'] as String).isNotEmpty) ...[
                      const Divider(color: Brand.outline, height: 24),
                      const Text(
                        'Prepaid token',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        _order!['rechargeToken'] as String,
                        style: const TextStyle(
                          fontFamilyFallback: ['Inter'],
                          fontSize: 16,
                        ),
                      ),
                    ],
                    if (_order!['providerTransactionId'] != null)
                      ServiceDetailField(
                        'Receipt',
                        '${_order!['providerTransactionId']}',
                        selectable: true,
                      ),
                  ],
                ),
              ),
              if (status != 'SUCCEEDED' && status != 'FAILED')
                BondeButton.outlined(
                  onPressed: _refreshing ? null : _refresh,
                  label: _refreshing ? 'Refreshing status…' : 'Refresh status',
                ),
              if (status == 'SUCCEEDED')
                BondeButton.outlined(
                  onPressed: _reminded || _reminding ? null : _remind,
                  label: _reminding
                      ? 'Setting reminder…'
                      : _reminded
                      ? 'Reminder scheduled'
                      : 'Set payment reminder',
                ),
              if (_reminderLabel != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      'Reminder scheduled for $_reminderLabel. No payment is authorized.',
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
