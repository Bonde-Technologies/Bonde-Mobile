import 'dart:ui';

import 'package:flutter/material.dart';

import '../services/profile_preferences.dart';
import '../theme/app_palette.dart';
import '../utils/responsive.dart';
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
    this.showFooter = true,
    this.blurRadius = 8.0,
    this.initiallyBlurred = false,
    this.onVisibilityToggled,
  });

  final String label;
  final String balance;
  final String gain;
  final String? tag;

  /// Hide the gain/tag footer for a compact wallet balance summary.
  final bool showFooter;

  /// Gaussian sigma applied to the amount (and gain/tag row) when blurred.
  final double blurRadius;

  final bool initiallyBlurred;
  final ValueChanged<bool>? onVisibilityToggled;

  @override
  State<BondeBalanceCard> createState() => _BondeBalanceCardState();
}

class _BondeBalanceCardState extends State<BondeBalanceCard> {
  late bool _isBlurred = widget.initiallyBlurred;

  @override
  void initState() {
    super.initState();
    _isBlurred =
        widget.initiallyBlurred ||
        ProfilePreferences.instance.value['hideBalances'] == true;
    ProfilePreferences.instance.addListener(_preferencesChanged);
  }

  bool? _lastPreference;
  void _preferencesChanged() {
    final hidden = ProfilePreferences.instance.value['hideBalances'] == true;
    if (hidden != _lastPreference && mounted) {
      _lastPreference = hidden;
      setState(() => _isBlurred = hidden);
    }
  }

  @override
  void dispose() {
    ProfilePreferences.instance.removeListener(_preferencesChanged);
    super.dispose();
  }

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
      // Deliberate horizontal fade: brand orange on the left deepening toward
      // the darker primary shade on the right, so the card reads as a soft
      // dip rather than a flat plate.
      gradient: const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: <Color>[Brand.primary, Brand.primaryDarker],
      ),
      borderRadius: BorderRadius.circular(context.dsR(28.0)),
    ),
    child: CustomPaint(
      painter: const GrainPainter(opacity: 0.025, density: 0.15),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: context.dsW(24.0),
          vertical: context.dsH(20.0),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.label,
              style: TextStyle(
                color: Colors.white,
                fontSize: context.dsSp(18.0),
                fontWeight: FontWeight.w500,
                letterSpacing: 0.2,
              ),
            ),
            SizedBox(height: context.dsH(8.0)),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Semantics(
                      label: _isBlurred ? 'Balance hidden' : null,
                      excludeSemantics: _isBlurred,
                      child: ImageFiltered(
                        imageFilter: _blur(),
                        child: Text(
                          widget.balance,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: context.dsSp(38.0),
                            fontWeight: FontWeight.bold,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: _isBlurred ? 'Show balance' : 'Hide balance',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: _toggleBlur,
                  icon: Icon(
                    _isBlurred
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: Colors.white,
                    size: context.dsW(28.0),
                  ),
                ),
              ],
            ),
            if (widget.showFooter) ...[
              SizedBox(height: context.dsH(16.0)),
              ExcludeSemantics(
                excluding: _isBlurred,
                child: ImageFiltered(
                  imageFilter: _blur(),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.gain,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: context.dsSp(15.0),
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (widget.tag != null) ...[
                        SizedBox(width: context.dsW(12.0)),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: context.dsW(10.0),
                            vertical: context.dsH(4.0),
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(
                              context.dsR(8.0),
                            ),
                          ),
                          child: Text(
                            widget.tag!,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: context.dsSp(12.0),
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
