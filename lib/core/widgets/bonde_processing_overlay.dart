import 'package:flutter/material.dart';

import '../services/app_processing.dart';

/// App-wide processing mask, painted above navigation, dialogs and sheets.
class BondeProcessingOverlay extends StatelessWidget {
  const BondeProcessingOverlay({
    super.key,
    required this.child,
    this.processing,
  });

  final Widget child;
  final AppProcessing? processing;

  @override
  Widget build(BuildContext context) {
    final controller = processing ?? AppProcessing.instance;
    return ListenableBuilder(
      listenable: controller,
      child: child,
      builder: (context, child) => Stack(
        fit: StackFit.expand,
        children: [
          child!,
          if (controller.isProcessing) ...[
            const ModalBarrier(
              key: ValueKey('bonde-processing-barrier'),
              dismissible: false,
              color: Color(0x66000000),
            ),
            Center(
              child: Semantics(
                liveRegion: true,
                label: 'Processing. Please wait.',
                child: Material(
                  color: Theme.of(context).colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(20),
                  elevation: 6,
                  child: const Padding(
                    padding: EdgeInsets.all(24),
                    child: SizedBox.square(
                      dimension: 40,
                      child: CircularProgressIndicator(strokeWidth: 3),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
