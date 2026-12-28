import 'package:flutter/material.dart';
import 'package:bonde/core/utils/responsive.dart';
import '../../../../core/widgets/bonde_virtual_card.dart';
import '../../data/card_models.dart';
import '../card_assets.dart';
import 'card_png_icon.dart';

/// Card faces contain masked data. Sensitive details open a scoped secure session.
class AgentCardWidget extends StatelessWidget {
  const AgentCardWidget({
    super.key,
    required this.card,
    required this.variant,
    this.onTap,
    this.onReveal,
    this.showStatus = false,
  });
  final CardDto card;
  final CardVariant variant;
  final VoidCallback? onTap;
  final VoidCallback? onReveal;
  final bool showStatus;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(context.dsR(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          BondeVirtualCard(
            key: ValueKey(card.id),
            cardColor: CardAssets.variantColor(variant),
            cardNumber: card.maskedNumber,
            cardName: card.cardName,
            brandLabel: card.brand?.toUpperCase() ?? 'CARD',
            expiryDate: card.expiryLabel,
            cvv: '—',
            lockType: variant.label,
            lockIcon: CardPngIcon(
              CardAssets.variantIcon(variant),
              color: Colors.white,
              size: 12,
            ),
            detailsLayout: true,
            height: 200,
            onVisibilityToggled: (blurred) {
              if (!blurred) onReveal?.call();
            },
          ),
          if (showStatus)
            Padding(
              padding: EdgeInsets.fromLTRB(
                context.dsW(12),
                context.dsH(8),
                context.dsW(12),
                context.dsH(4),
              ),
              child: Text(
                card.stateLabel,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
