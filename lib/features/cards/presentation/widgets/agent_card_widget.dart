import 'package:flutter/material.dart';
import '../../../../core/utils/responsive.dart';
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
            agentStyle: true,
            onSecureReveal: onReveal ?? onTap,
            revealLabel: onReveal != null
                ? 'Reveal card details'
                : 'Open card details',
            onCopyCardNumber: onReveal,
            onCopyCvv: onReveal,
            showCopyControls: !showStatus,
            statusLabel: showStatus ? card.stateLabel : null,
            height: 200,
            onVisibilityToggled: (blurred) {
              if (!blurred) onReveal?.call();
            },
          ),
        ],
      ),
    ),
  );
}
