import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/responsive.dart';
import '../../data/card_models.dart';
import '../card_assets.dart';
import 'card_png_icon.dart';

/// Three-tile action bar under the card face: Pause/Resume, Edit Rules and
/// Destroy. All three actions remain visible and disabled after destruction.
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
    this.busy = false,
  });

  final CardDto card;

  /// Called with the target state: `true` to pause, `false` to resume.
  final ValueChanged<bool>? onPause;
  final VoidCallback? onEditRules;
  final VoidCallback? onDestroy;

  /// True while a lifecycle action is in flight; blocks every tile.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final bool destroyed =
        card.status == CardStatus.cancelled || card.isRetired || card.isExpired;
    final bool paused = card.status == CardStatus.paused;

    return LayoutBuilder(
      builder: (context, box) {
        final single =
            box.maxWidth < 310 ||
            MediaQuery.textScalerOf(context).scale(14) > 20;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            SizedBox(
              width: single ? box.maxWidth : (box.maxWidth - 16) / 3,
              child: _ActionButton(
                iconAsset: paused ? CardAssets.cardResumed : CardAssets.pause,
                label: paused ? 'Resume' : 'Pause',
                onTap: destroyed || busy || card.effectiveStatus == 'REVIEW'
                    ? null
                    : () => onPause?.call(!paused),
                loading: false,
                dimmed: destroyed,
              ),
            ),

            SizedBox(
              width: single ? box.maxWidth : (box.maxWidth - 16) / 3,
              child: _ActionButton(
                iconAsset: CardAssets.limitChanged,
                label: 'Edit Rules',
                onTap: destroyed || busy ? null : onEditRules,
                dimmed: destroyed,
              ),
            ),

            SizedBox(
              width: single ? box.maxWidth : (box.maxWidth - 16) / 3,
              child: _ActionButton(
                iconAsset: CardAssets.selfDestruct,
                label: 'Destroy',
                onTap: destroyed || busy ? null : onDestroy,
                destructive: true,
                dimmed: destroyed,
              ),
            ),
          ],
        );
      },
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
    this.dimmed = false,
  });

  final String label;
  final String iconAsset;

  final VoidCallback? onTap;
  final bool destructive;
  final bool loading;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final Color tint = destructive
        ? Brand.error
        : onTap == null && !dimmed
        ? Brand.outline
        : Brand.onSurface;
    const Color fill = Brand.surfaceContainer;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(context.dsR(12)),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(context.dsR(12)),
          ),
          foregroundDecoration: dimmed
              ? BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(context.dsR(12)),
                )
              : null,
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
                CardPngIcon(iconAsset, color: tint, size: 16),
              SizedBox(width: context.dsW(6)),
              Flexible(
                child: Text(
                  label,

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
