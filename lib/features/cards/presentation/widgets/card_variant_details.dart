import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/date_helpers.dart';
import '../../../../core/utils/money_formatter.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/bonde_status_chip.dart';
import '../../data/card_models.dart';
import '../card_assets.dart';
import 'card_png_icon.dart';

/// Detail "rules" panel: one or two rows describing the card's variant and
/// real limits, always finishing with its lifecycle state chip.
///
/// Which rows appear depends on [variant]. Data comes from the card and its
/// sub-resources only — anything the API does not model (e.g. a self-destruct
/// usage count) falls back to a neutral label instead of a fabricated number.
class CardVariantDetails extends StatelessWidget {
  const CardVariantDetails({
    super.key,
    required this.card,
    required this.variant,
    required this.locks,
    required this.merchants,
    required this.categories,
  });

  final CardDto card;
  final CardVariant variant;
  final List<CardLockDto> locks;
  final List<CardMerchantDto> merchants;
  final List<CardCategoryDto> categories;

  @override
  Widget build(BuildContext context) {
    final List<Widget> rows = <Widget>[
      if (variant == CardVariant.budgetLocked)
        _budgetBlock(context)
      else
        _DetailRow(
          icon: CardAssets.usageLimit,
          label: 'Limit status',
          value: card.spendLimitLabel ?? '—',
        ),
      if (variant == CardVariant.selfDestruct)
        const _DetailRow(
          icon: CardAssets.selfDestruct,
          label: 'Mode',
          value: 'Self-destruct',
        ),
      if (variant == CardVariant.merchantLocked)
        _DetailRow(
          icon: CardAssets.allowedMerchants,
          label: 'Allowed merchants',
          value: merchants.isEmpty
              ? 'None yet'
              : merchants.map((m) => m.merchantName).join(', '),
        ),
      if (variant == CardVariant.timeLocked)
        _DetailRow(
          icon: CardAssets.activePeriod,
          label: 'Active period',
          value: _activePeriodLabel,
        ),
      if (variant == CardVariant.categoryLocked)
        _DetailRow(
          icon: CardAssets.allowedCategories,
          label: 'Allowed categories',
          value: _allowedCategoriesLabel,
        ),
      const Divider(height: 24, color: Brand.outline),
      _stateRow(context),
    ];

    return Container(
      padding: EdgeInsets.all(context.dsW(16)),
      decoration: BoxDecoration(
        color: Brand.surfaceContainer,
        borderRadius: BorderRadius.circular(context.dsR(16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: rows,
      ),
    );
  }

  Widget _budgetBlock(BuildContext context) {
    final String limit = card.hasMonthlyLimit
        ? MoneyFormatter.format(
            card.monthlyLimit!,
            prefix: MoneyFormatter.prefixFor('NGN'),
          )
        : '—';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _DetailRow(
          icon: CardAssets.maxLimit,
          label: 'Monthly budget',
          value: '$limit · ${(card.budgetProgress * 100).round()}% used',
        ),
        SizedBox(height: context.dsH(10)),
        ClipRRect(
          borderRadius: BorderRadius.circular(context.dsR(4)),
          child: SizedBox(
            height: context.dsH(8),
            child: Stack(
              children: <Widget>[
                const Positioned.fill(
                  child: ColoredBox(color: Brand.surfaceContainerHigh),
                ),
                FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: card.budgetProgress,
                  child: const ColoredBox(color: Brand.primary),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _stateRow(BuildContext context) {
    final (label, color) = switch (card.stateStatus) {
      CardStateStatus.active => ('Active', Brand.success),
      CardStateStatus.paused => ('Paused', Brand.warning),
      CardStateStatus.expired => ('Expired', Brand.error),
      CardStateStatus.destroyed => ('Destroyed', Brand.error),
    };
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(
          'State',
          style: TextStyle(
            color: Brand.onSurface,
            fontSize: context.dsSp(14),
            fontWeight: FontWeight.w600,
          ),
        ),
        BondeStatusChip(label: label, color: color),
      ],
    );
  }

  /// `From 01 Aug 2026` / `Until 30 Sep 2026` / a range, read from the TIME
  /// lock's config when it carries ISO start/end values.
  String get _activePeriodLabel {
    for (final lock in locks) {
      if (lock.lockType != CardLockType.time || !lock.isActive) continue;
      final DateTime? from = _configDate(lock, 'start');
      final DateTime? to = _configDate(lock, 'end');
      if (from != null && to != null) {
        return '${DateHelpers.short(from)} – ${DateHelpers.short(to)}';
      }
      if (from != null) return 'From ${DateHelpers.short(from)}';
      if (to != null) return 'Until ${DateHelpers.short(to)}';
      return 'Enabled';
    }
    return '—';
  }

  String get _allowedCategoriesLabel {
    final allowed = categories
        .where((CardCategoryDto c) => c.isAllowed)
        .map((CardCategoryDto c) => c.label)
        .toList();
    return allowed.isEmpty ? 'None allowed' : allowed.join(', ');
  }

  static DateTime? _configDate(CardLockDto lock, String key) {
    final raw = lock.config[key];
    return raw is String ? DateTime.tryParse(raw) : null;
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final String icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(vertical: context.dsH(6)),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        CardPngIcon(icon, color: Brand.onSurfaceVariant, size: 20),
        SizedBox(width: context.dsW(12)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label,
                style: TextStyle(
                  color: Brand.onSurfaceVariant,
                  fontSize: context.dsSp(13),
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: context.dsH(2)),
              Text(
                value,
                style: TextStyle(
                  color: Brand.onSurface,
                  fontSize: context.dsSp(14),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
