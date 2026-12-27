import 'package:flutter/material.dart';

/// The app-level contract matches the screen audit's accessibility range.
class BondeAppTextScaling extends StatelessWidget {
  const BondeAppTextScaling({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    minScaleFactor: 1,
    maxScaleFactor: 2,
    child: child,
  );
}
