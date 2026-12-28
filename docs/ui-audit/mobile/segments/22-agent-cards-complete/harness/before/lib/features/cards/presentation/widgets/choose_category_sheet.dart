import 'package:flutter/material.dart';

import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import '../../data/card_models.dart';
import 'create_card_controls.dart';

/// Mock's `Choose Category` sheet: a 2-column grid of every restricted
/// category with a pill `Done` CTA. Selection stays live in the parent via
/// [onToggle]; the sheet mirrors it locally so tiles reflect taps immediately.
Future<void> showChooseCategorySheet({
  required BuildContext context,
  required Set<CardRestrictedCategory> selected,
  required ValueChanged<CardRestrictedCategory> onToggle,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) => _ChooseCategorySheet(selected: selected, onToggle: onToggle),
);

class _ChooseCategorySheet extends StatefulWidget {
  const _ChooseCategorySheet({required this.selected, required this.onToggle});

  final Set<CardRestrictedCategory> selected;
  final ValueChanged<CardRestrictedCategory> onToggle;

  @override
  State<_ChooseCategorySheet> createState() => _ChooseCategorySheetState();
}

class _ChooseCategorySheetState extends State<_ChooseCategorySheet> {
  late final Set<CardRestrictedCategory> _selected =
      Set<CardRestrictedCategory>.of(widget.selected);

  void _toggle(CardRestrictedCategory category) {
    setState(() {
      if (!_selected.add(category)) _selected.remove(category);
    });
    widget.onToggle(category);
  }

  @override
  Widget build(BuildContext context) => Container(
    height: MediaQuery.sizeOf(context).height * 0.75,
    padding: EdgeInsets.all(context.dsW(20)),
    decoration: BoxDecoration(
      color: Brand.surfaceContainer,
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(context.dsR(24)),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(
              'Choose Category',
              style: TextStyle(
                color: Brand.onSurface,
                fontSize: context.dsSp(18),
                fontWeight: FontWeight.w700,
              ),
            ),
            const CreateCardSheetCloseButton(),
          ],
        ),
        SizedBox(height: context.dsH(16)),
        Expanded(
          child: GridView.count(
            crossAxisCount: 2,
            mainAxisSpacing: context.dsH(10),
            crossAxisSpacing: context.dsW(10),
            childAspectRatio: 2.5,
            children: <Widget>[
              for (final CardRestrictedCategory category
                  in CardRestrictedCategory.values)
                CreateCardCategoryTile(
                  category: category,
                  selected: _selected.contains(category),
                  onTap: () => _toggle(category),
                ),
            ],
          ),
        ),
        SizedBox(height: context.dsH(16)),
        BondeButton.primary(
          label: 'Done',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    ),
  );
}
