import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/bonde_virtual_card.dart';
import '../../data/card_models.dart';

/// Tappable card face shown in the cards list and at the top of the detail
/// screen.
///
/// The backend never transmits a PAN or CVV, so the face shows the masked
/// [CardDto.maskedNumber], a placeholder CVV and the derived variant label.
/// The fill colour is picked deterministically from the brand palette so each
/// card keeps its identity across list/detail.
class AgentCardWidget extends StatelessWidget {
  const AgentCardWidget({
    super.key,
    required this.card,
    required this.variant,
    this.onTap,
  });

  final CardDto card;
  final CardVariant variant;
  final VoidCallback? onTap;

  static const List<Color> _cardColors = Brand.virtualCardColors;

  @override
  Widget build(BuildContext context) {
    // Mask the sign bit so the index can never be negative for any hash.
    final Color color =
        _cardColors[(card.id.hashCode & 0x7fffffff) % _cardColors.length];

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(context.dsR(20)),
        child: BondeVirtualCard(
          cardColor: color,
          cardNumber: card.maskedNumber,
          cardName: card.cardName,
          expiryDate: card.expiryLabel,
          cvv: '•••',
          lockType: variant.label,
          initiallyBlurred: true,
        ),
      ),
    );
  }
}
