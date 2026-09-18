import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// Reusable Bonde virtual card: a colored card with a translucent white
/// pattern (from `assets/images/card/card_pattern.png`), brand label, lock
/// badge, blurred-by-default-sensitive card number, and an eye toggle that
/// blurs the number plus the name/expiry/CVV row.
///
/// When [cardColor] is omitted a color is picked once (at state creation)
/// from [Brand.virtualCardColors].
class BondeVirtualCard extends StatefulWidget {
  const BondeVirtualCard({
    super.key,
    this.cardColor,
    required this.cardNumber,
    required this.cardName,
    required this.expiryDate,
    required this.cvv,
    required this.lockType,
    this.brandLabel = 'VISA',
    this.width = 360,
    this.height = 210,
    this.blurRadius = 8.0,
    this.patternOpacity = 0.08,
    this.initiallyBlurred = false,
    this.onVisibilityToggled,
  });

  /// Card fill. Null selects a random color from [Brand.virtualCardColors].
  final Color? cardColor;
  final String cardNumber;
  final String cardName;
  final String expiryDate;
  final String cvv;
  final String lockType;
  final String brandLabel;
  final double width;
  final double height;

  /// Gaussian sigma applied to the number and name/expiry/CVV when blurred.
  final double blurRadius;

  /// Alpha of the white pattern tint (0-1).
  final double patternOpacity;

  final bool initiallyBlurred;
  final ValueChanged<bool>? onVisibilityToggled;

  @override
  State<BondeVirtualCard> createState() => _BondeVirtualCardState();
}

class _BondeVirtualCardState extends State<BondeVirtualCard> {
  late final Color _cardColor =
      widget.cardColor ??
      Brand.virtualCardColors[math.Random().nextInt(
        Brand.virtualCardColors.length,
      )];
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
    width: widget.width,
    height: widget.height,
    decoration: BoxDecoration(
      color: _cardColor,
      borderRadius: BorderRadius.circular(20),
      boxShadow: [
        BoxShadow(
          color: _cardColor.withValues(alpha: 0.3),
          blurRadius: 20,
          offset: const Offset(0, 10),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: ColorFiltered(
                colorFilter: ColorFilter.mode(
                  Colors.white.withValues(alpha: widget.patternOpacity),
                  BlendMode.srcIn,
                ),
                child: Image.asset(
                  'assets/images/card/card_pattern.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          widget.brandLabel,
                          maxLines: 1,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            fontStyle: FontStyle.italic,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.bolt_outlined,
                                color: Colors.white,
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                widget.lockType,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: ImageFiltered(
                        imageFilter: _blur(),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            widget.cardNumber,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 21,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.2,
                              fontFamily: 'monospace',
                            ),
                          ),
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
                        size: 26,
                      ),
                    ),
                  ],
                ),
                ImageFiltered(
                  imageFilter: _blur(),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.cardName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Text(
                                'Exp ',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                widget.expiryDate,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text(
                            'CVV',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.cvv,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
