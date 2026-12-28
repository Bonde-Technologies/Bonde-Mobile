import 'package:flutter/material.dart';

import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/skeleton.dart';

/// Shimmering placeholder for the Approval Center list (avatar + lines + the
/// Approve/Decline button row), mirroring the card's shape.
class ApprovalListSkeleton extends StatelessWidget {
  const ApprovalListSkeleton({super.key, this.cards = 4});

  final int cards;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.symmetric(
      horizontal: context.dsW(20),
      vertical: context.dsH(12),
    ),
    child: Column(
      children: <Widget>[
        for (int i = 0; i < cards; i++) ...<Widget>[
          const _ApprovalCardSkeletonRow(),
          if (i < cards - 1) SizedBox(height: context.dsH(12)),
        ],
      ],
    ),
  );
}

class _ApprovalCardSkeletonRow extends StatelessWidget {
  const _ApprovalCardSkeletonRow();

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(context.dsW(14)),
    decoration: BoxDecoration(
      color: Brand.surfaceContainer,
      borderRadius: BorderRadius.circular(context.dsR(16)),
      border: Border.all(
        color: Brand.surfaceContainerHigh.withValues(alpha: 0.6),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            SkeletonBox(
              width: context.dsR(40),
              height: context.dsR(40),
              radius: context.dsR(12),
            ),
            SizedBox(width: context.dsW(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SkeletonBox(height: context.dsH(13), width: context.dsW(140)),
                  SizedBox(height: context.dsH(8)),
                  SkeletonBox(height: context.dsH(11), width: context.dsW(90)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                SkeletonBox(height: context.dsH(13), width: context.dsW(56)),
                SizedBox(height: context.dsH(8)),
                SkeletonBox(height: context.dsH(11), width: context.dsW(40)),
              ],
            ),
          ],
        ),
        SizedBox(height: context.dsH(12)),
        SkeletonBox(height: context.dsH(12), width: context.dsW(220)),
        SizedBox(height: context.dsH(14)),
        Row(
          children: <Widget>[
            Expanded(
              child: SkeletonBox(
                height: context.dsH(46),
                radius: context.dsR(14),
              ),
            ),
            SizedBox(width: context.dsW(12)),
            Expanded(
              child: SkeletonBox(
                height: context.dsH(46),
                radius: context.dsR(14),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

/// Shimmering placeholder for the Approval Detail screen: banner, header with
/// amount, inline cards and the action-button row.
class ApprovalDetailSkeleton extends StatelessWidget {
  const ApprovalDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.symmetric(
      horizontal: context.dsW(20),
      vertical: context.dsH(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SkeletonBox(height: context.dsH(70), radius: context.dsR(16)),
        SizedBox(height: context.dsH(16)),
        Center(
          child: SkeletonBox(
            width: context.dsR(56),
            height: context.dsR(56),
            radius: context.dsR(16),
          ),
        ),
        SizedBox(height: context.dsH(10)),
        Center(
          child: SkeletonBox(height: context.dsH(16), width: context.dsW(140)),
        ),
        SizedBox(height: context.dsH(6)),
        Center(
          child: SkeletonBox(height: context.dsH(12), width: context.dsW(90)),
        ),
        SizedBox(height: context.dsH(14)),
        SkeletonBox(height: context.dsH(110), radius: context.dsR(16)),
        SizedBox(height: context.dsH(12)),
        SkeletonBox(height: context.dsH(60), radius: context.dsR(16)),
        SizedBox(height: context.dsH(12)),
        SkeletonBox(height: context.dsH(130), radius: context.dsR(16)),
        SizedBox(height: context.dsH(16)),
        SkeletonBox(height: context.dsH(52), radius: context.dsR(14)),
        SizedBox(height: context.dsH(12)),
        SkeletonBox(height: context.dsH(52), radius: context.dsR(14)),
      ],
    ),
  );
}
