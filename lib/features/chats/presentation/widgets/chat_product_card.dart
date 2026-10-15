import 'package:flutter/material.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/bonde_button.dart';
import '../../data/chat_models.dart';

class ChatProductHeader extends StatelessWidget {
  const ChatProductHeader({
    super.key,
    required this.product,
    this.compact = false,
  });
  final ChatProduct product;
  final bool compact;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: compact ? 64 : 72,
          height: compact ? 64 : 72,
          color: const Color(0xFFF5F0EB),
          child:
              product.imageUrl != null &&
                  Uri.tryParse(product.imageUrl!)?.scheme == 'https'
              ? Image.network(
                  product.imageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.shopping_bag_outlined,
                    color: Colors.black87,
                    size: 32,
                  ),
                )
              : const Icon(
                  Icons.shopping_bag_outlined,
                  color: Colors.black87,
                  size: 32,
                ),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              product.merchant,
              style: TextStyle(
                color: Brand.onSurfaceVariant,
                fontSize: compact ? 11 : 12,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              product.title,
              style: TextStyle(
                fontSize: compact ? 14 : 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              product.price,
              style: TextStyle(
                fontSize: compact ? 14 : 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class ChatProductCard extends StatelessWidget {
  const ChatProductCard({
    super.key,
    required this.product,
    required this.onApprove,
    required this.onModify,
    required this.onCancel,
    this.busy = false,
  });
  final ChatProduct product;
  final VoidCallback onApprove, onModify, onCancel;
  final bool busy;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Brand.surfaceContainer,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChatProductHeader(product: product),
        const SizedBox(height: 16),
        if (product.specifications.isNotEmpty) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Brand.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Product specifications',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                for (final entry in product.specifications.entries)
                  _SpecRow(entry.key, entry.value),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        _SpecRow('Total', product.price, total: true),
        _SpecRow(
          'Authorized limit',
          product.authorizedLimit == null
              ? 'Not provided'
              : chatMoney(product.authorizedLimit!, product.currency),
        ),
        const SizedBox(height: 12),
        if (product.pending) ...[
          const Text(
            'Nothing will be purchased until you approve.',
            style: TextStyle(color: Brand.primary, fontSize: 11),
          ),
          const SizedBox(height: 16),
          BondeButton.primary(
            label: 'Approve purchase',
            isLoading: busy,
            onPressed: busy || product.approvalId == null ? null : onApprove,
          ),
          if (product.approvalId == null) ...[
            const SizedBox(height: 8),
            const Text(
              'Waiting for a purchase approval request.',
              style: TextStyle(color: Brand.onSurfaceVariant, fontSize: 12),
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
                  onPressed: busy ? null : onModify,
                  child: const Text('Modify'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFF5A1A1A)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: busy ? null : onCancel,
                  child: const Text('Cancel'),
                ),
              ),
            ],
          ),
        ] else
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
                    color: product.decision == 'APPROVED'
                        ? Brand.success
                        : Brand.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
      ],
    ),
  );
}

class _SpecRow extends StatelessWidget {
  const _SpecRow(this.label, this.value, {this.total = false});
  final String label, value;
  final bool total;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: total ? Colors.white : Brand.onSurfaceVariant,
              fontSize: total ? 14 : 12,
              fontWeight: total ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: Colors.white,
              fontSize: total ? 16 : 12,
              fontWeight: total ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
      ],
    ),
  );
}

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
    padding: const EdgeInsets.symmetric(vertical: 8),
    decoration: BoxDecoration(
      color: Brand.surfaceContainer,
      borderRadius: BorderRadius.circular(20),
    ),
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .5,
      ),
      child: Scrollbar(
        child: ListView.separated(
          shrinkWrap: true,
          padding: const EdgeInsets.all(12),
          itemCount: items.length,
          separatorBuilder: (_, _) =>
              const Divider(color: Brand.outline, height: 24),
          itemBuilder: (context, index) => Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: enabled ? () => onSelected(items[index]) : null,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: ChatProductHeader(product: items[index], compact: true),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
