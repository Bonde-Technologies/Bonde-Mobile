import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/bonde_button.dart';
import '../../../../core/widgets/bonde_text_field.dart';
import '../card_assets.dart';
import 'create_card_controls.dart';
import 'merchant_catalog.dart';

/// Mock's `Choose Merchant` sheet. There is no vendor catalog on the backend,
/// so the bundled [merchantCatalog] supplies suggestions; a query with no exact
/// match still offers an "add custom" row, keeping the free-text path.
Future<void> showChooseMerchantSheet({
  required BuildContext context,
  required List<String> selected,
  required ValueChanged<String> onToggle,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) => _ChooseMerchantSheet(selected: selected, onToggle: onToggle),
);

class _ChooseMerchantSheet extends StatefulWidget {
  const _ChooseMerchantSheet({
    required this.selected,
    required this.onToggle,
  });

  final List<String> selected;
  final ValueChanged<String> onToggle;

  @override
  State<_ChooseMerchantSheet> createState() => _ChooseMerchantSheetState();
}

class _ChooseMerchantSheetState extends State<_ChooseMerchantSheet> {
  final TextEditingController _query = TextEditingController();
  late final Set<String> _selected = widget.selected.toSet();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  bool _contains(String name) =>
      _selected.any((String s) => s.toLowerCase() == name.toLowerCase());

  void _toggle(String name) {
    setState(() {
      if (!_selected.remove(name)) _selected.add(name);
    });
    widget.onToggle(name);
  }

  @override
  Widget build(BuildContext context) {
    final String query = _query.text.trim();
    final List<MerchantCatalogEntry> matches = merchantCatalog
        .where((MerchantCatalogEntry e) => e.matches(query))
        .toList();
    final bool canAddCustom =
        query.isNotEmpty &&
        !merchantCatalog.any(
          (MerchantCatalogEntry e) =>
              e.name.toLowerCase() == query.toLowerCase(),
        ) &&
        !_contains(query);

    return Container(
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
                'Choose Merchant',
                style: TextStyle(
                  color: Brand.onSurface,
                  fontSize: context.dsSp(18),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const CreateCardSheetCloseButton(),
            ],
          ),
          SizedBox(height: context.dsH(4)),
          Text(
            'Select the merchants that can use this card. Transactions at '
            'other merchants will be declined.',
            style: TextStyle(
              color: Brand.onSurfaceVariant,
              fontSize: context.dsSp(12),
              height: 1.3,
            ),
          ),
          SizedBox(height: context.dsH(16)),
          BondeTextField(
            controller: _query,
            hint: 'Search merchants',
            prefixIconAsset: CardAssets.search,
            onChanged: (_) => setState(() {}),
          ),
          SizedBox(height: context.dsH(8)),
          Expanded(
            child: ListView.separated(
              itemCount: matches.length + (canAddCustom ? 1 : 0),
              separatorBuilder: (_, _) =>
                  const Divider(height: 1, color: Brand.outline),
              itemBuilder: (BuildContext context, int index) {
                if (canAddCustom && index == 0) {
                  return CreateCardMerchantTile(
                    name: query,
                    category: 'Add custom merchant',
                    selected: false,
                    onTap: () => _toggle(query),
                  );
                }
                final MerchantCatalogEntry entry =
                    matches[index - (canAddCustom ? 1 : 0)];
                return CreateCardMerchantTile(
                  name: entry.name,
                  category: entry.category,
                  selected: _contains(entry.name),
                  onTap: () => _toggle(entry.name),
                );
              },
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
}
