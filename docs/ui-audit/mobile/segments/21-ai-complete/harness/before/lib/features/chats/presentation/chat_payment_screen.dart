import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/error_view.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:bonde/features/profile/data/delivery_address.dart';
import '../../profile/presentation/address_form_sheet.dart';
import '../data/chat_models.dart';
import '../data/chats_repository.dart';
import '../data/payment_preview.dart';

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
  DeliveryAddress? _address;
  String _recipientName = '', _recipientPhone = '';
  bool _requiresDelivery = true, _confirmed = false;
  int _generation = 0;
  bool get _oneTimeAddress => _payment?['oneTimeAddress'] == true;
  bool get _deliveryReady =>
      _address?.isComplete == true &&
      _recipientName.isNotEmpty &&
      _recipientPhone.isNotEmpty;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final generation = ++_generation;
    setState(() {
      _confirmed = false;
      _payment = null;
      _error = null;
    });
    try {
      final payment = await widget.repository.paymentInstructions(
        widget.chatId,
        widget.messageId,
        widget.product.id,
      );
      final cards = await (widget.cardsRepository ?? getIt<CardsRepository>())
          .list(pageSize: 100, filter: 'effectiveStatus:ACTIVE');
      if (mounted && generation == _generation) {
        final rawAddress = payment['deliveryAddress'];
        final address = rawAddress == null
            ? null
            : DeliveryAddress.fromJson(
                Map<String, dynamic>.from(rawAddress as Map),
              );
        final recipient = payment['recipient'] as Map?;
        setState(() {
          _address = address;
          _recipientName = (recipient?['name'] as String? ?? '').trim();
          _recipientPhone = (recipient?['phone'] as String? ?? '').trim();
          _requiresDelivery =
              payment['requiresDelivery'] as bool? ??
              widget.product.requiresDelivery ??
              (widget.product.preview == null ||
                  widget.product.preview!.mode == PaymentPreviewMode.retail);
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
      if (mounted && generation == _generation) {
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
              if (_requiresDelivery) ...[
                Text(
                  'Delivery details',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (_address == null)
                  const Text('Add a delivery address to continue.')
                else ...[
                  if (_oneTimeAddress)
                    const Text('One-time address for this purchase.'),
                  Text(_recipientName),
                  Text(_recipientPhone),
                  Text(_address!.formatted),
                ],
                TextButton(
                  onPressed: () async {
                    final result = await showAddressFormSheet(
                      context,
                      existing: _address,
                      checkout: (
                        chatId: widget.chatId,
                        messageId: widget.messageId,
                        itemId: widget.product.id,
                      ),
                    );
                    if (result != null && mounted) await _load();
                  },
                  child: Text(
                    _address == null || _address!.id == null
                        ? 'Add delivery address'
                        : 'Edit delivery address',
                  ),
                ),
                if (_recipientName.isEmpty || _recipientPhone.isEmpty) ...[
                  const Text(
                    'Add your name and phone number to your profile for deliveries.',
                  ),
                  TextButton(
                    onPressed: () async {
                      await context.push('${AppRoutes.profile}/edit');
                      if (mounted) await _load();
                    },
                    child: const Text('Update recipient details'),
                  ),
                ],
                if (_address != null)
                  TextButton.icon(
                    onPressed: () async {
                      try {
                        await Clipboard.setData(
                          ClipboardData(
                            text: [
                              _recipientName,
                              _recipientPhone,
                              _address!.formatted,
                            ].where((s) => s.isNotEmpty).join('\n'),
                          ),
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Delivery address copied.'),
                            ),
                          );
                        }
                      } catch (_) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Could not copy the address. Please try again.',
                              ),
                            ),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.copy),
                    label: const Text('Copy delivery address'),
                  ),
                if (_confirmed)
                  const Text('Delivery details confirmed')
                else
                  FilledButton(
                    onPressed: _deliveryReady
                        ? () => setState(() => _confirmed = true)
                        : null,
                    child: const Text('Confirm delivery details'),
                  ),
                const Text(
                  'Use these delivery details at merchant checkout. Saving an address here also offers it for future purchases.',
                ),
                const SizedBox(height: 20),
              ],
              if (!_requiresDelivery || _confirmed) ...[
                for (final card in _cards)
                  ListTile(
                    title: Text(card.name),
                    subtitle: Text(
                      'Available: ${card.balance} ${card.currency}',
                    ),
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
            ],
          ),
  );
}
