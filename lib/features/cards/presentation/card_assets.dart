import '../data/card_models.dart';

/// Icon assets under `assets/icons/agent_card/`. All monochrome glyphs are
/// tinted through the presentation-layer PNG icon widget with the repo's PNG
/// idiom.
abstract final class CardAssets {
  static const emptyCard = 'assets/icons/agent_card/empty_card_icon.png';
  static const search = 'assets/icons/agent_card/search.png';
  static const filter = 'assets/icons/agent_card/filter.png';
  static const pauseCard = 'assets/icons/agent_card/pause_card.png';

  /// Colored illustration (not a monochrome glyph) — rendered without tint by
  /// the destroy action tile.
  static const destroyCard = 'assets/icons/agent_card/destroy_card.png';
  static const selfDestruct = 'assets/icons/agent_card/self_destruct.png';
  static const standard = 'assets/icons/agent_card/standard.png';
  static const maxLimit = 'assets/icons/agent_card/max_limit.png';
  static const usageLimit = 'assets/icons/agent_card/usage_limit.png';
  static const allowedMerchants =
      'assets/icons/agent_card/allowed_merchants.png';
  static const allowedCategories =
      'assets/icons/agent_card/allowed_categories.png';
  static const activePeriod = 'assets/icons/agent_card/active_period.png';

  /// Badge icon presented on the card face for each variant.
  static String variantIcon(CardVariant variant) => switch (variant) {
    CardVariant.selfDestruct => selfDestruct,
    CardVariant.merchantLocked => 'assets/icons/agent_card/merchant_locked.png',
    CardVariant.timeLocked => 'assets/icons/agent_card/time_locked.png',
    CardVariant.categoryLocked => 'assets/icons/agent_card/category_locked.png',
    CardVariant.budgetLocked => 'assets/icons/agent_card/budget_locked.png',
    CardVariant.standard => standard,
  };
}
