import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../utils/responsive.dart';

/// A single segment in a [BondeSegmentedTabs].
class BondeSegmentOption {
  const BondeSegmentOption(this.label, {this.badge = 0});

  final String label;

  /// Trailing count badge; hidden when `<= 0`.
  final int badge;
}

/// Centered segmented control: a capsule of equal-width, mutually exclusive
/// tabs with an animated selected fill. Replaces ad-hoc per-screen tab bars —
/// the notifications feed and the approvals center both use it.
class BondeSegmentedTabs extends StatelessWidget {
  const BondeSegmentedTabs({
    super.key,
    required this.options,
    required this.selectedIndex,
    required this.onChanged,
    this.padding,
  });

  final List<BondeSegmentOption> options;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding ?? EdgeInsets.all(context.dsW(4)),
    decoration: BoxDecoration(
      color: Brand.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(context.dsR(22)),
    ),
    child: Row(
      children: <Widget>[
        for (int i = 0; i < options.length; i++) ...<Widget>[
          if (i > 0) SizedBox(width: context.dsW(4)),
          Expanded(
            child: _Segment(
              label: options[i].label,
              selected: selectedIndex == i,
              badge: options[i].badge,
              onTap: () => onChanged(i),
            ),
          ),
        ],
      ],
    ),
  );
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.badge,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      padding: EdgeInsets.symmetric(
        vertical: context.dsH(10),
        horizontal: context.dsW(8),
      ),
      decoration: BoxDecoration(
        color: selected ? Brand.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(context.dsR(18)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected
                    ? Brand.onPrimaryContainer
                    : Brand.onSurfaceVariant,
                fontSize: context.dsSp(14),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (badge > 0) ...<Widget>[
            SizedBox(width: context.dsW(8)),
            Container(
              constraints: BoxConstraints(minWidth: context.dsW(22)),
              padding: EdgeInsets.symmetric(
                horizontal: context.dsW(6),
                vertical: context.dsH(2),
              ),
              decoration: BoxDecoration(
                color: Brand.primary,
                borderRadius: BorderRadius.all(
                  Radius.circular(context.dsR(12)),
                ),
              ),
              child: Text(
                '$badge',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Brand.onPrimary,
                  fontSize: context.dsSp(12),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
