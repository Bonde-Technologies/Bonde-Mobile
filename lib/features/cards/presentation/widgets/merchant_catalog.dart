import 'package:flutter/foundation.dart';

/// A merchant a user can quick-pick when allowlisting a merchant-locked card.
///
/// The catalog is presentation-only: selecting an entry submits its
/// [name] through the free-text merchant endpoint (`AddMerchantRequest`), so a
/// user may also type a merchant that is not listed. There are no per-brand
/// assets — every row renders the shared merchant glyph.
@immutable
class MerchantCatalogEntry {
  const MerchantCatalogEntry(this.name, this.category);

  final String name;

  /// Coarse grouping shown under the name (e.g. `Streaming`).
  final String category;

  /// Case-insensitive match against the search query.
  bool matches(String query) {
    final String q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return name.toLowerCase().contains(q) ||
        category.toLowerCase().contains(q);
  }
}

/// Bundled merchant suggestions, grouped by a coarse category.
const List<MerchantCatalogEntry> merchantCatalog = <MerchantCatalogEntry>[
  MerchantCatalogEntry('Netflix', 'Streaming'),
  MerchantCatalogEntry('Prime Video', 'Streaming'),
  MerchantCatalogEntry('Spotify', 'Streaming'),
  MerchantCatalogEntry('YouTube Premium', 'Streaming'),
  MerchantCatalogEntry('Apple Music', 'Music'),
  MerchantCatalogEntry('Canva', 'Design tool'),
  MerchantCatalogEntry('Adobe', 'Design tool'),
  MerchantCatalogEntry('Figma', 'Design tool'),
  MerchantCatalogEntry('Uber', 'Transport'),
  MerchantCatalogEntry('Bolt', 'Transport'),
  MerchantCatalogEntry('Jumia', 'Shopping'),
  MerchantCatalogEntry('Amazon', 'Shopping'),
  MerchantCatalogEntry('Shoprite', 'Groceries'),
  MerchantCatalogEntry('Uber Eats', 'Dining'),
  MerchantCatalogEntry('Bolt Food', 'Dining'),
];

/// Category label for an allowlisted merchant name, falling back to
/// `Custom merchant` when it is not in the bundled catalog.
String merchantCategoryFor(String name) {
  final String key = name.trim().toLowerCase();
  for (final MerchantCatalogEntry entry in merchantCatalog) {
    if (entry.name.toLowerCase() == key) return entry.category;
  }
  return 'Custom merchant';
}
