import 'package:flutter/material.dart';
import '../../../../core/widgets/error_view.dart';

/// Error copy and retry remain reachable above a keyboard or in landscape.
class AiFailureView extends StatelessWidget {
  const AiFailureView({
    super.key,
    required this.message,
    required this.onRetry,
  });
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: bounds.maxHeight),
        child: ErrorView(message: message, onRetry: onRetry),
      ),
    ),
  );
}
