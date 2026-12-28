import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

/// A shortcut opens its existing destination; it never performs a financial
/// operation. A null callback renders an explicitly disabled control.
class HomeQuickAction {
  const HomeQuickAction({
    required this.label,
    required this.iconAsset,
    required this.onTap,
  });

  final String label;
  final String iconAsset;
  final VoidCallback? onTap;
}

/// Figma's four shortcuts at the reference width. The available width and the
/// actual scaled labels determine when the layout needs two columns or one.
class HomeQuickActions extends StatelessWidget {
  const HomeQuickActions({super.key, required this.actions});

  final List<HomeQuickAction> actions;
  static const _labelStyle = TextStyle(
    fontFamily: 'Geist',
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w400,
    color: Colors.white,
  );

  @override
  Widget build(BuildContext context) {
    if (actions.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : math.min(600.0, MediaQuery.sizeOf(context).width);
        final available = math.max(0.0, width - 6);
        var requiredWidth = 48.0;
        for (final action in actions) {
          final text = TextPainter(
            text: TextSpan(text: action.label, style: _labelStyle),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          )..layout();
          requiredWidth = math.max(requiredWidth, text.width + 2);
          text.dispose();
        }
        var columns = math.min(4, actions.length);
        double itemWidth() =>
            math.max(0, (available - (columns - 1) * 12) / columns);
        while (columns > 1 && itemWidth() < requiredWidth) {
          columns = columns > 2 ? 2 : 1;
        }
        return FocusTraversalGroup(
          policy: OrderedTraversalPolicy(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Wrap(
              spacing: 12,
              runSpacing: 16,
              children: [
                for (var index = 0; index < actions.length; index++)
                  FocusTraversalOrder(
                    order: NumericFocusOrder(index.toDouble()),
                    child: SizedBox(
                      width: itemWidth(),
                      child: _ActionItem(action: actions[index], index: index),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ActionItem extends StatelessWidget {
  const _ActionItem({required this.action, required this.index});
  final HomeQuickAction action;
  final int index;

  @override
  Widget build(BuildContext context) => Semantics(
    key: ValueKey('home-quick-action-${action.label}'),
    container: true,
    excludeSemantics: true,
    label: action.label,
    button: true,
    enabled: action.onTap != null,
    focusable: action.onTap != null,
    sortKey: OrdinalSortKey(index.toDouble()),
    onTap: action.onTap,
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: action.onTap,
        canRequestFocus: action.onTap != null,
        excludeFromSemantics: true,
        borderRadius: BorderRadius.circular(12),
        focusColor: Colors.white.withValues(alpha: .12),
        child: Opacity(
          opacity: action.onTap == null ? .45 : 1,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                key: ValueKey('home-quick-tile-${action.label}'),
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFF1B1B1D),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withValues(alpha: .1)),
                ),
                alignment: Alignment.center,
                child: Image.asset(
                  action.iconAsset,
                  width: 32,
                  height: 32,
                  fit: BoxFit.contain,
                  color: Colors.white,
                  excludeFromSemantics: true,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                action.label,
                textAlign: TextAlign.center,
                style: HomeQuickActions._labelStyle,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
