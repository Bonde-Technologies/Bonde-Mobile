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
import 'create_card_inline_error.dart';

/// Step 3: the full summary before creation. Everything here is derived from
/// the form state; tapping the pinned CTA hands it to [CreateCardCubit.submit].
class CreateCardReviewStep extends StatelessWidget {
  const CreateCardReviewStep({super.key, required this.state});

  final CreateCardState state;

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
    padding: EdgeInsets.fromLTRB(
      context.dsW(20),
      context.dsH(16),
      context.dsW(20),
      context.dsH(24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'Review & create',
          style: TextStyle(
            color: Brand.onSurface,
            fontSize: context.dsSp(20),
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: context.dsH(4)),
        Text(
          'Check everything looks right, then create your card.',
          style: TextStyle(
            color: Brand.onSurfaceVariant,
            fontSize: context.dsSp(14),
          ),
        ),
        SizedBox(height: context.dsH(20)),
        Container(
          padding: EdgeInsets.all(context.dsW(16)),
          decoration: BoxDecoration(
            color: Brand.surfaceContainer,
            borderRadius: BorderRadius.circular(context.dsR(16)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  CardPngIcon(
                    CardAssets.variantIcon(state.variant),
                    color: Brand.primary,
                    size: 28,
                  ),
                  SizedBox(width: context.dsW(12)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          state.variant.label,
                          style: TextStyle(
                            color: Brand.onSurface,
                            fontSize: context.dsSp(16),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          cardVariantDescriptions[state.variant]!,
                          style: TextStyle(
                            color: Brand.onSurfaceVariant,
                            fontSize: context.dsSp(13),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 24, color: Brand.outline),
              _SummaryRow(label: 'Nickname', value: state.nickname.trim()),
              if (state.variant != CardVariant.budgetLocked &&
                  CreateCardCubit.normalizeAmount(state.maxSpendLimit) != null) ...<Widget>[
                SizedBox(height: context.dsH(12)),
                _SummaryRow(
                  label: 'Maximum spend limit',
                  value: _money(state.maxSpendLimit),
                ),
              ],
              if (state.variant == CardVariant.budgetLocked) ...<Widget>[
                SizedBox(height: context.dsH(12)),
                _SummaryRow(
                  label: 'Monthly budget',
                  value: _money(state.monthlyLimit),
                ),
              ],
              SizedBox(height: context.dsH(12)),
              _SummaryRow(label: 'Rules', value: _rulesSummary),
            ],
          ),
        ),
        if (state.error case final String error?) ...<Widget>[
          SizedBox(height: context.dsH(6)),
          CreateCardInlineError(error),
        ],
      ],
    ),
  );

  String get _rulesSummary => switch (state.variant) {
    CardVariant.selfDestruct => state.usageLimit == 1
        ? 'Single use — self-destructs after first purchase'
        : 'Self-destructs after ${state.usageLimit} uses',
    CardVariant.timeLocked => _timeRange,
    CardVariant.budgetLocked => 'Capped at $_budget',
    CardVariant.merchantLocked => state.merchants.isEmpty
        ? '—'
        : 'Only with ${state.merchants.join(', ')}',
    CardVariant.categoryLocked => state.categories.isEmpty
        ? '—'
        : 'Only in ${state.categories.map((c) => c.displayLabel).join(', ')}',
    CardVariant.standard => 'No rules',
  };

  String get _budget => _money(state.monthlyLimit);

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
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      SizedBox(
        width: context.dsW(130),
        child: Text(
          label,
          style: TextStyle(
            color: Brand.onSurfaceVariant,
            fontSize: context.dsSp(13),
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      Expanded(
        child: Text(
          value,
          style: TextStyle(
            color: Brand.onSurface,
            fontSize: context.dsSp(14),
            fontWeight: FontWeight.w600,
            height: 1.35,
          ),
        ),
      ),
    ],
  );
}