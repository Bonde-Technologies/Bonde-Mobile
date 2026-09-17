import 'package:flutter/material.dart';

import 'bonde_loading_indicator.dart';

/// Full-bleed loading state; wraps the branded app-icon pulse + optional
/// label.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.label, this.centered = true});

  final String? label;
  final bool centered;

  @override
  Widget build(BuildContext context) =>
      BondeLoadingIndicator(label: label, centered: centered);
}
