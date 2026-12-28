import 'package:flutter/material.dart';
import '../../../../core/theme/app_palette.dart';
import '../../data/chat_models.dart';
import '../merchant_browser_screen.dart';

String _priceText(Map<String, dynamic> result) {
  final amount = '${result['amount'] ?? ''}';
  final currency = '${result['currency'] ?? ''}';
  if (!RegExp(r'^\d{1,13}(\.\d{1,2})?$').hasMatch(amount) ||
      !RegExp(r'^[A-Z]{3}$').hasMatch(currency) ||
      (double.tryParse(amount) ?? 0) <= 0) {
    return 'Check price at merchant';
  }
  return chatMoney(amount, currency);
}

String _stockText(String value) =>
    switch (value.toLowerCase().replaceAll(RegExp('[^a-z]'), '')) {
      'instock' => 'In stock',
      'limitedavailability' => 'Limited stock',
      'instoreonly' => 'In-store only',
      _ => value,
    };

void _openMerchantItem(BuildContext context, Map<String, dynamic> result) {
  final url = '${result['url']}';
  if (ModalRoute.of(context)?.isCurrent != true || !isMerchantWebUrl(url)) {
    return;
  }
  Navigator.of(context).push<void>(
    MaterialPageRoute(
      settings: RouteSettings(name: '/merchant/item', arguments: url),
      builder: (_) =>
          MerchantBrowserScreen(url: url, merchant: '${result['merchant']}'),
    ),
  );
}

// Keep selection in Bonde until the user explicitly chooses merchant checkout.
// The route check also rejects repeat taps and callbacks from covered cards.
void _openItemDetails(BuildContext context, Map<String, dynamic> result) {
  if (ModalRoute.of(context)?.isCurrent != true) return;
  Navigator.of(context).push<void>(
    MaterialPageRoute(
      settings: RouteSettings(
        name: '/chat/item-details',
        arguments: result['url'],
      ),
      builder: (_) => ChatItemDetailsScreen(result: result),
    ),
  );
}

class ChatDiscoveryCard extends StatelessWidget {
  const ChatDiscoveryCard({
    super.key,
    required this.result,
    this.compact = false,
    this.expanded = false,
  });
  final Map<String, dynamic> result;
  final bool compact, expanded;
  void _open(BuildContext context) => _openMerchantItem(context, result);

  @override
  Widget build(BuildContext context) {
    final imageUrl = result['imageUrl'] as String?;
    final imageUrls = <String>{
      if (imageUrl != null && isMerchantWebUrl(imageUrl)) imageUrl,
      for (final value in result['imageUrls'] as List? ?? [])
        if (value is String && isMerchantWebUrl(value)) value,
    }.toList();
    final merchant = '${result['merchant']}';
    final merchantLabel = merchant.replaceFirst(RegExp(r'^www\.'), '');
    final merchantInitial = merchantLabel.toLowerCase().contains('jumia')
        ? 'J'
        : merchantLabel.toLowerCase().contains('konga')
        ? 'K'
        : merchantLabel.isEmpty
        ? 'Shop'
        : merchantLabel[0].toUpperCase();
    final header = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox.square(
            dimension: compact ? 84 : 96,
            child: imageUrl != null && isMerchantWebUrl(imageUrl)
                ? Image.network(
                    imageUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) =>
                        const Icon(Icons.shopping_bag_outlined),
                  )
                : const ColoredBox(
                    color: Brand.surfaceContainerHigh,
                    child: Icon(Icons.shopping_bag_outlined),
                  ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Brand.primary,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      merchantInitial,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      merchantLabel,
                      style: const TextStyle(
                        color: Brand.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${result['title']}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _priceText(result),
                style: const TextStyle(
                  fontFamilyFallback: ['Inter'],
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ],
          ),
        ),
        if (compact) const Icon(Icons.chevron_right),
      ],
    );
    return Material(
      color: Brand.surfaceContainer,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: !expanded ? () => _openItemDetails(context, result) : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              header,
              if (!compact && result['priceNote'] != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    '${result['priceNote']}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Brand.onSurfaceVariant,
                    ),
                  ),
                ),
              if (!compact && _priceText(result) != 'Check price at merchant')
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Item price from merchant page. Shipping and final total are confirmed at checkout.',
                    style: TextStyle(
                      fontSize: 11,
                      color: Brand.onSurfaceVariant,
                    ),
                  ),
                ),
              if (!compact && !expanded) ...[
                const SizedBox(height: 12),
                if ('${result['description'] ?? ''}'.isNotEmpty)
                  Text(
                    '${result['description']}',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => _openItemDetails(context, result),
                    child: Text(
                      'View details',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                ),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: isMerchantWebUrl('${result['url']}')
                        ? () => _open(context)
                        : null,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    child: Text(
                      'View item in merchant browser',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
              if (!compact && expanded) ...[
                const SizedBox(height: 16),
                if (imageUrls.length > 1) ...[
                  SizedBox(
                    height: 190,
                    child: PageView(
                      children: [
                        for (var index = 0; index < imageUrls.length; index++)
                          Image.network(
                            imageUrls[index],
                            fit: BoxFit.contain,
                            semanticLabel:
                                'Product image ${index + 1} of ${imageUrls.length}',
                            errorBuilder: (_, _, _) =>
                                const Icon(Icons.image_not_supported_outlined),
                          ),
                      ],
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Swipe to view product images',
                      style: TextStyle(
                        fontSize: 11,
                        color: Brand.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
                if ('${result['description'] ?? ''}'.isNotEmpty)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text(
                      'Product details',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                if ('${result['description'] ?? ''}'.isNotEmpty)
                  Text('${result['description']}'),
                if (result['availability'] != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      'Availability: ${_stockText('${result['availability']}')}',
                    ),
                  ),
                if ((result['specifications'] as Map? ?? {}).isNotEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 16),
                    child: Text(
                      'Specifications',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                for (final entry
                    in (result['specifications'] as Map? ?? {}).entries)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('${entry.key}: ${entry.value}'),
                  ),
                const SizedBox(height: 16),
                const Text(
                  'Confirm current price, stock and delivery at merchant checkout.',
                  style: TextStyle(fontSize: 12, color: Brand.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class ChatDiscoveryList extends StatelessWidget {
  const ChatDiscoveryList({super.key, required this.results});
  final List<Map<String, dynamic>> results;
  @override
  Widget build(BuildContext context) => results.length == 1
      ? ChatDiscoveryCard(result: results.single)
      : Container(
          decoration: BoxDecoration(
            color: Brand.surfaceContainer,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Brand.outline),
          ),
          // The conversation owns scrolling so every result remains reachable
          // on short viewports and with accessibility text scaling.
          padding: const EdgeInsets.all(4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var index = 0; index < results.length; index++) ...[
                if (index > 0) const Divider(height: 1),
                ChatDiscoveryCard(result: results[index], compact: true),
              ],
            ],
          ),
        );
}

class ChatItemDetailsScreen extends StatelessWidget {
  const ChatItemDetailsScreen({super.key, required this.result});
  final Map<String, dynamic> result;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(
        tooltip: 'Back to chat',
        icon: const Icon(Icons.arrow_back),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: const Text('Item details'),
    ),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FilledButton(
          onPressed: isMerchantWebUrl('${result['url']}')
              ? () => _openMerchantItem(context, result)
              : null,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          child: Text(
            'View item in merchant browser',
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ),
    ),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ChatDiscoveryCard(result: result, expanded: true),
      ),
    ),
  );
}
