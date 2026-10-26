import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/di.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../../../core/widgets/error_view.dart';
import '../../cards/data/cards_repository.dart';
import '../data/chat_models.dart';
import '../data/chats_repository.dart';

/// Provider-confirmed purchases happen at the merchant using a funded card.
class ChatPaymentScreen extends StatefulWidget {
  const ChatPaymentScreen({
    super.key,
    required this.chatId,
    required this.messageId,
    required this.product,
    required this.repository,
    this.cardsRepository,
  });
  final String chatId, messageId;
  final ChatProduct product;
  final ChatsRepository repository;
  final CardsRepository? cardsRepository;
  @override
  State<ChatPaymentScreen> createState() => _ChatPaymentScreenState();
}

class _ChatPaymentScreenState extends State<ChatPaymentScreen> {
  Map<String, dynamic>? _payment;
  List<({String id, String name, String balance, String currency})> _cards = [];
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final payment = await widget.repository.paymentInstructions(
        widget.chatId,
        widget.messageId,
        widget.product.id,
      );
      final cards = await (widget.cardsRepository ?? getIt<CardsRepository>())
          .list(pageSize: 100, filter: 'effectiveStatus:ACTIVE');
      if (mounted) {
        setState(() {
          _payment = payment;
          _error = null;
          _cards = cards.items
              .where(
                (card) =>
                    !card.isExpired &&
                    !card.isRetired &&
                    card.effectiveStatus != 'REVIEW' &&
                    card.currency == payment['currency'],
              )
              .map(
                (card) => (
                  id: card.id,
                  name: card.cardName,
                  balance: card.balance,
                  currency: card.currency,
                ),
              )
              .toList();
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not load this approved purchase.');
      }
    }
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Prepare your card',
    body: _error != null
        ? ErrorView(message: _error!, onRetry: _load)
        : _payment == null
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                '${_payment!['merchant']} · ${_payment!['amount']} ${_payment!['currency']}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              Text(_payment!['instructions'] as String),
              const SizedBox(height: 20),
              for (final card in _cards)
                ListTile(
                  title: Text(card.name),
                  subtitle: Text('Available: ${card.balance} ${card.currency}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    await context.push(AppRoutes.cardDetail.withArg(card.id));
                    if (mounted) await _load();
                  },
                ),
              FilledButton(
                onPressed: () async {
                  await context.push(AppRoutes.createCard);
                  if (mounted) await _load();
                },
                child: const Text('Create a virtual card'),
              ),
              const Text(
                'Allocate enough funds, open the secure card details, and enter them at the merchant checkout. Your activity updates after provider confirmation.',
              ),
            ],
          ),
  );
}
