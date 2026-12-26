import 'package:flutter/material.dart';

import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';

/// Shared result bottom-sheet chrome used by the biometric and passcode success
/// sheets. Keeps the modal shape, close button, glowing badge, title/body and
/// primary CTA in one place while letting each flow supply its own copy and
/// colours.
class BondeResultSheet extends StatelessWidget {
  const BondeResultSheet({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.glowColor,
    required this.title,
    required this.subtitle,
    required this.primaryLabel,
    required this.onPrimaryAction,
    this.onClose,
    this.primaryColor,
    this.securityBadge,
    this.closeButtonKey,
  });

  final IconData icon;
  final Color iconColor;
  final Color glowColor;
  final String title;
  final String subtitle;
  final String primaryLabel;
  final VoidCallback onPrimaryAction;
  final VoidCallback? onClose;
  final Color? primaryColor;
  final String? securityBadge;
  final String? closeButtonKey;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: const Color(0xFF1B191A),
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(context.dsR(28)),
      ),
    ),
    padding: EdgeInsets.symmetric(
      horizontal: context.dsW(24),
      vertical: context.dsH(20),
    ),
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Align(
            alignment: Alignment.centerLeft,
            child: GestureDetector(
              key: closeButtonKey != null ? ValueKey(closeButtonKey!) : null,
              onTap: onClose ?? () => Navigator.pop(context),
              child: Container(
                padding: EdgeInsets.all(context.dsW(8)),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.close,
                  size: context.dsW(18),
                  color: Colors.white,
                ),
              ),
            ),
          ),
          SizedBox(height: context.dsH(12)),
          _ResultBadge(icon: icon, iconColor: iconColor, glowColor: glowColor),
          SizedBox(height: context.dsH(24)),
          Text(
            title,
            style: TextStyle(
              color: Colors.white,
              fontSize: context.dsSp(26),
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: context.dsH(12)),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: context.dsW(4)),
            child: Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white60,
                fontSize: context.dsSp(14),
                height: 1.45,
              ),
            ),
          ),
          SizedBox(height: context.dsH(24)),
          if (securityBadge != null) ...<Widget>[
            _SecurityBadge(text: securityBadge!),
            SizedBox(height: context.dsH(24)),
          ],
          _ResultPrimaryButton(
            label: primaryLabel,
            color: primaryColor ?? iconColor,
            onPressed: onPrimaryAction,
          ),
          SizedBox(height: context.dsH(12)),
        ],
      ),
    ),
  );
}

class _ResultBadge extends StatelessWidget {
  const _ResultBadge({
    required this.icon,
    required this.iconColor,
    required this.glowColor,
  });

  final IconData icon;
  final Color iconColor;
  final Color glowColor;

  @override
  Widget build(BuildContext context) => Container(
    width: BondeMetrics.sheetIconSize(context),
    height: BondeMetrics.sheetIconSize(context),
    alignment: Alignment.center,
    decoration: BoxDecoration(shape: BoxShape.circle, color: glowColor),
    child: Container(
      width: BondeMetrics.sheetIconSize(context) * 0.72,
      height: BondeMetrics.sheetIconSize(context) * 0.72,
      decoration: BoxDecoration(shape: BoxShape.circle, color: iconColor),
      child: Icon(
        icon,
        size: BondeMetrics.sheetIconSize(context) * 0.44,
        color: Colors.white,
      ),
    ),
  );
}

class _SecurityBadge extends StatelessWidget {
  const _SecurityBadge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: context.dsW(16),
      vertical: context.dsH(14),
    ),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.05),
      borderRadius: BorderRadius.circular(context.dsR(16)),
      border: Border.all(color: Colors.white.withValues(alpha: 0.05), width: 1),
    ),
    child: Row(
      children: <Widget>[
        Icon(Icons.lock_outline, color: Brand.primary, size: context.dsW(20)),
        SizedBox(width: context.dsW(12)),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: Colors.white,
              fontSize: context.dsSp(14),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    ),
  );
}

class _ResultPrimaryButton extends StatelessWidget {
  const _ResultPrimaryButton({
    required this.label,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: context.dsH(54),
    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(context.dsR(28)),
        ),
        textStyle: TextStyle(
          // Capture only: normalize Flutter-test Ahem to Android's Roboto fallback.
          fontFamily: 'Roboto',
          color: Colors.white,
          fontSize: context.dsSp(17),
          fontWeight: FontWeight.w600,
        ),
      ),
      onPressed: onPressed,
      child: Text(label),
    ),
  );
}
