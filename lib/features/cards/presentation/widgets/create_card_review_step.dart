import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/date_helpers.dart';
import '../../../../core/utils/money_formatter.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/bonde_scrollable_body.dart';
import '../../create_card_cubit.dart';
import '../../data/card_models.dart';
import '../card_assets.dart';
import 'card_png_icon.dart';

/// Step 3: the full summary before creation. The layout follows the selected
/// card type, matching the mock's Standard / Budget / generic review cards.
class CreateCardReviewStep extends StatelessWidget {
  const CreateCardReviewStep({super.key, required this.state, this.onEdit});

  final CreateCardState state;

  /// Invoked by the row edit icons to jump back to a step.
  final ValueChanged<CreateCardStep>? onEdit;

  String _money(String raw) {
    final String? normalized = CreateCardCubit.normalizeAmount(raw);
    if (normalized == null) return '—';
    return MoneyFormatter.format(
      normalized,
      prefix: MoneyFormatter.prefixFor('NGN'),
    );
  }

  @override
  Widget build(BuildContext context) => BondeScrollableBody(
    padding: EdgeInsets.fromLTRB(16.0, context.dsH(8), 16.0, 18.0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: EdgeInsets.all(context.dsW(16)),
          decoration: BoxDecoration(
            color: Brand.surfaceContainer,
            borderRadius: BorderRadius.circular(context.dsR(16)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _ReviewRow(
                icon: CardAssets.variantIcon(state.variant),
                label: 'Card Type',
                value: state.variant.label,
              ),
              _divider(context),
              _ReviewRow(
                icon: CardAssets.cardName,
                label: 'Card Name',
                value: state.resolvedNickname,
                onEdit: onEdit == null
                    ? null
                    : () => onEdit!(CreateCardStep.rules),
              ),
              if (state.requiresMaxSpendLimit) ...<Widget>[
                _divider(context),
                _ReviewRow(
                  icon: CardAssets.maxLimit,
                  label: 'Per-purchase limit',
                  value: _money(state.maxSpendLimit),
                  onEdit: onEdit == null
                      ? null
                      : () => onEdit!(CreateCardStep.rules),
                ),
              ],
              ..._typeRows(context),
              _divider(context),
              if (state.brand != null) ...[
                _ReviewRow(
                  icon: CardAssets.cardName,
                  label: 'Card network',
                  value: state.brand!,
                  onEdit: onEdit == null
                      ? null
                      : () => onEdit!(CreateCardStep.details),
                ),
                _divider(context),
              ],
              _ReviewRow(
                icon: CardAssets.cardName,
                label: 'Issuance fee',
                value: '${state.issueFee} NGN',
              ),
              _divider(context),
            ],
          ),
        ),
        SizedBox(height: context.dsH(20)),
        _Banner(text: _bannerText),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// Type-specific rows
// ---------------------------------------------------------------------------

extension on CreateCardReviewStep {
  List<Widget> _typeRows(BuildContext context) => switch (state.variant) {
    CardVariant.standard => const <Widget>[],
    CardVariant.budgetLocked => <Widget>[
      _divider(context),
      _ReviewRow(
        icon: CardAssets.maxLimit,
        label: 'Monthly Budget Limit',
        value: _money(state.monthlyLimit),
        onEdit: onEdit == null ? null : () => onEdit!(CreateCardStep.rules),
      ),
      _divider(context),
      _SwitchSummaryRow(
        icon: CardAssets.topUp,
        label: 'Top-up',
        value: state.allowTopUp,
      ),
      _divider(context),
      _SwitchSummaryRow(
        icon: CardAssets.notification,
        label: 'Notification',
        value:
            state.notifyHalfSpent ||
            state.notifyLowBalance ||
            state.notifyBudgetReached,
      ),
    ],
    CardVariant.selfDestruct => <Widget>[
      _divider(context),
      _ReviewRow(
        icon: CardAssets.usageLimit,
        label: 'Usage Limit',
        value: '${state.usageLimit}',
        onEdit: onEdit == null ? null : () => onEdit!(CreateCardStep.rules),
      ),
    ],
    CardVariant.timeLocked => <Widget>[
      _divider(context),
      _ReviewRow(
        icon: CardAssets.activePeriod,
        label: 'Active period',
        value: _timeRange,
        onEdit: onEdit == null ? null : () => onEdit!(CreateCardStep.rules),
      ),
    ],
    CardVariant.merchantLocked => <Widget>[
      _divider(context),
      _ReviewRow(
        icon: CardAssets.allowedMerchants,
        label: 'Allowed merchant',
        value: [
          ...state.merchants.map(
            (id) => state.merchantLabels[id] ?? 'Selected merchant',
          ),
          if (state.pendingMerchantLabel.isNotEmpty)
            'Setup required: ${state.pendingMerchantLabel}',
        ].join(', '),
        onEdit: onEdit == null ? null : () => onEdit!(CreateCardStep.rules),
      ),
    ],
    CardVariant.categoryLocked => <Widget>[
      _divider(context),
      _ReviewRow(
        icon: CardAssets.allowedCategories,
        label: 'Allowed Categories',
        value: state.categories.isEmpty
            ? '—'
            : state.categories
                  .map((CardRestrictedCategory c) => c.displayLabel)
                  .join(' , '),
        onEdit: onEdit == null ? null : () => onEdit!(CreateCardStep.rules),
      ),
    ],
  };

  String get _timeRange {
    final DateTime? start = state.start;
    final DateTime? end = state.end;
    if (start == null && end == null) return '—';
    if (start != null && end != null) {
      return '${DateHelpers.full(start)} → ${DateHelpers.full(end)}';
    }
    if (start != null) return 'From ${DateHelpers.full(start)}';
    return 'Until ${DateHelpers.full(end!)}';
  }

  String get _bannerText => switch (state.variant) {
    CardVariant.standard =>
      'This is a flexible card for everyday spending with no restrictions.',
    CardVariant.budgetLocked =>
      state.allowTopUp
          ? 'Purchases are declined when the monthly budget is used. '
                'Adding funds does not increase the spending limit.'
          : 'Purchases are declined when the monthly budget is used. '
                'Adding funds is disabled for this card.',
    CardVariant.selfDestruct =>
      'This card will automatically deactivate and be destroyed after its '
          'configured uses.',
    CardVariant.timeLocked =>
      'This card will only be active within the selected time frame.',
    CardVariant.merchantLocked => 'Only selected merchants can use this card.',
    CardVariant.categoryLocked =>
      'This card can only be used for the selected categories. All other '
          'categories will be blocked.',
  };
}

Widget _divider(BuildContext context) => Padding(
  padding: EdgeInsets.symmetric(vertical: context.dsH(6)),
  child: const Divider(height: 1, color: Brand.outline),
);

// ---------------------------------------------------------------------------
// Row widgets
// ---------------------------------------------------------------------------

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({
    required this.icon,
    required this.label,
    required this.value,
    this.onEdit,
  });

  final String icon;
  final String label;
  final String value;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      _IconBox(icon: icon),
      SizedBox(width: context.dsW(12)),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              label,
              style: TextStyle(
                fontFamilyFallback: const ['Inter'],
                color: Brand.onSurfaceVariant,
                fontSize: context.dsSp(11),
              ),
            ),
            SizedBox(height: context.dsH(2)),
            Text(
              value,
              style: const TextStyle(
                fontFamilyFallback: ['Inter'],
                color: Brand.onSurface,
                fontSize: 14.0,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
      if (onEdit != null)
        IconButton(
          tooltip: 'Edit rule',
          onPressed: onEdit,
          icon: Icon(
            Icons.edit_outlined,
            color: Brand.primary,
            size: context.dsW(18),
          ),
        ),
    ],
  );
}

class _SwitchSummaryRow extends StatelessWidget {
  const _SwitchSummaryRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final String icon;
  final String label;
  final bool value;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 12,
    runSpacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      _IconBox(icon: icon),
      Text(
        label,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
      Text(
        value ? 'On · edit in rules' : 'Off · edit in rules',
        style: const TextStyle(fontSize: 12, color: Brand.onSurfaceVariant),
      ),
    ],
  );
}

class _IconBox extends StatelessWidget {
  const _IconBox({required this.icon});

  final String icon;

  @override
  Widget build(BuildContext context) => Container(
    width: context.dsW(36),
    height: context.dsW(36),
    decoration: BoxDecoration(
      color: Brand.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(context.dsR(10)),
    ),
    child: Center(
      child: CardPngIcon(icon, color: Brand.onSurface, size: context.dsW(18)),
    ),
  );
}

class _Banner extends StatelessWidget {
  const _Banner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(context.dsW(14)),
    decoration: BoxDecoration(
      color: Brand.bannerOrangeFill,
      borderRadius: BorderRadius.circular(context.dsR(16)),
      border: Border.all(color: Brand.bannerOrangeBorder),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const CardPngIcon(CardAssets.cardNotif, color: Brand.primary, size: 20),
        SizedBox(width: context.dsW(12)),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontFamilyFallback: ['Inter'],
              color: Brand.primary,
              fontSize: 12.0,
              height: 1.35,
            ),
          ),
        ),
      ],
    ),
  );
}
