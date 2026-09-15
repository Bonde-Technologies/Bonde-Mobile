import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// Shimmering placeholder used while real content loads.
///
/// Usage: sprinkle [SkeletonBox] widgets inside the same layout shape as the
/// final content. Fires a single crossing shimmer automatically; call
/// `setState`/dispose as normal.
class SkeletonBox extends StatefulWidget {
  const SkeletonBox({
    super.key,
    this.width = double.infinity,
    this.height = 16,
    this.radius = 8,
  });

  final double width;
  final double height;
  final double radius;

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
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          gradient: gradient,
        ),
      );
    },
  );
}

/// Convenience: [SkeletonBox] shaped like a list row (avatar + two lines).
class SkeletonListRow extends StatelessWidget {
  const SkeletonListRow({super.key, this.padding = const EdgeInsets.all(16)});

  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: const Row(
      children: [
        SkeletonBox(width: 44, height: 44, radius: 12),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: double.infinity, height: 14),
              SizedBox(height: 8),
              SkeletonBox(width: 120, height: 12),
            ],
          ),
        ),
        SizedBox(width: 12),
        SkeletonBox(width: 56, height: 12),
      ],
    ),
  );
}
