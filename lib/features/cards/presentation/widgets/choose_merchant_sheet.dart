import 'package:flutter/material.dart';

import '../../../../core/di/di.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/bonde_button.dart';
import '../../../../core/widgets/bonde_text_field.dart';
import '../../data/cards_repository.dart';
import '../card_assets.dart';
import 'create_card_controls.dart';

/// Verified merchants from the user’s card activity.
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
  const _ChooseMerchantSheet({required this.selected, required this.onToggle});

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

  List<String> _merchants = [];
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await getIt<CardsRepository>().finance.list('merchants');
      final counts = <String, int>{};
      for (final row in rows) {
        final name = row['merchantName'] as String;
        counts[name] = (counts[name] ?? 0) + 1;
      }
      if (mounted) {
        setState(
          () => _merchants = counts.keys
              .where((name) => name.isNotEmpty && counts[name] == 1)
              .toList(),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not load verified merchants.');
      }
    }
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
    final matches = _merchants
        .where((name) => name.toLowerCase().contains(query.toLowerCase()))
        .toList();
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
          if (_error != null) Text(_error!),
          if (_merchants.isEmpty && _error == null)
            const Text('Merchants appear after a card purchase attempt.'),
          Expanded(
            child: ListView.separated(
              itemCount: matches.length,
              separatorBuilder: (_, _) =>
                  const Divider(height: 1, color: Brand.outline),
              itemBuilder: (BuildContext context, int index) {
                final entry = matches[index];
                return CreateCardMerchantTile(
                  name: entry,
                  category: 'Verified merchant',
                  selected: _contains(entry),
                  onTap: () => _toggle(entry),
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
