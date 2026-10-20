import 'package:flutter/material.dart';

/// A page body that fills the viewport when it fits and scrolls when it does
/// not.
///
/// Without this, a screen whose content is taller than the device either
/// overflows (black-and-yellow stripes, and clipped content) or has to be
/// hand-wrapped in a [SingleChildScrollView] — which then makes short content
/// stop filling the screen. This does both:
///
///  * [ConstrainedBox] with `minHeight` makes the child at least as tall as the
///    viewport, so short content keeps filling it;
///  * [SingleChildScrollView] lets taller content be scrolled.
///
/// Deliberately no [IntrinsicHeight]: it re-lays-out the whole subtree and is
/// not needed to fill the viewport, which [ConstrainedBox] already does.
///
/// [alwaysScrollable] must be `true` for a body that is wrapped in a
/// [RefreshIndicator]: the indicator only responds to a drag when the child has
/// something to scroll, so short content would silently become un-refreshable.
class BondeScrollableBody extends StatelessWidget {
  const BondeScrollableBody({
    super.key,
    required this.child,
    this.padding,
    this.physics = const ClampingScrollPhysics(),
    this.alwaysScrollable = false,
    this.controller,
  });

  final Widget child;

  /// Applied outside the scroll view, so it insets the content without
  /// scrolling away with it.
  final EdgeInsetsGeometry? padding;

  final ScrollPhysics physics;

  /// Forces the scroll view to be scrollable even when the content fits, which
  /// is what makes pull-to-refresh reachable on a short page.
  final bool alwaysScrollable;

  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final Widget scrollView = LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) =>
          SingleChildScrollView(
            controller: controller,
            physics: alwaysScrollable
                ? const AlwaysScrollableScrollPhysics()
                : physics,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.hasBoundedHeight
                    ? constraints.maxHeight
                    : 0,
              ),
              child: child,
            ),
          ),
    );

    if (padding == null) return scrollView;

    return Padding(padding: padding!, child: scrollView);
  }
}
