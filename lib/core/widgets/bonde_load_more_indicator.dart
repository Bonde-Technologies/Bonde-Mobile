import 'package:flutter/material.dart';

import '../utils/responsive.dart';

/// Centered spinner shown at the tail of a paginated list while the next page
/// loads.
class BondeLoadMoreIndicator extends StatelessWidget {
  const BondeLoadMoreIndicator({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: SizedBox(
      width: context.dsW(20),
      height: context.dsH(20),
      child: const CircularProgressIndicator(strokeWidth: 2.4),
    ),
  );
}
