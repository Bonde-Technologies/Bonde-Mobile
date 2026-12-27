import 'package:flutter/material.dart';
import '../../../core/di/di.dart';
import '../../../core/errors/api_failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../data/chat_models.dart';
import '../data/chats_repository.dart';
import 'ai_account_scope.dart';
import 'ai_action_owner.dart';
import 'service_purchase_screen.dart';
import 'subscription_reminders_screen.dart';
import 'widgets/ai_checkout_widgets.dart';
import 'widgets/service_order_widgets.dart';

/// Purchase management stays available after AI credits are exhausted.
class ServiceOrdersScreen extends StatelessWidget {
  const ServiceOrdersScreen({super.key, this.repository, this.orderId});
  final ChatsRepository? repository;
  final String? orderId;
  @override
  Widget build(BuildContext context) => AiAccountScope(
    page: true,
    child: _ServiceOrdersScreenBody(repository: repository, orderId: orderId),
  );
}

class _ServiceOrdersScreenBody extends StatefulWidget {
  const _ServiceOrdersScreenBody({this.repository, this.orderId});
  final ChatsRepository? repository;
  final String? orderId;
  @override
  State<_ServiceOrdersScreenBody> createState() => _ServiceOrdersScreenState();
}

class _ServiceOrdersScreenState extends State<_ServiceOrdersScreenBody> {
  late final _repository =
      widget.repository ?? ChatsRepository(getIt<ApiClient>());
  late Future<List<Map<String, dynamic>>> _orders = _load();
  String? _error;
  bool _busy = false, _opening = false;

  @override
  void didUpdateWidget(covariant _ServiceOrdersScreenBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.orderId != widget.orderId) {
      _error = null;
      _orders = _load();
    }
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final id = widget.orderId;
    final orders = id == null
        ? await _repository.serviceOrders()
        : [await _repository.serviceOrder(id)];
    if (id != null && (orders.single['id'] != id)) {
      throw const FormatException('Selected order identity does not match');
    }
    if (orders.any((order) => order['quote'] is! Map)) {
      throw const FormatException('Order quote is unavailable');
    }
    return orders;
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    final next = _load();
    setState(() {
      _orders = next;
      _error = null;
    });
    try {
      await next;
    } catch (_) {
      /* FutureBuilder owns read errors. */
    }
  }

  Future<void> _open(Widget child) async {
    if (!mounted || _opening || _busy) return;
    final owner = AiActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    final lease = AiSessionLease(context);
    setState(() => _opening = true);
    try {
      await owner.navigate(
        () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) =>
                AiAccountScope(page: true, lease: lease, child: child),
          ),
        ),
      );
      if (owner.active) await _refresh();
    } finally {
      owner.dispose();
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<void> _renew(Map<String, dynamic> order) async {
    if (!mounted || _busy || _opening) return;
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
      final lease = AiSessionLease(context);
      final quote = await _repository.renewalQuote(order['id'] as String);
      if (!owner.active) return;
      await owner.navigate(
        () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => AiAccountScope(
              page: true,
              lease: lease,
              child: ServicePurchaseScreen(
                quote: quote,
                repository: _repository,
              ),
            ),
          ),
        ),
      );
      if (owner.active) await _refresh();
    } catch (error) {
      if (owner.active) {
        setState(
          () => _error = error is ApiFailure
              ? error.message
              : 'Could not prepare a current renewal quote. Please retry.',
        );
      }
    } finally {
      owner.dispose();
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<List<Map<String, dynamic>>>(
    future: _orders,
    builder: (context, snapshot) {
      // An order link is a detail destination, rather than a one-row history.
      if (widget.orderId != null &&
          snapshot.connectionState == ConnectionState.done &&
          snapshot.hasData) {
        final order = snapshot.data!.single;
        return ServicePurchaseScreen(
          key: ValueKey(order['id']),
          quote: Map<String, dynamic>.from(order['quote'] as Map),
          repository: _repository,
          existingOrder: order,
        );
      }
      return BondeScaffold(
        leading: serviceBackToHome(context),
        title: widget.orderId == null ? 'Purchases' : 'Payment status',
        titleStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        actions: widget.orderId == null
            ? [
                IconButton(
                  tooltip: 'Subscription reminders',
                  icon: const Icon(Icons.event_outlined),
                  onPressed: _busy || _opening
                      ? null
                      : () => _open(
                          SubscriptionRemindersScreen(repository: _repository),
                        ),
                ),
              ]
            : const [],
        body: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              if (widget.orderId == null) ...[
                const Text(
                  'Bills and purchases',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Wallet-funded bill payments. Subscription reminders are managed separately.',
                  style: TextStyle(color: Brand.onSurfaceVariant, fontSize: 14),
                ),
                const SizedBox(height: 20),
              ],
              if (_error != null)
                ServiceReadState(
                  title: 'Could not prepare purchase',
                  detail: _error!,
                  error: true,
                ),
              if (snapshot.connectionState == ConnectionState.waiting)
                const ServiceReadState(
                  title: 'Loading purchases…',
                  detail: 'Getting the latest recorded payment status.',
                  loading: true,
                )
              else if (snapshot.hasError)
                ServiceReadState(
                  title: 'Could not load purchases',
                  detail:
                      'Your recorded purchases have not changed. Try again to load their status.',
                  error: true,
                  onRetry: _refresh,
                )
              else if (snapshot.data?.isEmpty ?? true)
                const ServiceReadState(
                  title: 'No bill purchases yet.',
                  detail:
                      'Approved bill payments and their provider status will appear here.',
                )
              else
                for (final order in snapshot.data!) _orderCard(context, order),
            ],
          ),
        ),
      );
    },
  );

  Widget _orderCard(BuildContext context, Map<String, dynamic> order) {
    final q = Map<String, dynamic>.from(order['quote'] as Map);
    final created = serviceDate(context, order['createdAt']);
    return AiPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${q['name']}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: ServiceStatusBadge(order['status']),
          ),
          const SizedBox(height: 10),
          ServiceDetailField('Beneficiary', '${q['beneficiary']}'),
          ServiceDetailField(
            'Total',
            chatMoney('${q['total']}', 'NGN'),
            emphasis: true,
          ),
          if (created != null)
            ServiceDetailField('Created · local time', created),
          const SizedBox(height: 12),
          OutlinedButton(
            style: aiPrimaryStyle(),
            onPressed: _busy || _opening
                ? null
                : () => _open(
                    ServicePurchaseScreen(
                      quote: q,
                      repository: _repository,
                      existingOrder: order,
                    ),
                  ),
            child: const Text('View receipt and status'),
          ),
          if (order['status'] == 'SUCCEEDED') ...[
            const SizedBox(height: 8),
            TextButton(
              style: aiPrimaryStyle(),
              onPressed: _busy || _opening ? null : () => _renew(order),
              child: Text(
                _busy ? 'Preparing quote…' : 'Review repeat purchase',
              ),
            ),
          ],
        ],
      ),
    );
  }
}
