import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// Full-bleed loading state; wraps a centered spinner + optional label.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.label, this.centered = true});

  final String? label;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const SizedBox(
          width: 36,
          height: 36,
          child: CircularProgressIndicator(strokeWidth: 3),
        ),
        if (label != null) ...<Widget>[
          const SizedBox(height: 14),
          Text(
            label!,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Brand.onSurfaceVariant,
                ),
          ),
        ],
      ],
    );

    return centered
        ? Center(child: content)
        : Padding(padding: const EdgeInsets.all(24), child: content);
  }
}