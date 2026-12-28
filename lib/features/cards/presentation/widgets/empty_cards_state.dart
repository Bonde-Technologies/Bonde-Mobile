import 'package:flutter/material.dart';

import '../../../../core/widgets/bonde_button.dart';

/// Empty state for the cards list: shown both when the user has no cards at
/// all (with the create CTA) and when a variant/status filter hides every
/// card (no CTA, explains how to reset).
class EmptyCardsState extends StatelessWidget {
  const EmptyCardsState({
    super.key,
    this.title = 'Your first card awaits',
    this.subtitle =
        'Create your card for secure purchases and everyday spending.',
    this.onCreate,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onCreate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final panel = onCreate != null;
    return CustomPaint(
      foregroundPainter: panel ? const _DashedPanelBorder() : null,
      child: Container(
        constraints: panel ? const BoxConstraints(minHeight: 448) : null,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        decoration: panel
            ? BoxDecoration(
                color: const Color(0xFF1B1B1D),
                borderRadius: BorderRadius.circular(28),
              )
            : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF302016),
                border: Border.all(color: const Color(0xFF35251B), width: 12),
              ),
              child: const Center(
                child: Icon(
                  Icons.credit_card_outlined,
                  color: Color(0xFFFF4B00),
                  size: 38,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontSize: 22,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 14,
              ),
            ),
            if (onCreate != null) ...[
              const SizedBox(height: 24),
              BondeButton.primary(
                onPressed: onCreate,
                label: 'Create new card',
                borderRadius: 28,
                showProcessing: false,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DashedPanelBorder extends CustomPainter {
  const _DashedPanelBorder();
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(28)),
      );
    final paint = Paint()
      ..color = const Color(0xFF35302E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final metric in path.computeMetrics()) {
      for (double d = 0; d < metric.length; d += 6) {
        canvas.drawPath(
          metric.extractPath(d, (d + 3).clamp(0, metric.length)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
