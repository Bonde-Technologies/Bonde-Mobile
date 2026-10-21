import 'package:flutter/material.dart';

import 'skeleton.dart';

/// Initial content loading keeps the destination's page structure visible.
class BondePageSkeleton extends StatelessWidget {
  const BondePageSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const SingleChildScrollView(
    padding: EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SkeletonBox(height: 120, radius: 20),
        SizedBox(height: 20),
        SkeletonBox(width: 160, height: 20),
        SizedBox(height: 16),
        SkeletonListRow(),
        SkeletonListRow(),
        SkeletonListRow(),
      ],
    ),
  );
}
