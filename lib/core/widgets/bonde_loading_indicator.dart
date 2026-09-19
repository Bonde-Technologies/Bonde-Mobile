import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../utils/responsive.dart';

/// Branded full-bleed loading state: the app icon with a gentle looping
/// pulse, an optional label, and optional centering.
///
/// Used anywhere a screen or overlay needs to say "loading" — splash,
/// page-level loading, and the global loading overlay.
class BondeLoadingIndicator extends StatelessWidget {
  const BondeLoadingIndicator({
    super.key,
    this.label,
    this.centered = true,
    this.size = 72,
  });

  final String? label;
  final bool centered;
  final double size;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _PulsingIcon(size: size),
        if (label != null) ...<Widget>[
          SizedBox(height: context.dsH(14)),
          Text(
            label!,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: Brand.onSurfaceVariant),
          ),
        ],
      ],
    );

    return centered
        ? Center(child: content)
        : Padding(padding: EdgeInsets.all(context.dsW(24)), child: content);
  }
}

class _PulsingIcon extends StatefulWidget {
  const _PulsingIcon({required this.size});

  final double size;

  @override
  State<_PulsingIcon> createState() => _PulsingIconState();
}

class _PulsingIconState extends State<_PulsingIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
    lowerBound: 0,
    upperBound: 1,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: Tween<double>(
      begin: 0.6,
      end: 1,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut)),
    child: ScaleTransition(
      scale: Tween<double>(
        begin: 0.94,
        end: 1.06,
      ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut)),
      child: Image.asset(
        'assets/icons/app_icon.png',
        width: widget.size,
        height: widget.size,
      ),
    ),
  );
}
