import 'package:flutter/material.dart';

import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';

/// A PNG icon rendered in the repo's idiom: monochrome glyphs are tinted with
/// a `ColorFilter` over the source so a single white/grey asset serves every
/// state, while colored illustrations can opt out via [untinted].
class CardPngIcon extends StatelessWidget {
  const CardPngIcon(
    this.asset, {
    super.key,
    this.color,
    this.size = 20,
    this.untinted = false,
  });

  final String asset;
  final Color? color;

  /// Authored in design dp; scaled with the viewport like the rest of the UI.
  final double size;

  /// Renders the asset's own colors instead of applying a tint. Use for
  /// colored illustrations (e.g. the destroy card icon), which a `srcIn`
  /// filter would flatten into a single hue.
  final bool untinted;

  @override
  Widget build(BuildContext context) {
    final Widget image = Image.asset(
      asset,
      width: context.dsW(size),
      height: context.dsW(size),
      fit: BoxFit.contain,
    );
    if (untinted) return image;
    return ColorFiltered(
      colorFilter: ColorFilter.mode(
        color ?? Brand.onSurfaceVariant,
        BlendMode.srcIn,
      ),
      child: image,
    );
  }
}
