import 'package:flutter/material.dart';

import '../utils/responsive.dart';

/// Small pill that labels a state with a tinted fill, matching border and text.
///
/// [compact] tightens the padding, radius and font for list rows; the default
/// size suits a standalone detail header.
class BondeStatusChip extends StatelessWidget {
  const BondeStatusChip({
    super.key,
    required this.label,
    required this.color,
    this.compact = false,
    this.fontSize,
    this.showBorder = true,
    this.fontWeight = FontWeight.w700,
  });

  final String label;
  final Color color;
  final bool compact;
  final double? fontSize;
  final bool showBorder;
  final FontWeight fontWeight;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: context.dsW(compact ? 8 : 12),
      vertical: context.dsH(compact ? 3 : 6),
    ),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(context.dsR(compact ? 6 : 8)),
      border: showBorder
          ? Border.all(color: color.withValues(alpha: 0.4))
          : null,
    ),
    child: Text(
      label,
      style: TextStyle(
        color: color,
        fontSize: context.dsSp(fontSize ?? (compact ? 10 : 13)),
        fontWeight: fontWeight,
      ),
    ),
  );
}
