import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/bonde_scrollable_body.dart';
import '../../../../core/widgets/bonde_text_field.dart';
import '../../create_card_cubit.dart';
import '../../data/card_models.dart';
import '../card_assets.dart';
import 'card_png_icon.dart';
import 'create_card_inline_error.dart';
import 'limit_amount_field.dart';

/// Step 1: name your card, set an optional spend cap and pick a type.
class CreateCardDetailsStep extends StatelessWidget {
  const CreateCardDetailsStep({
    super.key,
    required this.state,
    required this.cubit,
    required this.nicknameController,
    required this.maxSpendController,
  });

  final CreateCardState state;
  final CreateCardCubit cubit;
  final TextEditingController nicknameController;
  final TextEditingController maxSpendController;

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
        const _StepIntro(
          title: 'Start with the basics',
          subtitle: 'Name your card, set an optional cap, and pick a card type.',
        ),
        SizedBox(height: context.dsH(16)),
        BondeTextField(
          controller: nicknameController,
          label: 'Card nickname',
          hint: 'e.g. Weekend spending',
          textInputAction: TextInputAction.next,
          prefixIconAsset: CardAssets.standard,
          onChanged: cubit.setNickname,
        ),
        if (state.variant != CardVariant.budgetLocked) ...<Widget>[
          SizedBox(height: context.dsH(16)),
          LimitAmountField(
            controller: maxSpendController,
            label: 'Maximum spend limit (optional)',
            hint: 'e.g. 15000',
            prefixIconAsset: CardAssets.maxLimit,
            onChanged: cubit.setMaxSpendLimit,
          ),
        ],
        SizedBox(height: context.dsH(24)),
        Text(
          'Card type',
          style: TextStyle(
            color: Brand.onSurface,
            fontSize: context.dsSp(16),
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: context.dsH(12)),
        for (final CardVariant variant in CardVariant.values) ...<Widget>[
          _VariantTile(
            variant: variant,
            description: cardVariantDescriptions[variant]!,
            selected: state.variant == variant,
            onTap: () => cubit.selectVariant(variant),
          ),
          SizedBox(height: context.dsH(10)),
        ],
        if (state.error case final String error?) ...<Widget>[
          SizedBox(height: context.dsH(6)),
          CreateCardInlineError(error),
        ],
      ],
    ),
  );
}

class _StepIntro extends StatelessWidget {
  const _StepIntro({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Text(
        title,
        style: TextStyle(
          color: Brand.onSurface,
          fontSize: context.dsSp(20),
          fontWeight: FontWeight.w700,
        ),
      ),
      SizedBox(height: context.dsH(4)),
      Text(
        subtitle,
        style: TextStyle(
          color: Brand.onSurfaceVariant,
          fontSize: context.dsSp(14),
        ),
      ),
    ],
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
    color: selected ? Brand.primary.withValues(alpha: 0.12) : Brand.surfaceContainer,
    borderRadius: BorderRadius.circular(context.dsR(16)),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(context.dsR(16)),
      child: Container(
        padding: EdgeInsets.all(context.dsW(14)),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(context.dsR(16)),
          border: Border.all(
            color: selected ? Brand.primary : Brand.outline,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: <Widget>[
            CardPngIcon(
              CardAssets.variantIcon(variant),
              color: selected ? Brand.primary : Brand.onSurfaceVariant,
              size: 26,
            ),
            SizedBox(width: context.dsW(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    variant.label,
                    style: TextStyle(
                      color: Brand.onSurface,
                      fontSize: context.dsSp(15),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: context.dsH(2)),
                  Text(
                    description,
                    style: TextStyle(
                      color: Brand.onSurfaceVariant,
                      fontSize: context.dsSp(13),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: context.dsW(8)),
            Icon(
              selected ? Icons.check_circle_rounded : Icons.circle_outlined,
              color: selected ? Brand.primary : Brand.outline,
              size: context.dsW(22),
            ),
          ],
        ),
      ),
    ),
  );
}