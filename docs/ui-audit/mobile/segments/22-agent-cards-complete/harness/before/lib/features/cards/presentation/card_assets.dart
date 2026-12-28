import 'package:flutter/material.dart';
import 'package:bonde/core/theme/app_palette.dart';
import '../data/card_models.dart';

/// Icon assets under `assets/icons/agent_card/`. All monochrome glyphs are
/// tinted through the presentation-layer PNG icon widget with the repo's PNG
/// idiom.
abstract final class CardAssets {
  static Color variantColor(CardVariant variant) => switch (variant) {
    CardVariant.selfDestruct => Brand.agentCardSelfDestruct,
    CardVariant.merchantLocked => Brand.agentCardMerchant,
    CardVariant.timeLocked => Brand.agentCardTime,
    CardVariant.categoryLocked => Brand.agentCardCategory,
    CardVariant.budgetLocked => Brand.agentCardBudget,
    CardVariant.standard => Brand.agentCardStandard,
  };
  static const emptyCard = 'assets/icons/agent_card/empty_card_icon.png';
  static const search = 'assets/icons/agent_card/search.png';
  static const filter = 'assets/icons/agent_card/filter.png';
  static const pauseCard = 'assets/icons/agent_card/pause_card.png';
  static const pause = 'assets/icons/agent_card/pause.png';
  static const limitChanged = 'assets/icons/agent_card/limit_changed.png';
  static const cardPaused = 'assets/icons/agent_card/card_paused.png';
  static const cardResumed = 'assets/icons/agent_card/card_resumed.png';
  static const cardCreated = 'assets/icons/agent_card/card_created.png';

  /// Colored illustration (not a monochrome glyph) — rendered without tint by
  /// the destroy action tile.
  static const destroyCard = 'assets/icons/agent_card/destroy_card.png';
  static const destroy = 'assets/icons/agent_card/destroy.png';
  static const deleteCard = 'assets/icons/agent_card/delete_card.png';
  static const selfDestruct = 'assets/icons/agent_card/self_destruct.png';
  static const standard = 'assets/icons/agent_card/standard.png';
  static const cardName = 'assets/icons/agent_card/card_name.png';
  static const cardNotif = 'assets/icons/agent_card/card_notif.png';
  static const topUp = 'assets/icons/agent_card/top_up.png';
  static const notification = 'assets/icons/agent_card/notification.png';
  static const menu = 'assets/icons/agent_card/hamburger.png';
  static const historyLog = 'assets/icons/agent_card/history_log.png';
  static const transaction = 'assets/icons/agent_card/transaction.png';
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

  /// Tile icon for a restricted spending category.
  static String categoryIcon(
    CardRestrictedCategory category,
  ) => switch (category) {
    CardRestrictedCategory.travelHotel => 'assets/icons/agent_card/travel.png',
    CardRestrictedCategory.foodRestaurant =>
      'assets/icons/agent_card/dining.png',
    CardRestrictedCategory.groceries => 'assets/icons/agent_card/groceries.png',
    CardRestrictedCategory.entertainment =>
      'assets/icons/agent_card/entertainment.png',
    CardRestrictedCategory.shopping => 'assets/icons/agent_card/shopping.png',
    CardRestrictedCategory.electricity =>
      'assets/icons/agent_card/electricity.png',
    CardRestrictedCategory.dining => 'assets/icons/agent_card/dining.png',
    CardRestrictedCategory.travel => 'assets/icons/agent_card/travel.png',
  };
}

/// One-line pitch for each selectable card type, shared by the create wizard's
/// type selector and step-2 rule headers.
const Map<CardVariant, String> cardVariantDescriptions = <CardVariant, String>{
  CardVariant.selfDestruct:
      'Automatically deactivates after a set number of uses',
  CardVariant.merchantLocked: 'Only works with selected merchants',
  CardVariant.timeLocked: 'Works only during a specific time period',
  CardVariant.categoryLocked: 'Restricts spending to selected categories',
  CardVariant.budgetLocked: 'Limits monthly spending to a set amount',
  CardVariant.standard:
      'A flexible card for everyday spending with no restrictions',
};
