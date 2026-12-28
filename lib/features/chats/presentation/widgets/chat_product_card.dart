import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/bonde_button.dart';
import '../../data/chat_models.dart';
import '../../data/payment_preview.dart';
import 'payment_preview_details.dart';

class ChatProductHeader extends StatelessWidget {
  const ChatProductHeader({
    super.key,
    required this.product,
    this.compact = false,
    this.review = false,
  });
  final ChatProduct product;
  final bool compact;
  final bool review;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final stacked =
          review &&
          (constraints.maxWidth < 280 ||
              MediaQuery.textScalerOf(context).scale(16) > 16 * 1.3);
      final thumbnail = ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: compact ? 48 : (review ? 82 : 64),
          height: compact ? 48 : (review ? 82 : 64),
          color: product.preview?.mode == PaymentPreviewMode.flight
              ? const Color(0xFF0F2547)
              : const Color(0xFFF5F0EB),
          child:
              product.imageUrl != null &&
                  Uri.tryParse(product.imageUrl!)?.scheme == 'https'
              ? Image.network(
                  product.imageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      _PreviewIcon(product.preview?.mode),
                )
              : _PreviewIcon(product.preview?.mode),
        ),
      );
      final details = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            product.merchant,
            style: TextStyle(
              fontFamilyFallback: const ['Inter'],
              color: Brand.onSurfaceVariant,
              fontSize: compact ? 11 : 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            product.title,
            style: TextStyle(
              fontFamilyFallback: const ['Inter'],
              fontSize: compact ? 14 : 16,
              fontWeight: review ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            product.preview?.recurring == true &&
                    product.preview?.recurringAmount != null
                ? recurringPrice(product)
                : product.price,
            style: TextStyle(
              fontFamilyFallback: const ['Inter'],
              fontSize: compact ? 14 : 16,
              fontWeight: review ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
          if (!compact && product.preview?.subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              product.preview!.subtitle!,
              style: const TextStyle(
                fontFamilyFallback: ['Inter'],
                color: Brand.onSurfaceVariant,
                fontSize: 11,
              ),
            ),
          ],
        ],
      );
      return stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [thumbnail, const SizedBox(height: 12), details],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                thumbnail,
                const SizedBox(width: 12),
                Expanded(child: details),
              ],
            );
    },
  );
}

class ChatProductCard extends StatefulWidget {
  const ChatProductCard({
    super.key,
    required this.product,
    required this.onApprove,
    required this.onModify,
    required this.onCancel,
    this.busy = false,
    this.inSheet = false,
  });
  final ChatProduct product;
  final VoidCallback onApprove, onModify, onCancel;
  final bool busy;
  final bool inSheet;
  @override
  State<ChatProductCard> createState() => _ChatProductCardState();
}

class _ChatProductCardState extends State<ChatProductCard> {
  bool _renewalAccepted = false;
  ChatProduct get product => widget.product;
  bool get busy => widget.busy;
  bool get requiresRenewalAcknowledgement =>
      product.preview?.recurring == true && product.preview!.autoRenew;

  @override
  void didUpdateWidget(covariant ChatProductCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.product.id != product.id ||
        oldWidget.product.preview != product.preview) {
      _renewalAccepted = false;
    }
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(widget.inSheet ? 0 : 16),
    decoration: BoxDecoration(
      color: Brand.surfaceContainer,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChatProductHeader(product: product, review: widget.inSheet),
        const SizedBox(height: 16),
        PaymentPreviewDetails(product: product),
        if (product.preview?.renewalTerms != null ||
            requiresRenewalAcknowledgement)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (requiresRenewalAcknowledgement && product.pending)
                  Checkbox(
                    value: _renewalAccepted,
                    activeColor: Brand.primary,
                    onChanged: busy
                        ? null
                        : (value) => setState(() {
                            _renewalAccepted = value ?? false;
                          }),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      product.preview?.renewalTerms ??
                          'This purchase renews automatically.',
                      style: const TextStyle(
                        fontFamilyFallback: ['Inter'],
                        color: Brand.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (product.preview?.breakdown != null) ...[
          Text(
            product.preview!.breakdown!,
            style: const TextStyle(
              fontFamilyFallback: ['Inter'],
              color: Brand.onSurfaceVariant,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 6),
        ],
        PaymentDetailRow('Total', product.price, total: true),
        PaymentDetailRow(
          'Authorized limit',
          product.authorizedLimit == null
              ? 'Not provided'
              : chatMoney(product.authorizedLimit!, product.currency),
        ),
        const SizedBox(height: 12),
        if (product.pending) ...[
          const Text(
            'Approval prepares this purchase. Complete checkout yourself on the merchant website.',
            style: TextStyle(
              fontFamilyFallback: ['Inter'],
              color: Brand.primary,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 16),
          BondeButton.primary(
            label: 'Approve purchase',
            borderRadius: 28,
            isLoading: busy,
            onPressed:
                busy ||
                    product.approvalId == null ||
                    (requiresRenewalAcknowledgement && !_renewalAccepted)
                ? null
                : widget.onApprove,
          ),
          if (product.approvalId == null) ...[
            const SizedBox(height: 8),
            const Text(
              'Waiting for a purchase approval request.',
              style: TextStyle(
                fontFamilyFallback: ['Inter'],
                color: Brand.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Brand.surfaceContainerHigh,
                    foregroundColor: Colors.white,
                    side: BorderSide.none,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: busy ? null : widget.onModify,
                  child: const Text('Modify'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: const Color(0xFF421C1F),
                    side: BorderSide.none,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: busy ? null : widget.onCancel,
                  child: const Text('Cancel'),
                ),
              ),
            ],
          ),
        ] else ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Image.asset(
                product.decision == 'APPROVED'
                    ? 'assets/icons/chat/lock_success.png'
                    : 'assets/icons/chat/caution.png',
                width: 24,
                height: 24,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  product.decision == 'APPROVED'
                      ? 'Purchase approval recorded.'
                      : 'This purchase suggestion was cancelled.',
                  style: TextStyle(
                    fontFamilyFallback: const ['Inter'],
                    color: product.decision == 'APPROVED'
                        ? Brand.success
                        : Brand.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          if (product.decision == 'APPROVED') ...[
            const SizedBox(height: 16),
            BondeButton.primary(
              label: 'Continue to payment',
              onPressed: busy ? null : widget.onApprove,
            ),
          ],
        ],
      ],
    ),
  );
}

class _PreviewIcon extends StatelessWidget {
  const _PreviewIcon(this.mode);
  final PaymentPreviewMode? mode;
  @override
  Widget build(BuildContext context) => mode == PaymentPreviewMode.flight
      ? Padding(
          padding: const EdgeInsets.all(18),
          child: Image.asset(
            'assets/icons/chat/flight.png',
            color: Colors.white,
          ),
        )
      : Icon(
          switch (mode) {
            PaymentPreviewMode.retail => Icons.checkroom_outlined,
            PaymentPreviewMode.subscription => Icons.live_tv_outlined,
            PaymentPreviewMode.software => Icons.design_services_outlined,
            _ => Icons.shopping_bag_outlined,
          },
          color: Colors.black87,
          size: 32,
        );
}

/// The conversation owns vertical scrolling. Nested constrained lists can hide
/// a review target above the visible chat viewport on short/large-text screens.
class ChatProductList extends StatelessWidget {
  const ChatProductList({
    super.key,
    required this.items,
    required this.onSelected,
    this.enabled = true,
  });
  final List<ChatProduct> items;
  final ValueChanged<ChatProduct> onSelected;
  final bool enabled;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Brand.surfaceContainer,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var index = 0; index < items.length; index++) ...[
          if (index > 0) const Divider(color: Brand.outline, height: 16),
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: enabled ? () => onSelected(items[index]) : null,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ChatProductHeader(product: items[index], compact: true),
                    if (!items[index].pending)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          items[index].decision == 'APPROVED'
                              ? 'Purchase approval recorded.'
                              : 'This purchase suggestion was cancelled.',
                          style: const TextStyle(
                            fontFamilyFallback: ['Inter'],
                            fontSize: 12,
                            color: Brand.onSurfaceVariant,
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    const Text(
                      'Review purchase →',
                      style: TextStyle(
                        fontFamilyFallback: ['Inter'],
                        color: Brand.primary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}
