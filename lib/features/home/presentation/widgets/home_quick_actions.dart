import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/responsive.dart';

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

  static const double _tileSize = 60;
  static const double _tileRadius = 16;
  static const double _iconSize = 24;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: <Widget>[
      for (final HomeQuickAction action in actions)
        Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: context.dsW(4)),
            child: _ActionTile(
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

class _ActionTile extends StatelessWidget {
  const _ActionTile({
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

    return Material(
      color: Brand.surfaceContainer,
      borderRadius: borderRadius,
      child: InkWell(
        onTap: action.onTap,
        borderRadius: borderRadius,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: context.dsH(10)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SizedBox(
                width: tileSize * 0.7,
                height: tileSize * 0.7,
                child: ColorFiltered(
                  colorFilter: const ColorFilter.mode(
                    Brand.onSurface,
                    BlendMode.srcIn,
                  ),
                  child: Image.asset(
                    action.iconAsset,
                    width: iconSize,
                    height: iconSize,
                  ),
                ),
              ),
              SizedBox(height: context.dsH(8)),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  action.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Brand.onSurfaceVariant,
                    fontSize: context.dsSp(12),
                    fontWeight: FontWeight.w400,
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
