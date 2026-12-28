import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/di.dart';
import '../../../core/network/api_client.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../../cards/data/cards_repository.dart';
import '../../profile/data/delivery_address.dart';
import '../../profile/data/profile_repository.dart';
import '../../profile/presentation/address_form_sheet.dart';
import '../data/chat_models.dart';
import '../data/chats_repository.dart';
import '../data/payment_preview.dart';
import 'ai_action_owner.dart';
import 'widgets/ai_checkout_widgets.dart';
import 'widgets/ai_failure_view.dart';
import 'widgets/chat_product_card.dart';

/// Provider-confirmed purchases happen at the merchant using a funded card.
class ChatPaymentScreen extends StatefulWidget {
  const ChatPaymentScreen({
    super.key,
    required this.chatId,
    required this.messageId,
    required this.product,
    required this.repository,
    this.cardsRepository,
    this.profileRepository,
  });
  final String chatId, messageId;
  final ChatProduct product;
  final ChatsRepository repository;
  final CardsRepository? cardsRepository;
  final ProfileRepository? profileRepository;
  @override
  State<ChatPaymentScreen> createState() => _ChatPaymentScreenState();
}

class _ChatPaymentScreenState extends State<ChatPaymentScreen> {
  Map<String, dynamic>? _payment;
  List<
    ({String id, String name, String balance, String currency, String last4})
  >
  _cards = [];
  String? _error;
  DeliveryAddress? _address;
  String _recipientName = '', _recipientPhone = '';
  bool _requiresDelivery = true, _confirmed = false;
  int _generation = 0;
  String? _selectedCard;
  bool _createCard = false, _busy = false;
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
    final lease = AiSessionLease(context);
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
      if (!lease.active) return;
      final cards = await (widget.cardsRepository ?? getIt<CardsRepository>())
          .list(pageSize: 100, filter: 'effectiveStatus:ACTIVE');
      if (lease.active && generation == _generation) {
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
                    (card.effectiveStatus ?? card.status.name.toUpperCase()) ==
                        'ACTIVE' &&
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
                  last4: card.cardNumberLast4,
                ),
              )
              .toList();
        });
      }
    } catch (_) {
      if (lease.active && generation == _generation) {
        setState(() => _error = 'Could not load this approved purchase.');
      }
    }
  }

  Future<void> _chooseAddress() async {
    if (_busy) return;
    final owner = AiActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    setState(() => _busy = true);
    try {
      final addresses =
          await (widget.profileRepository ??
                  ProfileRepository(getIt<ApiClient>()))
              .addresses();
      if (!owner.active) return;
      final selected = await owner.navigate(
        () => showModalBottomSheet<DeliveryAddress>(
          context: context,
          isScrollControlled: true,
          backgroundColor: const Color(0xFF202023),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          builder: (sheet) => SafeArea(
            top: false,
            child: SizedBox(
              height: MediaQuery.sizeOf(sheet).height * .75,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text(
                    'Delivery address',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Choose an address for this purchase. Your profile default stays the same.',
                  ),
                  const SizedBox(height: 16),
                  for (final address in addresses)
                    AiPanel(
                      selected:
                          (address.id != null && address.id == _address?.id) ||
                          (_address != null &&
                              mapEquals(address.toJson(), _address!.toJson())),
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(address.recipientName),
                        subtitle: Text(
                          '${address.recipientPhone}\n${address.formatted}',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: address.isComplete
                            ? () => Navigator.pop(sheet, address)
                            : null,
                      ),
                    ),
                  if (addresses.isEmpty) const Text('No saved addresses yet.'),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => Navigator.pop(
                      sheet,
                      DeliveryAddress.fromJson(const {}),
                    ),
                    child: const Text('Add new address'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      if (!owner.active || selected == null) return;
      if (selected.id == null) {
        final result = await owner.navigate(
          () => showAddressFormSheet(
            context,
            checkout: (
              chatId: widget.chatId,
              messageId: widget.messageId,
              itemId: widget.product.id,
            ),
          ),
        );
        if (!owner.active || result == null) return;
      } else {
        await widget.repository.setItemDeliveryAddress(
          widget.chatId,
          widget.messageId,
          widget.product.id,
          selected.toJson(),
        );
        if (!owner.active) return;
      }
      await _load();
    } catch (_) {
      if (owner.active) {
        setState(
          () => _error = 'Could not update the delivery address. Please retry.',
        );
      }
    } finally {
      owner.dispose();
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _editAddress() async {
    if (_busy) return;
    final owner = AiActionOwner(context);
    try {
      final result = await owner.navigate(
        () => showAddressFormSheet(
          context,
          existing: _address,
          checkout: (
            chatId: widget.chatId,
            messageId: widget.messageId,
            itemId: widget.product.id,
          ),
        ),
      );
      if (owner.active && result != null) await _load();
    } finally {
      owner.dispose();
    }
  }

  Future<void> _continue() async {
    if (_busy || (_requiresDelivery && !_confirmed)) return;
    final owner = AiActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    setState(() => _busy = true);
    try {
      if (_createCard) {
        await owner.navigate(() => context.push<void>(AppRoutes.createCard));
      } else {
        final id = _selectedCard;
        if (id == null || !_cards.any((card) => card.id == id)) return;
        await owner.navigate(
          () => context.push<void>(AppRoutes.cardDetail.withArg(id)),
        );
      }
      if (owner.active) await _load();
    } finally {
      owner.dispose();
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Preparing payment',
    body: _error != null
        ? AiFailureView(message: _error!, onRetry: _load)
        : _payment == null
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(
                  child: Icon(
                    Icons.shield_outlined,
                    color: Brand.primary,
                    size: 44,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Prepare your checkout',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Choose a card and complete checkout on the merchant website.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Brand.onSurfaceVariant, fontSize: 13),
                ),
                const SizedBox(height: 20),
                AiPanel(
                  child: ChatProductHeader(
                    product: widget.product,
                    compact: true,
                  ),
                ),
                AiPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AiStage(
                        'Purchase approved',
                        'Approval is recorded. No merchant charge is confirmed here.',
                        complete: true,
                      ),
                      AiStage(
                        'Delivery details',
                        _requiresDelivery
                            ? (_confirmed
                                  ? 'Confirmed for this purchase.'
                                  : 'Choose and confirm your address below.')
                            : 'Not required for this purchase.',
                        complete: !_requiresDelivery || _confirmed,
                      ),
                      const AiStage(
                        'Merchant checkout',
                        'You enter your card details and approve checkout on the merchant website.',
                      ),
                      const AiStage(
                        'Provider confirmation',
                        'Check activity for the provider-confirmed charge. Approval alone is not a receipt.',
                      ),
                    ],
                  ),
                ),
                if (_requiresDelivery)
                  AiPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Delivery details',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 12),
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
                          onPressed: _busy ? null : _chooseAddress,
                          child: const Text('Choose saved address'),
                        ),
                        TextButton(
                          onPressed: _busy ? null : _editAddress,
                          child: Text(
                            _address == null
                                ? 'Add delivery address'
                                : 'Edit delivery address',
                          ),
                        ),
                        if (_address != null)
                          TextButton.icon(
                            onPressed: () async {
                              final owner = AiActionOwner(context);
                              try {
                                if (owner.active) {
                                  await Clipboard.setData(
                                    ClipboardData(
                                      text:
                                          '$_recipientName\n$_recipientPhone\n${_address!.formatted}',
                                    ),
                                  );
                                  if (context.mounted && owner.active) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Delivery address copied.',
                                        ),
                                      ),
                                    );
                                  }
                                }
                              } catch (_) {
                                if (context.mounted && owner.active) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Could not copy the address. Please try again.',
                                      ),
                                    ),
                                  );
                                }
                              } finally {
                                owner.dispose();
                              }
                            },
                            icon: const Icon(Icons.copy),
                            label: const Text('Copy delivery address'),
                          ),
                        if (!_deliveryReady)
                          const Text(
                            'The recipient name, phone number and complete address are required.',
                          ),
                        if (_confirmed)
                          const Text('Delivery details confirmed')
                        else
                          FilledButton(
                            style: aiPrimaryStyle(),
                            onPressed: _deliveryReady && !_busy
                                ? () => setState(() => _confirmed = true)
                                : null,
                            child: const Text('Confirm delivery details'),
                          ),
                        const Text(
                          'Use these details at merchant checkout. Saving for later is optional.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Brand.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (!_requiresDelivery || _confirmed) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Payment method',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 12),
                  AiPanel(
                    selected: _createCard,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        _createCard
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        color: Brand.primary,
                      ),
                      title: const Text('Create a virtual card'),
                      subtitle: const Text(
                        'Create and fund a new card with limits you choose.',
                      ),
                      onTap: _busy
                          ? null
                          : () => setState(() {
                              _createCard = true;
                              _selectedCard = null;
                            }),
                    ),
                  ),
                  const Text(
                    'Use an existing card',
                    style: TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 12),
                  if (_cards.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 16),
                      child: Text(
                        'No active cards in this purchase currency. Create or fund a suitable card.',
                      ),
                    ),
                  for (final card in _cards)
                    AiPanel(
                      selected: !_createCard && _selectedCard == card.id,
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          !_createCard && _selectedCard == card.id
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                          color: Brand.primary,
                        ),
                        title: Text('${card.name} · •••• ${card.last4}'),
                        subtitle: Text(
                          'Available: ${card.balance} ${card.currency}',
                        ),
                        onTap: _busy
                            ? null
                            : () => setState(() {
                                _selectedCard = card.id;
                                _createCard = false;
                              }),
                      ),
                    ),
                  FilledButton(
                    style: aiPrimaryStyle(),
                    onPressed: !_busy && (_createCard || _selectedCard != null)
                        ? _continue
                        : null,
                    child: Text(
                      _busy
                          ? 'Please wait…'
                          : _createCard
                          ? 'Continue to create card'
                          : 'Continue with selected card',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${_payment!['instructions'] ?? 'Use your funded card at the merchant checkout.'}',
                    style: const TextStyle(
                      color: Brand.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Open the original merchant page to check out. No verified checkout link was supplied for this suggestion.',
                    style: TextStyle(
                      color: Brand.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                if (_requiresDelivery && !_confirmed)
                  Text(
                    '${_payment!['instructions'] ?? ''}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Brand.onSurfaceVariant,
                    ),
                  ),
                TextButton(
                  onPressed: _busy ? null : () => Navigator.maybePop(context),
                  style: TextButton.styleFrom(
                    foregroundColor: Brand.error,
                    backgroundColor: const Color(0xFF421C1F),
                  ),
                  child: const Text('Back to chat'),
                ),
              ],
            ),
          ),
  );
}
