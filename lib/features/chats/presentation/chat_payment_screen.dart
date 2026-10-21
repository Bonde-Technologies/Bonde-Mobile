import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../core/di/di.dart';
import '../../../core/errors/api_failure.dart';
import '../../../core/services/ui_feedback_service.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/bonde_back_button.dart';
import '../../../core/widgets/bonde_button.dart';
import '../../../core/widgets/bonde_page_skeleton.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../../../core/widgets/bonde_snackbar.dart';
import '../../cards/data/card_access.dart';
import '../../cards/data/card_models.dart';
import '../../cards/data/cards_repository.dart';
import '../../cards/presentation/widgets/agent_card_widget.dart';
import '../../cards/presentation/widgets/card_availability_notice.dart';
import '../data/chat_checkout.dart';
import '../data/chat_models.dart';
import '../data/chats_repository.dart';
import 'widgets/chat_product_card.dart';
import 'widgets/payment_preview_details.dart';

/// Resumes the same server checkout after a lost response. No local timer can
/// mark a payment paid, close a card, or fabricate a receipt.
class ChatPaymentScreen extends StatefulWidget {
  const ChatPaymentScreen({
    super.key,
    required this.chatId,
    required this.messageId,
    required this.product,
    required this.repository,
    this.cardsRepository,
    this.resume = false,
  });
  final String chatId, messageId;
  final ChatProduct product;
  final ChatsRepository repository;
  final CardsRepository? cardsRepository;
  final bool resume;
  @override
  State<ChatPaymentScreen> createState() => _ChatPaymentScreenState();
}

class _ChatPaymentScreenState extends State<ChatPaymentScreen> {
  String _method = 'ONE_TIME', _phase = 'method';
  bool _busy = false, _loadingCards = false, _cardsFailed = false;
  bool _presentedSuccess = false, _restoreFailed = false;
  bool _restoring = false;
  final List<({CardDto card, CardVariant variant})> _cards = [];
  CardDto? _selected;
  ChatCheckout? _checkout;
  Timer? _poll;
  String? _error;
  bool _transactionLimit = false;
  ChatProduct get product => widget.product;
  @override
  void initState() {
    super.initState();
    _restoring = widget.resume;
    if (widget.resume) _restore();
  }

  Future<void> _restore() async {
    setState(() {
      _busy = true;
    });
    try {
      final result = await widget.repository.checkoutStatus(
        widget.chatId,
        widget.messageId,
        product.id,
      );
      if (!mounted) return;
      setState(() {
        _checkout = result;
        _method = result.method;
        _phase = 'checkout';
        _busy = false;
        _restoring = false;
      });
      await _received();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
      });
      if (e is! ApiFailure || e.statusCode != 404) {
        setState(() {
          _restoreFailed = true;
          _phase = 'checkout';
          _failed(e);
        });
      }
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  void _feedback(String message, {bool error = false}) =>
      getIt<UiFeedbackService>().showSnackBar(
        message,
        type: error ? FeedbackType.error : FeedbackType.info,
      );
  void _failed(Object error) {
    _transactionLimit =
        _method == 'EXISTING' &&
        _selected != null &&
        error is ApiFailure &&
        error.message == 'This purchase exceeds the card spending limit';
    _error = error is ApiFailure
        ? error.message
        : 'Could not connect to Bonde. Please try again.';
    _feedback(_error!, error: true);
  }

  Future<void> _continue() async {
    setState(() {
      _phase = _method == 'ONE_TIME' ? 'oneTime' : 'existing';
    });
    if (_method == 'EXISTING') await _loadCards();
  }

  Future<void> _loadCards() async {
    if (_loadingCards) return;
    setState(() {
      _loadingCards = true;
      _cardsFailed = false;
    });
    try {
      final repo = widget.cardsRepository ?? getIt<CardsRepository>();
      final cards = <CardDto>[];
      for (var page = 1; ; page++) {
        final response = await repo.list(
          page: page,
          pageSize: 100,
          filter: 'status:ACTIVE',
        );
        cards.addAll(
          response.items.where(
            (card) =>
                card.status == CardStatus.active &&
                (card.expirationDate == null ||
                    card.expirationDate!.isAfter(DateTime.now())),
          ),
        );
        if (response.items.length < 100 || page * 100 >= response.total) break;
      }
      final rows = await Future.wait(
        cards.map(
          (card) async => (
            card: card,
            variant: cardVariantFromLocks(await repo.locks(card.id)),
          ),
        ),
      );
      if (!mounted) return;
      setState(() {
        _cards
          ..clear()
          ..addAll(rows);
        _loadingCards = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingCards = false;
        _cardsFailed = true;
        _failed(e);
      });
    }
  }

  Future<void> _start() async {
    if (_busy || (_method == 'EXISTING' && _selected == null)) return;
    _poll?.cancel();
    setState(() {
      _busy = true;
      _error = null;
      _transactionLimit = false;
      _phase = 'checkout';
    });
    try {
      final result = await widget.repository.startCheckout(
        widget.chatId,
        widget.messageId,
        product.id,
        method: _method,
        cardId: _method == 'EXISTING' ? _selected?.id : null,
      );
      if (!mounted) return;
      setState(() {
        _checkout = result;
        _busy = false;
      });
      await _received();
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _failed(e);
        });
      }
    }
  }

  Future<void> _refresh({bool cancel = false}) async {
    if (_busy) return;
    _poll?.cancel();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = cancel
          ? await widget.repository.cancelCheckout(
              widget.chatId,
              widget.messageId,
              product.id,
            )
          : await widget.repository.checkoutStatus(
              widget.chatId,
              widget.messageId,
              product.id,
            );
      if (!mounted) return;
      setState(() {
        _checkout = result;
        _busy = false;
      });
      if (cancel && !result.terminal) {
        _feedback('Cancellation requested. Waiting for confirmation.');
      }
      await _received();
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _failed(e);
        });
      }
    }
  }

  Future<void> _received() async {
    final result = _checkout!;
    if (result.success && !_presentedSuccess) {
      _presentedSuccess = true;
      final receipt = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        isDismissible: false,
        enableDrag: false,
        backgroundColor: Colors.transparent,
        builder: (_) =>
            PurchaseCompletedSheet(checkout: result, product: product),
      );
      if (mounted) {
        Navigator.pop(context, receipt == true ? result.transactionId : 'done');
      }
    } else if (!result.terminal && mounted) {
      _poll = Timer(const Duration(seconds: 3), () {
        if (mounted) _refresh();
      });
    }
  }

  Future<void> _back() async {
    if (_busy) return;
    if (_phase == 'oneTime' || _phase == 'existing') {
      setState(() {
        _phase = 'method';
        _error = null;
      });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: BondeScaffold(
      title: 'Payment',
      leading: Center(child: BondeBackButton(onPressed: _back)),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_phase == 'method')
              BondeButton.primary(
                label: 'Continue',
                onPressed: _busy ? null : _continue,
              )
            else if (_phase == 'oneTime')
              BondeButton.primary(
                label: 'Create card & continue',
                onPressed: _busy ? null : _start,
              )
            else if (_phase == 'existing')
              BondeButton.primary(
                label: 'Continue with selected card',
                onPressed: _selected == null || _busy ? null : _start,
              )
            else if (_error != null)
              BondeButton.primary(
                label: _checkout == null && !_restoreFailed
                    ? 'Try again'
                    : 'Check payment status',
                onPressed: _busy
                    ? null
                    : () => _checkout == null && !_restoreFailed
                          ? _start()
                          : _refresh(),
              )
            else if (_checkout?.terminal == true)
              BondeButton.primary(
                label: 'Back to chat',
                onPressed: () => Navigator.pop(context),
              ),
            if (_checkout?.terminal != true) ...[
              const SizedBox(height: 10),
              Theme(
                data: Theme.of(context).copyWith(
                  outlinedButtonTheme: OutlinedButtonThemeData(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: _phase == 'checkout' && _checkout != null
                          ? Brand.error
                          : null,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                child: BondeButton.outlined(
                  label: _phase == 'checkout' && _checkout != null
                      ? 'Cancel purchase'
                      : 'Back to chat',
                  onPressed: _busy
                      ? null
                      : () => _phase == 'checkout' && _checkout != null
                            ? _refresh(cancel: true)
                            : Future<void>.sync(() => Navigator.pop(context)),
                ),
              ),
            ],
          ],
        ),
      ),
      body: _restoring
          ? const BondePageSkeleton()
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Image.asset(
                      'assets/icons/chat/payment_image.png',
                      width: 88,
                      height: 88,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    _phase == 'checkout' ? _checkoutTitle : 'Preparing payment',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _phase == 'checkout'
                        ? 'Secure checkout with ${product.merchant}'
                        : 'Preparing your payment',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Brand.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_transactionLimit && _selected != null) ...[
                    CardAvailabilityNotice(
                      status: const CardAvailability('TRANSACTION_LIMIT'),
                      cardId: _selected!.id,
                      onReturn: () {
                        setState(() {
                          _transactionLimit = false;
                          _phase = 'existing';
                          _selected = null;
                        });
                        _loadCards();
                      },
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (_phase == 'method') ...[
                    _panel(
                      child: const Text(
                        'Choose how to pay',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Brand.primary, fontSize: 12),
                      ),
                      tinted: true,
                    ),
                    const SizedBox(height: 20),
                  ],
                  _panel(
                    child: ChatProductHeader(product: product, compact: true),
                  ),
                  const SizedBox(height: 24),
                  if (_phase == 'method') ...[
                    const Text(
                      'Payment method',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _option(
                      'ONE_TIME',
                      'Create a one-time card',
                      'Automatically create a card specifically for this purchase.',
                    ),
                    const SizedBox(height: 10),
                    _option(
                      'EXISTING',
                      'Use an existing card',
                      'Choose from your existing Agent Cards.',
                    ),
                  ] else if (_phase == 'oneTime') ...[
                    _panel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'One-time Agent Card',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 16),
                          PaymentDetailRow(
                            'Card name',
                            '${product.merchant} purchase',
                          ),
                          PaymentDetailRow(
                            'Allowed merchant',
                            product.merchant,
                          ),
                          PaymentDetailRow(
                            'Maximum spending limit',
                            chatMoney(
                              product.authorizedLimit ?? product.amount,
                              product.currency,
                            ),
                          ),
                          const PaymentDetailRow('Usage limit', '1'),
                          const SizedBox(height: 8),
                          const Text(
                            'Created for this purchase and closed after a successful payment.',
                            style: TextStyle(
                              color: Brand.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else if (_phase == 'existing') ...[
                    const Text(
                      'Choose an Agent Card',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    if (_loadingCards)
                      const Center(child: CircularProgressIndicator())
                    else if (_cardsFailed)
                      BondeButton.outlined(
                        label: 'Retry loading cards',
                        onPressed: _loadCards,
                      )
                    else if (_cards.isEmpty)
                      const Text(
                        'No active cards are available. Go back and create a one-time card.',
                        style: TextStyle(color: Brand.onSurfaceVariant),
                      )
                    else
                      for (final row in _cards)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Semantics(
                                selected: _selected?.id == row.card.id,
                                button: true,
                                label:
                                    'Select ${row.card.cardName}, ending ${row.card.cardNumberLast4}',
                                child: Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(24),
                                    border: Border.all(
                                      color: _selected?.id == row.card.id
                                          ? Brand.primary
                                          : Colors.transparent,
                                      width: 2,
                                    ),
                                  ),
                                  child: AgentCardWidget(
                                    card: row.card,
                                    variant: row.variant,
                                    onTap: _busy
                                        ? null
                                        : () => setState(() {
                                            _selected = row.card;
                                          }),
                                  ),
                                ),
                              ),
                              if (_selected?.id == row.card.id)
                                const Text(
                                  'Selected',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Brand.primary),
                                ),
                            ],
                          ),
                        ),
                  ] else ...[
                    _panel(
                      child: Column(
                        children: [
                          _timeline(
                            'Product confirmed',
                            '${product.title} • ${product.price}',
                            done: true,
                          ),
                          _line(),
                          _timeline(
                            'Agent Card ready',
                            _checkout?.cardLast4 == null
                                ? (_method == 'ONE_TIME'
                                      ? 'Creating your one-time card'
                                      : 'Checking selected card')
                                : 'Card ending ${_checkout!.cardLast4}',
                            done: _checkout?.cardId != null,
                          ),
                          _line(),
                          _timeline(
                            'Attempting checkout',
                            _error != null
                                ? 'Awaiting status confirmation'
                                : _checkout?.status == 'FAILED'
                                ? 'Payment failed'
                                : 'Submitting secure payment',
                            done: _checkout?.success == true,
                            current: _checkout?.terminal != true,
                          ),
                          _line(),
                          _timeline(
                            'Order confirmation',
                            _checkout?.status == 'CANCELLED'
                                ? 'Purchase cancelled'
                                : _checkout?.success == true
                                ? 'Confirmed by ${product.merchant}'
                                : 'Waiting for ${product.merchant}',
                            done: _checkout?.success == true,
                          ),
                        ],
                      ),
                    ),
                    if (_busy)
                      const Padding(
                        padding: EdgeInsets.all(20),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                  ],
                ],
              ),
            ),
    ),
  );
  String get _checkoutTitle => switch (_checkout?.status) {
    'SUCCESS' => 'Purchase completed',
    'FAILED' => 'Payment failed',
    'CANCELLED' => 'Purchase cancelled',
    _ => _error != null ? 'Payment needs attention' : 'Completing checkout',
  };
  Widget _option(String value, String title, String subtitle) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: _busy
          ? null
          : () => setState(() {
              _method = value;
            }),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Brand.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _method == value ? Brand.primary : Brand.outline,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              _method == value
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
              color: _method == value ? Brand.primary : Brand.onSurfaceVariant,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Brand.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
  Widget _line() => Align(
    alignment: Alignment.centerLeft,
    child: Container(
      margin: const EdgeInsets.only(left: 7, top: 4, bottom: 4),
      width: 1,
      height: 24,
      color: Brand.outline,
    ),
  );
  Widget _timeline(
    String title,
    String subtitle, {
    bool done = false,
    bool current = false,
  }) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done
              ? Brand.success
              : current
              ? Brand.primary
              : Brand.onSurfaceVariant,
        ),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(
                color: Brand.onSurfaceVariant,
                fontSize: 11,
              ),
            ),
            if (current && _error == null)
              const Text(
                'In progress',
                style: TextStyle(color: Brand.primary, fontSize: 10),
              ),
          ],
        ),
      ),
    ],
  );
}

Widget _panel({required Widget child, bool tinted = false}) => Container(
  padding: const EdgeInsets.all(16),
  decoration: BoxDecoration(
    color: tinted
        ? Brand.primary.withValues(alpha: .12)
        : Brand.surfaceContainer,
    borderRadius: BorderRadius.circular(tinted ? 20 : 18),
    border: tinted
        ? Border.all(color: Brand.primary.withValues(alpha: .3))
        : null,
  ),
  child: child,
);

class PurchaseCompletedSheet extends StatelessWidget {
  const PurchaseCompletedSheet({
    super.key,
    required this.checkout,
    required this.product,
  });
  final ChatCheckout checkout;
  final ChatProduct product;
  Future<void> _copy() async {
    try {
      await Clipboard.setData(ClipboardData(text: checkout.transactionId));
      getIt<UiFeedbackService>().showSnackBar('Transaction ID copied');
    } catch (_) {
      getIt<UiFeedbackService>().showSnackBar(
        'Could not copy the transaction ID',
        type: FeedbackType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .9,
      ),
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Brand.surfaceContainer,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                tooltip: 'Close purchase summary',
                onPressed: () => Navigator.pop(context, false),
                icon: const Icon(Icons.close, size: 18),
              ),
            ),
            Image.asset(
              'assets/icons/chat/payment_success.png',
              width: BondeMetrics.sheetIconSize(context),
              height: BondeMetrics.sheetIconSize(context),
            ),
            const SizedBox(height: 16),
            const Text(
              'Purchase completed',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'Your ${product.title} purchase was completed successfully with ${checkout.merchant}.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Brand.onSurfaceVariant,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            const Divider(color: Brand.outline),
            const SizedBox(height: 10),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Purchase activity',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 16),
            PaymentDetailRow('Merchant', checkout.merchant),
            PaymentDetailRow(
              'Total paid',
              chatMoney(checkout.amount, checkout.currency),
              total: true,
            ),
            if (checkout.completedAt != null)
              PaymentDetailRow(
                'Date',
                DateFormat.yMMMd().add_jm().format(
                  checkout.completedAt!.toLocal(),
                ),
              ),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Transaction ID',
                    style: TextStyle(
                      color: Brand.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ),
                Flexible(
                  child: Text(
                    checkout.transactionId,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                IconButton(
                  tooltip: 'Copy transaction ID',
                  onPressed: _copy,
                  icon: const Icon(Icons.copy, size: 16),
                ),
              ],
            ),
            if (checkout.method == 'ONE_TIME')
              _panel(
                child: Row(
                  children: [
                    const Icon(Icons.credit_card, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'One-time Agent Card',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            checkout.oneTimeClosed
                                ? 'Automatically closed after purchase'
                                : 'Card closure awaiting confirmation',
                            style: const TextStyle(
                              color: Brand.onSurfaceVariant,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            else if (checkout.cardLast4 != null)
              PaymentDetailRow('Card charged', '•••• ${checkout.cardLast4}'),
            const SizedBox(height: 24),
            BondeButton.primary(
              label: 'Done',
              onPressed: () => Navigator.pop(context, false),
            ),
            const SizedBox(height: 8),
            BondeButton.text(
              label: 'View Receipt',
              onPressed: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    ),
  );
}
