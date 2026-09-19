import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../utils/responsive.dart';

/// Reusable, animated filter pill with selected/unselected visuals driven by
/// palette tokens:
/// - selected: [Brand.primary] fill, white w600 label
/// - unselected: [Brand.pillInactive] fill, [Brand.fieldHint] w400 label
///
/// Supports an optional leading [icon], a trailing [count] badge, custom
/// [selectedColor]/[unselectedColor] (and matching text colors), and a
/// non-interactive state when [onTap] is null.
class BondeFilterPill extends StatelessWidget {
  const BondeFilterPill({
    super.key,
    required this.label,
    required this.isSelected,
    this.onTap,
    this.icon,
    this.count,
    this.selectedColor = Brand.primary,
    this.unselectedColor = Brand.pillInactive,
    this.selectedTextColor = Colors.white,
    this.unselectedTextColor = Brand.fieldHint,
    this.radius = 24,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
  });

  final String label;
  final bool isSelected;
  final VoidCallback? onTap;
  final IconData? icon;
  final int? count;
  final Color selectedColor;
  final Color unselectedColor;
  final Color selectedTextColor;
  final Color unselectedTextColor;
  final double radius;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final Color fill = isSelected ? selectedColor : unselectedColor;
    final Color textColor = isSelected
        ? selectedTextColor
        : unselectedTextColor;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          padding: padding,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(radius),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, color: textColor, size: context.dsW(16)),
                SizedBox(width: context.dsW(6)),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: textColor,
                    fontSize: context.dsSp(14),
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.dsW(8),
                    vertical: context.dsH(2),
                  ),
                  decoration: BoxDecoration(
                    color: textColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(radius),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      color: textColor,
                      fontSize: context.dsSp(12),
                      fontWeight: FontWeight.w600,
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
}
