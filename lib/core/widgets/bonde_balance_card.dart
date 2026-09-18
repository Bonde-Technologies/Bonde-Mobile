import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import 'grain_painter.dart';

/// Orange balance card with a subtle grain texture, a visibility toggle that
/// blurs the amount (and the gain/tag row) behind an eye icon, and an active
/// tag pill.
///
/// Blur state is self-contained; seed it with [initiallyBlurred] and observe
/// changes via [onVisibilityToggled].
class BondeBalanceCard extends StatefulWidget {
  const BondeBalanceCard({
    super.key,
    this.label = 'Total Balance',
    required this.balance,
    this.gain = '+\$1,280.44 today',
    this.tag = 'ACTIVE',
    this.blurRadius = 8.0,
    this.initiallyBlurred = false,
    this.onVisibilityToggled,
  });

  final String label;
  final String balance;
  final String gain;
  final String? tag;

  /// Gaussian sigma applied to the amount (and gain/tag row) when blurred.
  final double blurRadius;

  final bool initiallyBlurred;
  final ValueChanged<bool>? onVisibilityToggled;

  @override
  State<BondeBalanceCard> createState() => _BondeBalanceCardState();
}

class _BondeBalanceCardState extends State<BondeBalanceCard> {
  late bool _isBlurred = widget.initiallyBlurred;

  void _toggleBlur() {
    setState(() => _isBlurred = !_isBlurred);
    widget.onVisibilityToggled?.call(_isBlurred);
  }

  ImageFilter _blur() => ImageFilter.blur(
    sigmaX: _isBlurred ? widget.blurRadius : 0,
    sigmaY: _isBlurred ? widget.blurRadius : 0,
  );

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Brand.primary,
      borderRadius: BorderRadius.circular(28.0),
    ),
    child: CustomPaint(
      painter: const GrainPainter(opacity: 0.025, density: 0.15),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18.0,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.2,
              ),
            ),
            const SizedBox(height: 8.0),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                ImageFiltered(
                  imageFilter: _blur(),
                  child: Text(
                    widget.balance,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 38.0,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: _toggleBlur,
                  icon: Icon(
                    _isBlurred
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: Colors.white,
                    size: 28.0,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16.0),
            ImageFiltered(
              imageFilter: _blur(),
              child: Row(
                children: [
                  Text(
                    widget.gain,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15.0,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (widget.tag != null) ...[
                    const SizedBox(width: 12.0),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10.0,
                        vertical: 4.0,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8.0),
                      ),
                      child: Text(
                        widget.tag!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.0,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
