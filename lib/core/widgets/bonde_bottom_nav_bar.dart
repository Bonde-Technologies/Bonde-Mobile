import 'dart:math' as math;

import 'package:flutter/material.dart';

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
class BondeBottomNavBar extends StatelessWidget {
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

  static const _barColor = Color(0xFF18181B);
  static const _fabColor = Color(0xFFFF4500);
  static const _fabBorderColor = Color(0xFF121214);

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
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.paddingOf(context).bottom;
    // Fixed ~30px empty row at the bottom of the bar; grows to cover the
    // system home-indicator / gesture-bar inset where one is present.
    final double bottomSpacer = math.max(30, bottomInset);

    return Container(
      height: 110,
      color: Colors.transparent,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: <Widget>[
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 85,
              decoration: BoxDecoration(color: backgroundColor),
              child: Column(
                children: <Widget>[
                  Expanded(
                    child: Row(
                      children: <Widget>[
                        for (int slot = 0; slot < items.length + 1; slot++)
                          if (slot == 2)
                            const Expanded(child: SizedBox.shrink())
                          else
                            Expanded(
                              child: _NavItem(
                                index: slot < 2 ? slot : slot - 1,
                                item: items[slot < 2 ? slot : slot - 1],
                                isSelected:
                                    currentIndex ==
                                    (slot < 2 ? slot : slot - 1),
                                activeColor: activeColor,
                                inactiveColor: inactiveColor,
                                onTap: onDestinationSelected,
                              ),
                            ),
                      ],
                    ),
                  ),
                  SizedBox(height: bottomSpacer),
                ],
              ),
            ),
          ),
          Positioned(
            top: 20,
            child: GestureDetector(
              key: const Key('bonde-nav-action'),
              onTap: onActionTap,
              child: Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: activeBackgroundColor,
                  border: Border.all(color: _fabBorderColor, width: 4),
                ),
                child: Center(
                  child: Image.asset(
                    'assets/icons/navbar/logomark.png',
                    width: 32,
                    height: 32,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.index,
    required this.item,
    required this.isSelected,
    required this.activeColor,
    required this.inactiveColor,
    required this.onTap,
  });

  final int index;
  final BondeNavItem item;
  final bool isSelected;
  final Color activeColor;
  final Color inactiveColor;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = isSelected ? activeColor : inactiveColor;

    return InkWell(
      onTap: () => onTap(index),
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.only(top: 8.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            ColorFiltered(
              colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
              child: Image.asset(item.iconAsset, width: 24, height: 24),
            ),
            const SizedBox(height: 4),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textScaler: MediaQuery.textScalerOf(
                context,
              ).clamp(minScaleFactor: 1, maxScaleFactor: 1.15),
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
