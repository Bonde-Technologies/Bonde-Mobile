import 'package:flutter/material.dart';

import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/skeleton.dart';

/// Loading placeholder for the cards list: a few card-shaped shimmer blocks.
class CardsListSkeleton extends StatelessWidget {
  const CardsListSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: EdgeInsets.fromLTRB(
      context.dsW(20),
      context.dsH(12),
      context.dsW(20),
      context.dsH(12),
    ),
    children: <Widget>[
      for (int i = 0; i < 3; i++) ...<Widget>[
        SkeletonBox(height: context.dsH(210), radius: context.dsR(20)),
        SizedBox(height: context.dsH(16)),
      ],
    ],
  );
}

/// Loading placeholder for the card details screen.
class CardDetailSkeleton extends StatelessWidget {
  const CardDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: EdgeInsets.fromLTRB(
      context.dsW(20),
      context.dsH(12),
      context.dsW(20),
      context.dsH(12),
    ),
    children: <Widget>[
      SkeletonBox(height: context.dsH(210), radius: context.dsR(20)),
      SizedBox(height: context.dsH(20)),
      Row(
        children: <Widget>[
          for (int i = 0; i < 3; i++) ...<Widget>[
            Expanded(
              child: SkeletonBox(
                height: context.dsH(72),
                radius: context.dsR(16),
              ),
            ),
            if (i < 2) SizedBox(width: context.dsW(10)),
          ],
        ],
      ),
      SizedBox(height: context.dsH(20)),
      SkeletonBox(height: context.dsH(150), radius: context.dsR(16)),
      SizedBox(height: context.dsH(20)),
      for (int i = 0; i < 3; i++) ...<Widget>[
        const SkeletonListRow(),
        SizedBox(height: context.dsH(8)),
      ],
    ],
  );
}
