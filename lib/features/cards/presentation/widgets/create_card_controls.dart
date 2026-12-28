import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/responsive.dart';
import '../../data/card_models.dart';
import '../card_assets.dart';
import 'card_png_icon.dart';

/// Tappable "search" affordance that mirrors the mock's input-shaped row. It is
/// not a text field — tapping opens the corresponding picker sheet.
class CreateCardSearchRow extends StatelessWidget {
  const CreateCardSearchRow({
    super.key,
    required this.hint,
    required this.onTap,
  });

  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Brand.surfaceContainerHigh,
    borderRadius: BorderRadius.circular(context.dsR(12)),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(context.dsR(12)),
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: EdgeInsets.symmetric(horizontal: context.dsW(14)),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(context.dsR(12)),
          border: Border.all(color: Brand.outline),
        ),
        child: Row(
          children: <Widget>[
            Icon(
              Icons.search,
              color: Brand.onSurfaceVariant,
              size: context.dsW(18),
            ),
            SizedBox(width: context.dsW(10)),
            Expanded(
              child: Text(
                hint,
                style: TextStyle(
                  color: Brand.onSurfaceVariant,
                  fontSize: context.dsSp(14),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// One selectable restricted-category tile: 32×32 glyph box + label, tinted
/// orange when selected.
class CreateCardCategoryTile extends StatelessWidget {
  const CreateCardCategoryTile({
    super.key,
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final CardRestrictedCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected
        ? Brand.primary.withValues(alpha: 0.12)
        : Brand.surfaceContainerHigh,
    borderRadius: BorderRadius.circular(context.dsR(12)),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(context.dsR(12)),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(context.dsR(12)),
          border: Border.all(color: selected ? Brand.primary : Brand.outline),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: context.dsW(32),
              height: context.dsW(32),
              decoration: BoxDecoration(
                color: selected ? Brand.primary : Brand.surfaceContainer,
                borderRadius: BorderRadius.circular(context.dsR(8)),
              ),
              child: Center(
                child: CardPngIcon(
                  CardAssets.categoryIcon(category),
                  color: selected ? Brand.onPrimary : Brand.onSurface,
                  size: context.dsW(16),
                ),
              ),
            ),
            SizedBox(width: context.dsW(8)),
            Expanded(
              child: Text(
                category.displayLabel,

                style: TextStyle(
                  color: selected ? Brand.primary : Brand.onSurface,
                  fontSize: context.dsSp(13),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// One merchant row (picker sheet): generic merchant glyph + name/category.
/// Trailing check marks an entry already on the allowlist.
class CreateCardMerchantTile extends StatelessWidget {
  const CreateCardMerchantTile({
    super.key,
    required this.name,
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final String category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: context.dsH(10)),
        child: Row(
          children: <Widget>[
            Container(
              width: context.dsW(40),
              height: context.dsW(40),
              decoration: BoxDecoration(
                color: Brand.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(context.dsR(10)),
              ),
              child: Center(
                child: CardPngIcon(
                  CardAssets.allowedMerchants,
                  color: selected ? Brand.primary : Brand.onSurface,
                  size: context.dsW(20),
                ),
              ),
            ),
            SizedBox(width: context.dsW(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    name,
                    style: TextStyle(
                      color: Brand.onSurface,
                      fontSize: context.dsSp(14),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    category,
                    style: TextStyle(
                      color: Brand.onSurfaceVariant,
                      fontSize: context.dsSp(11),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.chevron_right_rounded,
              color: selected ? Brand.primary : Brand.onSurfaceVariant,
              size: context.dsW(20),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A labelled switch row used by the budget top-up / notification cards.
class CreateCardSwitchRow extends StatelessWidget {
  const CreateCardSwitchRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(vertical: context.dsH(8)),
    child: Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: TextStyle(
                  color: Brand.onSurface,
                  fontSize: context.dsSp(14),
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: context.dsH(2)),
              Text(
                subtitle,
                style: TextStyle(
                  color: Brand.onSurfaceVariant,
                  fontSize: context.dsSp(12),
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
        Switch(
          value: value,
          activeThumbColor: Colors.white,
          activeTrackColor: Brand.primary,
          onChanged: onChanged,
        ),
      ],
    ),
  );
}

/// `n/max` character counter aligned under a field.
class CreateCardCounter extends StatelessWidget {
  const CreateCardCounter({
    super.key,
    required this.current,
    required this.max,
  });

  final int current;
  final int max;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerRight,
    child: Text(
      '$current/$max',
      style: TextStyle(
        color: Brand.onSurfaceVariant,
        fontSize: context.dsSp(11),
      ),
    ),
  );
}

/// 32×32 rounded close button shared by the picker sheets.
class CreateCardSheetCloseButton extends StatelessWidget {
  const CreateCardSheetCloseButton({super.key});

  @override
  Widget build(BuildContext context) => Material(
    color: Brand.surfaceContainerHigh,
    borderRadius: BorderRadius.circular(context.dsR(10)),
    child: InkWell(
      onTap: () => Navigator.of(context).pop(),
      borderRadius: BorderRadius.circular(context.dsR(10)),
      child: SizedBox(
        width: 44,
        height: 44,
        child: Icon(Icons.close, color: Brand.onSurface, size: context.dsW(16)),
      ),
    ),
  );
}
