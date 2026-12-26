import 'package:flutter/material.dart';

import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';

/// A single tile in [HomeQuickActions].
class HomeQuickAction {
  const HomeQuickAction({
    required this.label,
    required this.iconAsset,
    required this.onTap,
  });

  final String label;

  /// Path of a monochrome PNG under `assets/icons/home/`.
  final String iconAsset;
  final VoidCallback onTap;
}

/// Evenly spaced row of icon tiles — the home screen's shortcut grid.
///
/// Icons are tinted with the repo's PNG idiom (a `ColorFilter` over the source)
/// so a single white asset serves every state.
class HomeQuickActions extends StatelessWidget {
  const HomeQuickActions({super.key, required this.actions});

  final List<HomeQuickAction> actions;

  // Matched to the notification tile in `HomeTopBar` so the two read as one
  // family of tappable icons rather than two different scales.
  static const double _tileSize = 42;
  static const double _tileRadius = 12;
  static const double _iconSize = 20;
  static const double _labelGap = 6;
  static const double _tilePadH = 2;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      for (final HomeQuickAction action in actions)
        Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: context.dsW(_tilePadH)),
            child: _ActionItem(
              action: action,
              tileSize: context.dsR(_tileSize),
              tileRadius: context.dsR(_tileRadius),
              iconSize: context.dsR(_iconSize),
            ),
          ),
        ),
    ],
  );
}

class _ActionItem extends StatelessWidget {
  const _ActionItem({
    required this.action,
    required this.tileSize,
    required this.tileRadius,
    required this.iconSize,
  });

  final HomeQuickAction action;
  final double tileSize;
  final double tileRadius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(tileRadius);

    return GestureDetector(
      onTap: action.onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Material(
            color: Theme.of(context).colorScheme.surfaceContainer,
            borderRadius: borderRadius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: action.onTap,
              borderRadius: borderRadius,
              child: SizedBox(
                width: tileSize,
                height: tileSize,
                child: Center(
                  child: ColorFiltered(
                    colorFilter: const ColorFilter.mode(
                      Brand.onSurface,
                      BlendMode.srcIn,
                    ),
                    child: Image.asset(
                      action.iconAsset,
                      width: iconSize,
                      height: iconSize,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: context.dsH(HomeQuickActions._labelGap)),
          Text(
            action.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: context.dsSp(12),
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
