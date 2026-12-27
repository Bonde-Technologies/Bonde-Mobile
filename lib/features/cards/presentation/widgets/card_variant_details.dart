import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/date_helpers.dart';
import '../../../../core/utils/money_formatter.dart';
import '../../../../core/utils/responsive.dart';
import '../../data/card_models.dart';

/// Variant-specific rules and lifecycle state, read from the card API.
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
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Brand.surfaceContainer,
      borderRadius: BorderRadius.circular(context.dsR(16)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (variant == CardVariant.budgetLocked)
          _budgetBlock(context)
        else ...<Widget>[
          _DetailRow(label: 'Per-purchase limit', value: _limitStatus),
          const Divider(height: 16, color: Brand.background),
          switch (variant) {
            CardVariant.selfDestruct => _DetailRow(
              label: 'Usage Limit',
              value: _usageLimitLabel,
            ),
            CardVariant.merchantLocked => _DetailRow(
              label: 'Allowed Merchant',
              value: merchants.isEmpty
                  ? 'None yet'
                  : merchants.map((m) => m.merchantName).join(' · '),
            ),
            CardVariant.timeLocked => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Active Period',
                  style: TextStyle(
                    fontFamilyFallback: ['Inter'],
                    color: Brand.onSurfaceVariant,
                    fontSize: 12.0,
                  ),
                ),
                SizedBox(height: context.dsH(4)),
                Text(
                  _activePeriodLabel,
                  style: const TextStyle(
                    fontFamilyFallback: ['Inter'],
                    color: Brand.onSurface,
                    fontSize: 12.0,
                    fontWeight: FontWeight.w500,
                    height: 1.3,
                  ),
                ),
              ],
            ),
            CardVariant.categoryLocked => _DetailRow(
              label: 'Allowed Categories',
              value: _allowedCategoriesLabel,
            ),
            CardVariant.standard => const _DetailRow(
              label: 'Restrictions',
              value: 'None',
            ),
            CardVariant.budgetLocked => const SizedBox.shrink(),
          },
        ],
        const Divider(height: 16, color: Brand.background),
        _stateRow(context),
      ],
    ),
  );

  String _money(String amount) => MoneyFormatter.format(
    amount,
    prefix: MoneyFormatter.prefixFor(card.currency),
  );

  String get _limitStatus {
    final limit = card.maxSpendLimit;
    return limit == null ? 'No spending limit' : _money(limit);
  }

  String get _usageLimitLabel {
    for (final lock in locks) {
      if (lock.lockType != CardLockType.selfDestruct || !lock.isActive) {
        continue;
      }
      final limit = int.tryParse('${lock.config['usageLimit']}');
      if (limit != null && limit > 0) {
        final used = int.tryParse('${lock.config['usageCount']}');
        return '${used != null && used >= 0 ? used : '—'}/$limit';
      }
    }
    return '—';
  }

  Widget _budgetBlock(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      _DetailRow(
        label: 'Budget amount',
        value: card.hasMonthlyLimit ? _money(card.monthlyLimit!) : '—',
      ),
      SizedBox(height: context.dsH(12)),
      Row(
        children: <Widget>[
          Expanded(
            child: Text(
              card.spendLimitLabel ?? '—',
              style: const TextStyle(
                fontFamilyFallback: ['Inter'],
                color: Brand.onSurface,
                fontSize: 12.0,
              ),
            ),
          ),
          SizedBox(width: context.dsW(12)),
          Text(
            '${(card.budgetProgress * 100).round()}%',
            style: const TextStyle(
              fontFamilyFallback: ['Inter'],
              color: Brand.onSurfaceVariant,
              fontSize: 12.0,
            ),
          ),
        ],
      ),
      SizedBox(height: context.dsH(8)),
      ClipRRect(
        borderRadius: BorderRadius.circular(context.dsR(4)),
        child: LinearProgressIndicator(
          value: card.budgetProgress,
          minHeight: context.dsH(4),
          color: Brand.primary,
          backgroundColor: Brand.surfaceContainerHigh,
        ),
      ),
    ],
  );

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
        const Text(
          'State',
          style: TextStyle(
            fontFamilyFallback: ['Inter'],
            color: Brand.onSurfaceVariant,
            fontSize: 12.0,
          ),
        ),
        Text(label, style: TextStyle(color: color, fontSize: 12)),
      ],
    );
  }

  String get _activePeriodLabel {
    for (final lock in locks) {
      if (lock.lockType != CardLockType.time || !lock.isActive) continue;
      final from = _configDate(lock, 'start');
      final to = _configDate(lock, 'end');
      if (from != null && to != null) {
        return '${DateHelpers.short(from)} – ${DateHelpers.short(to)}\n${DateHelpers.time(from)} – ${DateHelpers.time(to)}';
      }
      if (from != null) return 'From ${DateHelpers.full(from)}';
      if (to != null) return 'Until ${DateHelpers.full(to)}';
      return 'Enabled';
    }
    return '—';
  }

  String get _allowedCategoriesLabel {
    final allowed = categories
        .where((c) => c.isAllowed)
        .map((c) => c.label)
        .toList();
    return allowed.isEmpty ? 'None allowed' : allowed.join(', ');
  }

  static DateTime? _configDate(CardLockDto lock, String key) {
    final raw = lock.config[key];
    return raw is String ? DateTime.tryParse(raw) : null;
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Expanded(
        flex: 4,
        child: Text(
          label,
          style: const TextStyle(
            fontFamilyFallback: ['Inter'],
            color: Brand.onSurfaceVariant,
            fontSize: 12.0,
          ),
        ),
      ),
      SizedBox(width: context.dsW(12)),
      Expanded(
        flex: 5,
        child: Text(
          value,
          textAlign: TextAlign.right,
          style: TextStyle(
            fontFamilyFallback: const ['Inter'],
            color: Brand.onSurface,
            fontSize: context.dsSp(14),
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    ],
  );
}
