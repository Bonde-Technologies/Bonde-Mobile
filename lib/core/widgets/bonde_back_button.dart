import 'package:flutter/material.dart';

import '../utils/responsive.dart';

/// Shared rounded back control, matching the card details header.
class BondeBackButton extends StatelessWidget {
  const BondeBackButton({super.key, this.onPressed, this.size = 40});

  final VoidCallback? onPressed;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: context.dsW(size),
    child: IconButton(
      tooltip: 'Back',
      style: IconButton.styleFrom(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(context.dsR(12)),
        ),
      ),
      onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
      icon: Icon(Icons.arrow_back_ios_new, size: context.dsW(16)),
    ),
  );
}
