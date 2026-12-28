import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../utils/responsive.dart';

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
    this.patternOpacity = 1.0,
    this.initiallyBlurred = false,
    this.onVisibilityToggled,
    this.detailsLayout = false,
    this.lockIcon,
    this.onCopyCardNumber,
    this.onCopyCvv,
    this.agentStyle = false,
    this.onSecureReveal,
    this.statusLabel,
    this.showCopyControls = true,
    this.revealLabel = 'Reveal card details',
  });

  /// Card fill. Null selects a random color from [Brand.virtualCardColors].
  final Color? cardColor;
  final String cardNumber;
  final String cardName;
  final String expiryDate;
  final String cvv;
  final String lockType;
  final bool detailsLayout;
  final Widget? lockIcon;
  final VoidCallback? onCopyCardNumber;
  final VoidCallback? onCopyCvv;
  final bool agentStyle, showCopyControls;
  final VoidCallback? onSecureReveal;
  final String? statusLabel;
  final String revealLabel;
  final String brandLabel;
  final double width;
  final double height;

  /// Gaussian sigma applied to the number and name/expiry/CVV when blurred.
  final double blurRadius;

  /// Multiplier for the PNG's authored transparency (0-1). The asset already
  /// has translucent lines, so the default preserves its original opacity.
  final double patternOpacity;

  final bool initiallyBlurred;
  final ValueChanged<bool>? onVisibilityToggled;

  @override
  State<BondeVirtualCard> createState() => _BondeVirtualCardState();
}

class _BondeVirtualCardState extends State<BondeVirtualCard> {
  late final Color _fallbackColor = Brand
      .virtualCardColors[math.Random().nextInt(Brand.virtualCardColors.length)];
  late bool _isBlurred = widget.initiallyBlurred;

  void _toggleBlur() {
    setState(() => _isBlurred = !_isBlurred);
    widget.onVisibilityToggled?.call(_isBlurred);
  }

  ImageFilter _blur() => ImageFilter.blur(
    sigmaX: _isBlurred ? widget.blurRadius : 0,
    sigmaY: _isBlurred ? widget.blurRadius : 0,
  );

  Widget _sensitive(Widget child) => ExcludeSemantics(
    excluding: _isBlurred,
    child: ImageFiltered(imageFilter: _blur(), child: child),
  );

  /// The card is authored at [BondeVirtualCard.width] x
  /// [BondeVirtualCard.height], but that is a *maximum*: it is
  /// clamped to the width actually available and the height follows from it, so
  /// the card scales down on a narrow screen instead of painting past the edge.
  /// A fixed size would simply be clipped there — and unlike a `RenderFlex`
  /// overflow, clipping raises no error, so nothing would catch it.
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints constraints) {
      final double available = constraints.maxWidth;
      final bool bounded = available.isFinite && available > 0;
      final double width = bounded
          ? math.min(widget.width, available)
          : widget.width;
      final double height = widget.height * (width / widget.width);
      final Color cardColor = widget.cardColor ?? _fallbackColor;

      if (widget.agentStyle) {
        return _agentFace(
          context,
          available.isFinite ? available : width,
          cardColor,
        );
      }
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(context.dsR(20)),
          boxShadow: [
            BoxShadow(
              color: cardColor.withValues(alpha: 0.3),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(context.dsR(20)),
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
                padding: EdgeInsets.all(context.dsW(20.0)),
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
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  widget.brandLabel,
                                  maxLines: 1,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: context.dsSp(
                                      widget.detailsLayout ? 20 : 28,
                                    ),
                                    fontWeight: FontWeight.w900,
                                    fontStyle: FontStyle.italic,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                                SizedBox(width: context.dsW(6)),
                                IconButton(
                                  tooltip: _isBlurred
                                      ? 'Show card details'
                                      : 'Hide card details',
                                  style: IconButton.styleFrom(
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  padding: EdgeInsets.zero,
                                  constraints: BoxConstraints.tightFor(
                                    width: context.dsW(28),
                                    height: context.dsW(28),
                                  ),
                                  onPressed: _toggleBlur,
                                  icon: Icon(
                                    _isBlurred
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    color: Colors.white,
                                    size: context.dsW(18),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: context.dsW(
                                  widget.detailsLayout ? 10 : 12,
                                ),
                                vertical: context.dsH(
                                  widget.detailsLayout ? 4 : 6,
                                ),
                              ),
                              decoration: BoxDecoration(
                                color: widget.detailsLayout
                                    ? Colors.black26
                                    : Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(
                                  context.dsR(20),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  widget.lockIcon ??
                                      Icon(
                                        Icons.bolt_outlined,
                                        color: Colors.white,
                                        size: context.dsW(16),
                                      ),
                                  SizedBox(width: context.dsW(4)),
                                  Text(
                                    widget.lockType,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: context.dsSp(
                                        widget.detailsLayout ? 11 : 13,
                                      ),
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
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: _sensitive(
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  widget.cardNumber,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: context.dsSp(
                                      widget.detailsLayout ? 18 : 21,
                                    ),
                                    fontWeight: widget.detailsLayout
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                    letterSpacing: widget.detailsLayout
                                        ? 2
                                        : 1.2,
                                    fontFamily: widget.detailsLayout
                                        ? null
                                        : 'monospace',
                                  ),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: context.dsW(6)),
                          IconButton(
                            tooltip: 'Copy card number',
                            style: IconButton.styleFrom(
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            padding: EdgeInsets.zero,
                            constraints: BoxConstraints.tightFor(
                              width: context.dsW(28),
                              height: context.dsW(28),
                            ),
                            onPressed: _isBlurred
                                ? null
                                : widget.onCopyCardNumber,
                            icon: Icon(
                              Icons.copy_rounded,
                              color:
                                  _isBlurred || widget.onCopyCardNumber == null
                                  ? Colors.white54
                                  : Colors.white,
                              size: context.dsW(16),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _sensitive(
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.cardName,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: context.dsSp(
                                      widget.detailsLayout ? 14 : 15,
                                    ),
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                SizedBox(height: context.dsH(4)),
                                Row(
                                  children: [
                                    Text(
                                      'Exp ',
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: context.dsSp(
                                          widget.detailsLayout ? 11 : 14,
                                        ),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    Flexible(
                                      child: Text(
                                        widget.expiryDate,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: context.dsSp(
                                            widget.detailsLayout ? 11 : 14,
                                          ),
                                          fontWeight: FontWeight.bold,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'CVV',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: context.dsSp(
                                    widget.detailsLayout ? 10 : 13,
                                  ),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              SizedBox(height: context.dsH(2)),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    widget.cvv,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: context.dsSp(
                                        widget.detailsLayout ? 12 : 16,
                                      ),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(width: context.dsW(4)),
                                  IconButton(
                                    tooltip: 'Copy CVV',
                                    style: IconButton.styleFrom(
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    padding: EdgeInsets.zero,
                                    constraints: BoxConstraints.tightFor(
                                      width: context.dsW(24),
                                      height: context.dsW(24),
                                    ),
                                    onPressed: _isBlurred
                                        ? null
                                        : widget.onCopyCvv,
                                    icon: Icon(
                                      Icons.copy_rounded,
                                      color:
                                          _isBlurred || widget.onCopyCvv == null
                                          ? Colors.white54
                                          : Colors.white,
                                      size: context.dsW(12),
                                    ),
                                  ),
                                ],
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
    },
  );
  Widget _agentFace(BuildContext context, double width, Color color) {
    Widget target(String label, IconData icon, VoidCallback? onTap) =>
        IconButton(
          tooltip: label,
          onPressed: onTap,
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          padding: const EdgeInsets.all(10),
          icon: Icon(
            icon,
            size: 18,
            color: onTap == null ? Colors.white54 : Colors.white,
          ),
        );
    const type = TextStyle(
      color: Colors.white,
      fontFamily: 'Geist',
      fontFamilyFallback: ['Inter'],
    );
    return Container(
      width: width,
      constraints: BoxConstraints(minHeight: width * 204 / 356),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: .1),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: Opacity(
                  opacity: .18,
                  child: Image.asset(
                    'assets/images/card/card_pattern.png',
                    fit: BoxFit.cover,
                    color: Colors.white,
                    colorBlendMode: BlendMode.srcIn,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 12, 12),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: width * 204 / 356 - 22),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.brandLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: type.copyWith(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                        if (widget.onSecureReveal != null)
                          target(
                            widget.revealLabel,
                            Icons.visibility_outlined,
                            widget.onSecureReveal,
                          ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .14),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  widget.lockType,
                                  style: type.copyWith(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                if (widget.statusLabel != null)
                                  Text(
                                    widget.statusLabel!,
                                    style: type.copyWith(fontSize: 10),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.cardNumber,
                            style: type.copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ),
                        if (widget.showCopyControls)
                          target(
                            'View card number securely',
                            Icons.copy_outlined,
                            widget.onCopyCardNumber,
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.cardName,
                                style: type.copyWith(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Exp ${widget.expiryDate}',
                                style: type.copyWith(
                                  fontSize: 11,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'CVV',
                              style: type.copyWith(
                                fontSize: 10,
                                color: Colors.white70,
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  widget.cvv,
                                  style: type.copyWith(fontSize: 12),
                                ),
                                if (widget.showCopyControls)
                                  target(
                                    'View CVV securely',
                                    Icons.copy_outlined,
                                    widget.onCopyCvv,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
