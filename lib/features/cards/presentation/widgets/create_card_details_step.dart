import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/bonde_scrollable_body.dart';
import '../../create_card_cubit.dart';
import '../../data/card_models.dart';
import '../card_assets.dart';
import 'card_png_icon.dart';

/// Step 1: pick the card type. The name + limits live on the rules step, so
/// this screen is only the six selectable types.
class CreateCardDetailsStep extends StatelessWidget {
  const CreateCardDetailsStep({
    super.key,
    required this.state,
    required this.cubit,
  });

  final CreateCardState state;
  final CreateCardCubit cubit;

  @override
  Widget build(BuildContext context) => BondeScrollableBody(
    padding: EdgeInsets.fromLTRB(16.0, context.dsH(8), 16.0, 18.0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (state.access?.configured == false)
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: Text(
              'Card issuance is currently unavailable. You can review the rules; no card or fee will be submitted.',
            ),
          ),
        if (state.access?.customerReady == false)
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: Text(
              'Identity verification is required before issuance. You can review the rules first.',
            ),
          ),
        if (state.access?.programmes.isNotEmpty == true) ...[
          Text('Card network', style: Theme.of(context).textTheme.titleMedium),
          SizedBox(height: context.dsH(8)),
          Wrap(
            spacing: context.dsW(8),
            children: [
              for (final programme in state.access!.programmes)
                ChoiceChip(
                  label: Text(
                    programme.brand == 'MasterCard'
                        ? 'Mastercard'
                        : programme.brand,
                  ),
                  selected: state.brand == programme.brand,
                  onSelected: (_) => cubit.selectBrand(programme.brand),
                ),
            ],
          ),
          SizedBox(height: context.dsH(8)),
          Text('Issuance fee: ${state.issueFee} NGN'),
          SizedBox(height: context.dsH(20)),
        ],
        for (final CardVariant variant in CardVariant.values) ...<Widget>[
          _VariantTile(
            variant: variant,
            description: cardVariantDescriptions[variant]!,
            selected: state.variant == variant,
            onTap: () => cubit.selectVariant(variant),
          ),
          SizedBox(height: context.dsH(12)),
        ],
      ],
    ),
  );
}

class _VariantTile extends StatelessWidget {
  const _VariantTile({
    required this.variant,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final CardVariant variant;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected
        ? Brand.primary.withValues(alpha: 0.12)
        : Brand.surfaceContainer,
    borderRadius: BorderRadius.circular(context.dsR(16)),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(context.dsR(16)),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(context.dsR(16)),
          border: Border.all(
            color: selected ? Brand.primary : const Color(0xFF242426),
            width: 1,
          ),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 32.0,
              height: 32.0,
              decoration: BoxDecoration(
                color: selected ? Brand.primary : Brand.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(context.dsR(12)),
              ),
              child: Center(
                child: CardPngIcon(
                  CardAssets.variantIcon(variant),
                  color: selected ? Brand.onPrimary : Brand.onSurface,
                  size: 16.0,
                ),
              ),
            ),
            SizedBox(width: context.dsW(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    variant.label,
                    style: const TextStyle(
                      fontFamilyFallback: ['Inter'],
                      color: Brand.onSurface,
                      fontSize: 14.0,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: context.dsH(4)),
                  Text(
                    description,
                    style: const TextStyle(
                      fontFamilyFallback: ['Inter'],
                      color: Brand.onSurfaceVariant,
                      fontSize: 12.0,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
