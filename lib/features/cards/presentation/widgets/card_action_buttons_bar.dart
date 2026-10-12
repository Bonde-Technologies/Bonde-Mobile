import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/responsive.dart';
import '../../data/card_models.dart';
import '../card_assets.dart';
import 'card_png_icon.dart';

/// Three-tile action bar under the card face: Pause/Resume, Edit Rules and
/// Destroy.
///
/// Pause/Resume swaps based on [CardDto.status] and is disabled once the card
/// is destroyed. Destroy is only enabled for provider-issued cards ([CardDto.canCancel])
/// — the backend has no way to terminate a non-issued card.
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
    final bool destroyed = card.status == CardStatus.cancelled;
    final bool paused = card.status == CardStatus.paused;

    return Row(
      children: <Widget>[
        Expanded(
          child: _ActionButton(
            iconAsset: CardAssets.pauseCard,
            label: paused ? 'Resume' : 'Pause',
            onTap: destroyed || busy ? null : () => onPause?.call(!paused),
            loading: busy,
          ),
        ),
        SizedBox(width: context.dsW(10)),
        Expanded(
          child: _ActionButton(
            icon: Icons.tune_rounded,
            label: 'Edit Rules',
            onTap: destroyed || busy ? null : onEditRules,
          ),
        ),
        SizedBox(width: context.dsW(10)),
        Expanded(
          child: _ActionButton(
            iconAsset: CardAssets.destroyCard,
            iconUntinted: true,
            label: 'Destroy',
            onTap: destroyed || busy || !card.canCancel ? null : onDestroy,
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
    this.icon,
    this.iconAsset,
    this.iconUntinted = false,
    this.onTap,
    this.destructive = false,
    this.loading = false,
  });

  final String label;
  final IconData? icon;
  final String? iconAsset;

  /// Passed through to [CardPngIcon.untinted] for colored assets.
  final bool iconUntinted;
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
    final Color fill = destructive
        ? Brand.rejectFill
        : onTap == null
        ? Brand.pillInactive
        : Brand.surfaceContainer;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(context.dsR(16)),
        child: Container(
          height: context.dsH(72),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(context.dsR(16)),
            border: destructive ? Border.all(color: Brand.rejectBorder) : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (loading)
                SizedBox(
                  width: context.dsW(20),
                  height: context.dsW(20),
                  child: const CircularProgressIndicator(strokeWidth: 2.2),
                )
              else if (iconAsset != null)
                CardPngIcon(
                  iconAsset!,
                  color: tint,
                  size: 22,
                  untinted: iconUntinted,
                )
              else
                Icon(icon, color: tint, size: context.dsW(22)),
              SizedBox(height: context.dsH(6)),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: tint,
                  fontSize: context.dsSp(12),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
