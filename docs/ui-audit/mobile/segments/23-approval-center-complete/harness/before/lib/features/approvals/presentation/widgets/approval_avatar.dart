import 'package:flutter/material.dart';

import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';

/// Colored square avatar for an approval, derived from the transaction title.
/// Mirrors the notification tiles: letter on a card fill with an accent ring.
class ApprovalAvatar extends StatelessWidget {
  const ApprovalAvatar({
    super.key,
    required this.letter,
    required this.seed,
    this.size,
  });

  final String letter;
  final int seed;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final accent =
        Brand.virtualCardColors[seed % Brand.virtualCardColors.length];
    final resolvedSize = size ?? context.dsR(44);

    return Container(
      width: resolvedSize,
      height: resolvedSize,
      decoration: BoxDecoration(
        color: Brand.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(context.dsR(14)),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      alignment: Alignment.center,
      child: Text(
        letter,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: accent,
          fontSize: context.dsSp(18),
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
