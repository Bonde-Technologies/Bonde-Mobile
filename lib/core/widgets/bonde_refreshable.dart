import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import 'bonde_scrollable_body.dart';

/// A page body that supports pull-to-refresh.
///
/// This is the convention for every non-authentication screen that pulls data
/// from the API: wrap the content here and hand it the cubit's refresh method.
/// Authentication screens are deliberately excluded — a pull on a login form
/// should not revalidate credentials.
///
/// Two details are load-bearing:
///
///  * The body is a [BondeScrollableBody] with `alwaysScrollable`, because
///    [RefreshIndicator] only reacts to a drag when its child can scroll. A
///    short page without this is silently un-refreshable.
///  * [onRefresh] **must complete even when the request fails.** The indicator
///    spins until the returned future completes, so a cubit that lets an
///    exception escape leaves the spinner up forever. Catch the failure and
///    surface it as state instead.
class BondeRefreshable extends StatelessWidget {
  const BondeRefreshable({
    super.key,
    required this.onRefresh,
    required this.child,
    this.padding,
    this.controller,
    this.color = Brand.primary,
    this.backgroundColor = Brand.surfaceContainer,
  });

  /// Completes when the refresh has settled, whether it succeeded or not.
  final Future<void> Function() onRefresh;

  final Widget child;

  /// Insets the content without scrolling away with it.
  final EdgeInsetsGeometry? padding;

  final ScrollController? controller;

  final Color color;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    color: color,
    backgroundColor: backgroundColor,
    onRefresh: onRefresh,
    child: BondeScrollableBody(
      controller: controller,
      alwaysScrollable: true,
      padding: padding,
      child: child,
    ),
  );
}
