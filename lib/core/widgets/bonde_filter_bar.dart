import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import 'bonde_filter_pill.dart';

/// A single option in a [BondeFilterBar].
class BondeFilterOption {
  const BondeFilterOption(this.label, {this.icon, this.count});

  final String label;
  final IconData? icon;
  final int? count;
}

/// Horizontally scrollable row of [BondeFilterPill]s. Controlled component:
/// the parent owns [selectedIndex] and reports taps via [onChanged].
class BondeFilterBar extends StatelessWidget {
  const BondeFilterBar({
    super.key,
    required this.options,
    required this.selectedIndex,
    required this.onChanged,
    this.selectedColor,
    this.unselectedColor,
    this.selectedTextColor,
    this.unselectedTextColor,
    this.padding = const EdgeInsets.only(right: 12),
  });

  final List<BondeFilterOption> options;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final Color? selectedColor;
  final Color? unselectedColor;
  final Color? selectedTextColor;
  final Color? unselectedTextColor;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (int i = 0; i < options.length; i++) ...[
          Padding(
            padding: padding,
            child: BondeFilterPill(
              label: options[i].label,
              icon: options[i].icon,
              count: options[i].count,
              isSelected: selectedIndex == i,
              onTap: () => onChanged(i),
              selectedColor: selectedColor ?? Brand.primary,
              unselectedColor: unselectedColor ?? Brand.pillInactive,
              selectedTextColor: selectedTextColor ?? Colors.white,
              unselectedTextColor: unselectedTextColor ?? Brand.fieldHint,
            ),
          ),
        ],
      ],
    ),
  );
}
