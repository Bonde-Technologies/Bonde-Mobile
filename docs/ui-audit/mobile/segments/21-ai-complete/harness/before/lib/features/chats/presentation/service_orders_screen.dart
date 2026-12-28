import 'package:flutter/material.dart';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import '../data/chat_models.dart';
import '../data/chats_repository.dart';
import 'service_purchase_screen.dart';
import 'subscription_reminders_screen.dart';

/// Purchase management stays available after AI credits are exhausted.
class ServiceOrdersScreen extends StatefulWidget {
  const ServiceOrdersScreen({super.key, this.repository, this.orderId});
  final ChatsRepository? repository;
  final String? orderId;
  @override
  State<ServiceOrdersScreen> createState() => _ServiceOrdersScreenState();
}

class _ServiceOrdersScreenState extends State<ServiceOrdersScreen> {
  late final _repository =
      widget.repository ?? ChatsRepository(getIt<ApiClient>());
  late Future<List<Map<String, dynamic>>> _orders = _load();
  String? _error;
  bool _busy = false;
  Future<List<Map<String, dynamic>>> _load() async => widget.orderId == null
      ? _repository.serviceOrders()
      : [await _repository.serviceOrder(widget.orderId!)];
  Future<void> _renew(Map<String, dynamic> order) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final quote = await _repository.renewalQuote(order['id'] as String);
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) =>
              ServicePurchaseScreen(quote: quote, repository: _repository),
        ),
      );
      if (mounted) {
        setState(() {
          _orders = _load();
        });
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is ApiFailure
              ? error.message
              : 'Could not prepare a current renewal quote.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Subscriptions and purchases',
    actions: [
      IconButton(
        tooltip: 'Subscription reminders',
        icon: const Icon(Icons.event_outlined),
        onPressed: () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) =>
                SubscriptionRemindersScreen(repository: _repository),
          ),
        ),
      ),
    ],
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _orders,
      builder: (context, snapshot) {
        if (!snapshot.hasData && !snapshot.hasError) {
          return const Center(child: CircularProgressIndicator());
        }
        return RefreshIndicator(
          onRefresh: () async {
            final next = _load();
            setState(() {
              _orders = next;
              _error = null;
            });
            await next;
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            children: [
              if (_error != null) Text(_error!),
              if (snapshot.hasError)
                const Text('Could not load purchases. Pull down to retry.'),
              if (snapshot.hasData && snapshot.data!.isEmpty)
                const Text('No bill purchases yet.'),
              for (final order in snapshot.data ?? <Map<String, dynamic>>[])
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${(order['quote'] as Map)['name']}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text('${(order['quote'] as Map)['beneficiary']}'),
                        Text(
                          '${order['status']} · ${chatMoney('${(order['quote'] as Map)['total']}', 'NGN')}',
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) => ServicePurchaseScreen(
                                quote: Map<String, dynamic>.from(
                                  order['quote'] as Map,
                                ),
                                repository: _repository,
                                existingOrder: order,
                              ),
                            ),
                          ),
                          child: const Text('View receipt and status'),
                        ),
                        if (order['status'] == 'SUCCEEDED')
                          TextButton(
                            onPressed: _busy ? null : () => _renew(order),
                            child: const Text('Review repeat purchase'),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
}
