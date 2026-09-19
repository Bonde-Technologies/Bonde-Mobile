import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../utils/responsive.dart';

/// Top callout of the Bonde insight overlay: a primary-colored title, the
/// insight body copy, and trailing spacing that reserves the zone where the
/// talk card overlaps the bottom edge.
class BondeInsightHeader extends StatelessWidget {
  const BondeInsightHeader({
    super.key,
    required this.title,
    required this.body,
    this.overlapSpacing = 60,
  });

  final String title;
  final String body;

  /// Vertical space reserved below the body for the overlapping talk card.
  final double overlapSpacing;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        title,
        textAlign: TextAlign.left,
        style: TextStyle(
          color: Brand.primary,
          fontSize: context.dsSp(18),
          fontWeight: FontWeight.bold,
        ),
      ),
      SizedBox(height: context.dsH(8)),
      Text(
        body,
        textAlign: TextAlign.left,
        style: TextStyle(
          color: Brand.insightBodyText,
          fontSize: context.dsSp(14),
          height: 1.35,
        ),
      ),
      SizedBox(height: overlapSpacing),
    ],
  );
}
