import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../utils/responsive.dart';

/// Shimmering placeholder used while real content loads.
///
/// Usage: sprinkle [SkeletonBox] widgets inside the same layout shape as the
/// final content. Fires a single crossing shimmer automatically; call
/// `setState`/dispose as normal.
class SkeletonBox extends StatefulWidget {
  const SkeletonBox({
    super.key,
    this.width = double.infinity,
    this.height,
    this.radius,
  });

  final double width;
  final double? height;
  final double? radius;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) {
      final t = _controller.value;
      // Sweep a lighter band across the placeholder.
      final gradient = LinearGradient(
        begin: Alignment(-1.2 - 2 * t, 0),
        end: Alignment(-0.2 - 2 * t, 0),
        colors: <Color>[
          Brand.surfaceContainer,
          Brand.surfaceContainerHigh,
          Brand.surfaceContainer,
        ],
      );
      return Container(
        width: widget.width,
        // Defaults are authored in design dp and scaled here so bare
        // `SkeletonBox()` calls stay compliant on every device.
        height: widget.height ?? context.dsH(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius ?? context.dsR(8)),
          gradient: gradient,
        ),
      );
    },
  );
}

/// Convenience: [SkeletonBox] shaped like a list row (avatar + two lines).
class SkeletonListRow extends StatelessWidget {
  const SkeletonListRow({super.key, this.padding});

  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding ?? EdgeInsets.all(context.dsW(16)),
    child: Row(
      children: <Widget>[
        SkeletonBox(
          width: context.dsR(44),
          height: context.dsR(44),
          radius: context.dsR(12),
        ),
        SizedBox(width: context.dsW(12)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SkeletonBox(width: double.infinity, height: context.dsH(14)),
              SizedBox(height: context.dsH(8)),
              SkeletonBox(width: context.dsW(120), height: context.dsH(12)),
            ],
          ),
        ),
        SizedBox(width: context.dsW(12)),
        SkeletonBox(width: context.dsW(56), height: context.dsH(12)),
      ],
    ),
  );
}
