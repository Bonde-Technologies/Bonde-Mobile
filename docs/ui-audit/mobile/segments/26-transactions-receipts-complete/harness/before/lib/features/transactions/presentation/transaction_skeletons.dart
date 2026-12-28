import 'package:flutter/material.dart';

import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/skeleton.dart';

class TransactionsListSkeleton extends StatelessWidget {
  const TransactionsListSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < 6; i++)
        SkeletonListRow(
          padding: EdgeInsets.symmetric(
            vertical: context.dsH(14),
            horizontal: context.dsW(16),
          ),
        ),
    ],
  );
}

class TransactionDetailSkeleton extends StatelessWidget {
  const TransactionDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SkeletonBox(
        width: context.dsR(72),
        height: context.dsR(72),
        radius: context.dsR(36),
      ),
      SizedBox(height: context.dsH(16)),
      SkeletonBox(width: context.dsW(180), height: context.dsH(22)),
      SizedBox(height: context.dsH(12)),
      SkeletonBox(width: context.dsW(120), height: context.dsH(28)),
      SizedBox(height: context.dsH(32)),
      const _DetailRowsSkeleton(),
      SizedBox(height: context.dsH(20)),
      SkeletonBox(height: context.dsH(48), radius: context.dsR(24)),
    ],
  );
}

class TransactionReceiptSkeleton extends StatelessWidget {
  const TransactionReceiptSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Container(
        padding: EdgeInsets.all(context.dsW(24)),
        decoration: BoxDecoration(
          color: Brand.surfaceContainer,
          borderRadius: BorderRadius.circular(context.dsR(16)),
        ),
        child: Column(
          children: [
            SkeletonBox(width: context.dsW(96), height: context.dsH(28)),
            SizedBox(height: context.dsH(20)),
            SkeletonBox(width: context.dsW(150), height: context.dsH(30)),
            SizedBox(height: context.dsH(32)),
            const _DetailRowsSkeleton(),
          ],
        ),
      ),
      SizedBox(height: context.dsH(24)),
      Row(
        children: [
          Expanded(
            child: SkeletonBox(
              height: context.dsH(48),
              radius: context.dsR(24),
            ),
          ),
          SizedBox(width: context.dsW(12)),
          Expanded(
            child: SkeletonBox(
              height: context.dsH(48),
              radius: context.dsR(24),
            ),
          ),
        ],
      ),
    ],
  );
}

class _DetailRowsSkeleton extends StatelessWidget {
  const _DetailRowsSkeleton();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < 6; i++)
        Padding(
          padding: EdgeInsets.symmetric(vertical: context.dsH(12)),
          child: Row(
            children: [
              Expanded(flex: 4, child: SkeletonBox(height: context.dsH(14))),
              SizedBox(width: context.dsW(24)),
              Expanded(flex: 5, child: SkeletonBox(height: context.dsH(14))),
            ],
          ),
        ),
    ],
  );
}
