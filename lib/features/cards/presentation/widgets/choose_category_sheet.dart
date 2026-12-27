import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/bonde_button.dart';
import '../../data/card_models.dart';
import '../cards_action_owner.dart';
import 'cards_design.dart';
import 'create_card_controls.dart';

Future<void> showChooseCategorySheet({
  required BuildContext context,
  required Set<CardRestrictedCategory> selected,
  required ValueChanged<CardRestrictedCategory> onToggle,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) => CardsDesign(
    child: _Categories(selected: selected, onToggle: onToggle),
  ),
);

class _Categories extends StatefulWidget {
  const _Categories({required this.selected, required this.onToggle});
  final Set<CardRestrictedCategory> selected;
  final ValueChanged<CardRestrictedCategory> onToggle;
  @override
  State<_Categories> createState() => _CategoriesState();
}

class _CategoriesState extends State<_Categories> {
  late final CardsSessionLease _lease = CardsSessionLease(context);
  final query = TextEditingController();
  late final selected = {...widget.selected};
  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(
      top: false,
      child: Container(
        height:
            (MediaQuery.sizeOf(context).height -
                MediaQuery.viewInsetsOf(context).bottom) *
            .85,
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: Color(0xFF1B1B1D),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: CreateCardSheetCloseButton(),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Choose Category',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Select the spending categories this card can be used for.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Brand.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: query,
                    decoration: cardSearchDecoration('Search Category'),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, box) {
                      final single =
                          box.maxWidth < 310 ||
                          MediaQuery.textScalerOf(context).scale(14) > 20;
                      final matches = CardRestrictedCategory.values
                          .where(
                            (c) => c.displayLabel.toLowerCase().contains(
                              query.text.trim().toLowerCase(),
                            ),
                          )
                          .toList();
                      if (matches.isEmpty) {
                        return const Text('No matching categories.');
                      }
                      return Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final c in matches)
                            SizedBox(
                              width: single
                                  ? box.maxWidth
                                  : (box.maxWidth - 10) / 2,
                              child: CreateCardCategoryTile(
                                category: c,
                                selected: selected.contains(c),
                                onTap: () {
                                  if (!_lease.active) return;
                                  setState(() {
                                    if (!selected.add(c)) selected.remove(c);
                                  });
                                  widget.onToggle(c);
                                },
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            BondeButton.primary(
              label: 'Done',
              borderRadius: 28,
              showProcessing: false,
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    ),
  );
}
