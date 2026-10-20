import 'package:flutter/material.dart';

import '../utils/responsive.dart';
import 'bonde_scrollable_body.dart';
import 'skeleton.dart';

/// Generic skeleton fallback; feature screens use content-shaped skeletons.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.label, this.centered = true});

  final String? label;
  final bool centered;

  @override
  Widget build(BuildContext context) => BondeScrollableBody(
    padding: EdgeInsets.all(context.dsW(20)),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (label != null) ...[
          Text(
            label!,
            textAlign: centered ? TextAlign.center : TextAlign.start,
          ),
          SizedBox(height: context.dsH(16)),
        ],
        for (var i = 0; i < 4; i++) const SkeletonListRow(),
      ],
    ),
  );
}
