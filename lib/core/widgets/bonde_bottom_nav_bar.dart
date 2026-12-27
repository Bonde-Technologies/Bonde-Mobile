import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../theme/app_palette.dart';

/// A single destination in a [BondeBottomNavBar].
class BondeNavItem {
  const BondeNavItem({required this.iconAsset, required this.label});

  final String iconAsset;
  final String label;
}

/// Bonde bottom navigation bar: four brand tabs plus a raised center action.
///
/// Fully controlled — the parent owns the selected index via [currentIndex]
/// and [onDestinationSelected]. The center button (rendered with the brand
/// logomark) is optional and reports taps through [onActionTap].
class BondeBottomNavBar extends StatefulWidget {
  const BondeBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onDestinationSelected,
    this.onActionTap,
    this.items = defaultItems,
    this.activeColor = Brand.primary,
    this.inactiveColor = Colors.white,
    this.backgroundColor = _barColor,
    this.activeBackgroundColor = _fabColor,
  });

  static const _barColor = Color(0xFF1A1A1A);
  static const _fabColor = Color(0xFFFF4B00);

  static const List<BondeNavItem> defaultItems = <BondeNavItem>[
    BondeNavItem(iconAsset: 'assets/icons/navbar/home.png', label: 'Home'),
    BondeNavItem(iconAsset: 'assets/icons/navbar/wallet.png', label: 'Wallet'),
    BondeNavItem(iconAsset: 'assets/icons/navbar/card.png', label: 'Card'),
    BondeNavItem(
      iconAsset: 'assets/icons/navbar/transaction.png',
      label: 'Transaction',
    ),
  ];

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback? onActionTap;
  final List<BondeNavItem> items;
  final Color activeColor;
  final Color inactiveColor;
  final Color backgroundColor;
  final Color activeBackgroundColor;

  @override
  State<BondeBottomNavBar> createState() => _BondeBottomNavBarState();
}

class _BondeBottomNavBarState extends State<BondeBottomNavBar> {
  final scrollController = ScrollController();
  final destinationKeys = <int, GlobalKey>{};

  void revealSelected() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final target = destinationKeys[widget.currentIndex]?.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(target, alignment: .5);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    revealSelected();
  }

  @override
  void didUpdateWidget(covariant BondeBottomNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) revealSelected();
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final padding = MediaQuery.paddingOf(context);
      final width = math.min(600.0, constraints.maxWidth - padding.horizontal);
      final widths = <double>[];
      var labelHeight = 16.0;
      for (final item in widget.items) {
        final painter = TextPainter(
          text: TextSpan(
            text: item.label,
            style: const TextStyle(
              fontFamily: 'Geist',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout();
        widths.add(math.max(48, painter.width + 8));
        labelHeight = math.max(labelHeight, painter.height);
        painter.dispose();
      }
      final minimumWidth = widths.fold(84.0, (sum, item) => sum + item);
      final layoutWidth = math.max(width, minimumWidth);
      final extra = (layoutWidth - minimumWidth) / widget.items.length;
      final contentHeight = math.max(64.0, 24 + 4 + labelHeight + 16);
      return DecoratedBox(
        decoration: BoxDecoration(
          color: widget.backgroundColor,
          border: Border(
            top: BorderSide(color: Colors.white.withValues(alpha: .0824)),
          ),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            padding.left,
            0,
            padding.right,
            math.max(12, padding.bottom),
          ),
          child: Align(
            heightFactor: 1,
            child: SizedBox(
              width: width,
              height: contentHeight,
              child: Scrollbar(
                controller: scrollController,
                thumbVisibility: minimumWidth > width,
                child: SingleChildScrollView(
                  controller: scrollController,
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: layoutWidth,
                    height: contentHeight,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: FocusTraversalGroup(
                        policy: OrderedTraversalPolicy(),
                        child: Row(
                          children: [
                            for (
                              var slot = 0;
                              slot < widget.items.length + 1;
                              slot++
                            )
                              if (slot == 2)
                                FocusTraversalOrder(
                                  order: const NumericFocusOrder(2),
                                  child: Semantics(
                                    sortKey: const OrdinalSortKey(2),
                                    label: 'Talk to Bonde',
                                    button: true,
                                    enabled: widget.onActionTap != null,
                                    child: Tooltip(
                                      message: 'Talk to Bonde',
                                      child: Material(
                                        color: widget.activeBackgroundColor,
                                        shape: const CircleBorder(),
                                        child: InkWell(
                                          key: const Key('bonde-nav-action'),
                                          onTap: widget.onActionTap,
                                          customBorder: const CircleBorder(),
                                          child: SizedBox(
                                            width: 52,
                                            height: 52,
                                            child: Center(
                                              child: Image.asset(
                                                'assets/icons/navbar/logomark.png',
                                                width: 28,
                                                height: 28,
                                                excludeFromSemantics: true,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                              else
                                SizedBox(
                                  key: destinationKeys.putIfAbsent(
                                    slot < 2 ? slot : slot - 1,
                                    GlobalKey.new,
                                  ),
                                  width:
                                      widths[slot < 2 ? slot : slot - 1] +
                                      extra,
                                  child: FocusTraversalOrder(
                                    order: NumericFocusOrder(slot.toDouble()),
                                    child: _NavItem(
                                      index: slot < 2 ? slot : slot - 1,
                                      item: widget
                                          .items[slot < 2 ? slot : slot - 1],
                                      isSelected:
                                          widget.currentIndex ==
                                          (slot < 2 ? slot : slot - 1),
                                      activeColor: widget.activeColor,
                                      inactiveColor: widget.inactiveColor,
                                      onTap: widget.onDestinationSelected,
                                      order: slot,
                                    ),
                                  ),
                                ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.index,
    required this.item,
    required this.isSelected,
    required this.activeColor,
    required this.inactiveColor,
    required this.onTap,
    required this.order,
  });
  final int index, order;
  final BondeNavItem item;
  final bool isSelected;
  final Color activeColor, inactiveColor;
  final ValueChanged<int> onTap;
  @override
  Widget build(BuildContext context) {
    final color = isSelected ? activeColor : inactiveColor;
    return Semantics(
      sortKey: OrdinalSortKey(order.toDouble()),
      selected: isSelected,
      button: true,
      child: InkWell(
        onTap: () => onTap(index),
        borderRadius: BorderRadius.circular(8),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ColorFiltered(
                  colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
                  child: index == 0 && isSelected
                      ? const Icon(
                          Icons.home_rounded,
                          size: 24,
                          color: Colors.white,
                        )
                      : Image.asset(
                          item.iconAsset,
                          width: 24,
                          height: 24,
                          excludeFromSemantics: true,
                        ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.3,
                    color: color,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
