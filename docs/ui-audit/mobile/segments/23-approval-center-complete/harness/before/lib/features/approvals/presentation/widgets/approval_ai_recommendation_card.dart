import 'package:flutter/material.dart';

import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';

/// Orange-toned card showing the AI-generated summary of an approval. The
/// backend has no AI endpoint for approvals, so the copy is built from the
/// transaction's real fields (see `ApprovalItem.aiRecommendation`).
class ApprovalAiRecommendationCard extends StatelessWidget {
  const ApprovalAiRecommendationCard({super.key, required this.recommendation});

  final String recommendation;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: EdgeInsets.all(context.dsW(16)),
    decoration: BoxDecoration(
      color: Brand.bannerOrangeFill,
      borderRadius: BorderRadius.circular(context.dsR(16)),
      border: Border.all(color: Brand.bannerOrangeBorder),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(
              Icons.auto_awesome_rounded,
              size: context.dsW(18),
              color: Brand.secondary,
            ),
            SizedBox(width: context.dsW(8)),
            Flexible(
              child: Text(
                'AI Context & Recommendation',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Brand.onSurface,
                  fontSize: context.dsSp(15),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: context.dsH(10)),
        Text(
          recommendation,
          style: TextStyle(
            color: Brand.onSurfaceVariant,
            fontSize: context.dsSp(14),
            height: 1.5,
          ),
        ),
      ],
    ),
  );
}
