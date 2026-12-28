import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/widgets/bonde_button.dart';
import 'profile_actions.dart';

class ProfileButton extends StatelessWidget {
  const ProfileButton.primary({
    super.key,
    required this.onPressed,
    required this.label,
    this.isLoading = false,
    this.showProcessing = true,
    this.icon,
    this.leading,
    this.borderRadius,
    this.backgroundColor,
    this.foregroundColor,
    this.borderColor,
    this.expanded = true,
    this.labelFontSize = _labelSize,
  }) : _variant = _ProfileButtonVariant.primary;

  const ProfileButton.outlined({
    super.key,
    required this.onPressed,
    required this.label,
    this.isLoading = false,
    this.showProcessing = true,
    this.icon,
    this.leading,
    this.borderRadius,
    this.backgroundColor,
    this.foregroundColor,
    this.borderColor,
    this.expanded = true,
    this.labelFontSize = _labelSize,
  }) : _variant = _ProfileButtonVariant.outlined;

  const ProfileButton.text({
    super.key,
    required this.onPressed,
    required this.label,
    this.isLoading = false,
    this.showProcessing = true,
    this.icon,
    this.leading,
    this.borderRadius,
    this.backgroundColor,
    this.foregroundColor,
    this.borderColor,
    this.expanded = false,
    this.labelFontSize = _labelSize,
  }) : _variant = _ProfileButtonVariant.text;

  final FutureOr<void> Function()? onPressed;
  final String label;
  final bool isLoading;

  final bool showProcessing;
  final IconData? icon;
  final Widget? leading;
  final double? borderRadius;
  final Color? backgroundColor, foregroundColor, borderColor;
  final bool expanded;
  final double labelFontSize;
  static const _labelSize = 16.0;
  final _ProfileButtonVariant _variant;
  @override
  Widget build(BuildContext context) {
    final constructor = switch (_variant) {
      _ProfileButtonVariant.primary => BondeButton.primary,
      _ProfileButtonVariant.outlined => BondeButton.outlined,
      _ProfileButtonVariant.text => BondeButton.text,
    };
    return constructor(
      onPressed: onPressed == null
          ? null
          : () => runProfileAction(context, onPressed!),
      label: label,
      isLoading: isLoading,
      showProcessing: showProcessing,
      icon: icon,
      leading: leading,
      borderRadius: borderRadius,
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      borderColor: borderColor,
      expanded: expanded,
      labelFontSize: labelFontSize,
    );
  }
}

enum _ProfileButtonVariant { primary, outlined, text }
