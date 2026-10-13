import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/responsive.dart';
import '../../data/card_models.dart';
import '../card_assets.dart';
import 'card_png_icon.dart';

/// Three-tile action bar under the card face: Pause/Resume, Edit Rules and
/// Destroy. Destroyed cards instead expose Delete card.
///
/// Pause/Resume swaps based on [CardDto.status] and is disabled once the card
/// is destroyed. Local and provider-issued cards can both be destroyed.
class CardActionButtonsBar extends StatelessWidget {
  const CardActionButtonsBar({
    super.key,
    required this.card,
    this.onPause,
    this.onEditRules,
    this.onDestroy,
    this.onDelete,
    this.busy = false,
  });

  final CardDto card;

  /// Called with the target state: `true` to pause, `false` to resume.
  final ValueChanged<bool>? onPause;
  final VoidCallback? onEditRules;
  final VoidCallback? onDestroy;
  final VoidCallback? onDelete;

  /// True while a lifecycle action is in flight; blocks every tile.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final bool destroyed = card.status == CardStatus.cancelled;
    final bool paused = card.status == CardStatus.paused;

    if (destroyed) {
      return _ActionButton(
        iconAsset: CardAssets.deleteCard,
        label: 'Delete card',
        onTap: busy ? null : onDelete,
        destructive: true,
        loading: busy,
      );
    }

    return Row(
      children: <Widget>[
        Expanded(
          child: _ActionButton(
            iconAsset: paused ? CardAssets.cardResumed : CardAssets.pause,
            label: paused ? 'Resume' : 'Pause',
            onTap: destroyed || busy ? null : () => onPause?.call(!paused),
            loading: busy,
          ),
        ),
        SizedBox(width: context.dsW(10)),
        Expanded(
          child: _ActionButton(
            iconAsset: CardAssets.limitChanged,
            label: 'Edit Rules',
            onTap: destroyed || busy ? null : onEditRules,
          ),
        ),
        SizedBox(width: context.dsW(10)),
        Expanded(
          child: _ActionButton(
            iconAsset: CardAssets.selfDestruct,
            label: 'Destroy',
            onTap: busy ? null : onDestroy,
            destructive: true,
          ),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.iconAsset,
    this.onTap,
    this.destructive = false,
    this.loading = false,
  });

  final String label;
  final String iconAsset;

  final VoidCallback? onTap;
  final bool destructive;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final Color tint = destructive
        ? Brand.error
        : onTap == null
        ? Brand.outline
        : Brand.onSurface;
    const Color fill = Brand.surfaceContainer;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(context.dsR(12)),
        child: Container(
          height: context.dsH(44),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(context.dsR(12)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (loading)
                SizedBox(
                  width: context.dsW(16),
                  height: context.dsW(16),
                  child: const CircularProgressIndicator(strokeWidth: 2.2),
                )
              else
                CardPngIcon(
                  iconAsset,
                  color: tint,
                  size: 16,
                  untinted: iconAsset == CardAssets.deleteCard,
                ),
              SizedBox(width: context.dsW(6)),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: tint,
                    fontSize: context.dsSp(12),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
