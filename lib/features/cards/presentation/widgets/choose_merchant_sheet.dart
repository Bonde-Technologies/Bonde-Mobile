import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/di/di.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/bonde_button.dart';
import '../../data/cards_repository.dart';
import '../cards_action_owner.dart';
import 'cards_design.dart';
import 'create_card_controls.dart';

Future<void> showChooseMerchantSheet({
  required BuildContext context,
  required List<String> selected,
  required ValueChanged<String> onToggle,
  void Function(String id, String label)? onLabel,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => CardsDesign(
    child: _MerchantPicker(
      selected: selected,
      onToggle: onToggle,
      onLabel: onLabel,
    ),
  ),
);

class _MerchantPicker extends StatefulWidget {
  const _MerchantPicker({
    required this.selected,
    required this.onToggle,
    this.onLabel,
  });
  final List<String> selected;
  final ValueChanged<String> onToggle;
  final void Function(String, String)? onLabel;
  @override
  State<_MerchantPicker> createState() => _MerchantPickerState();
}

class _MerchantPickerState extends State<_MerchantPicker> {
  late CardsSessionLease _lease;
  final _query = TextEditingController();
  late final _selected = widget.selected.toSet();
  List<Map<String, dynamic>> _rows = [];
  String? _cursor, _error;
  bool _loading = false;
  int _generation = 0;
  Timer? _debounce;
  @override
  void initState() {
    super.initState();
    _lease = CardsSessionLease(context);
    _load();
  }

  @override
  void dispose() {
    _generation++;
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  Future<void> _load({bool more = false}) async {
    if (!_lease.active) return;
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await getIt<CardsRepository>().merchantChoices(
        q: _query.text.trim(),
        cursor: more ? _cursor : null,
      );
      if (!_lease.active || generation != _generation) return;
      setState(() {
        final rows = (data['items'] as List).cast<Map<String, dynamic>>();
        _rows = more ? [..._rows, ...rows] : rows;
        _cursor = data['nextCursor'] as String?;
      });
    } catch (_) {
      if (_lease.active && generation == _generation) {
        setState(() => _error = 'Could not load merchants. Try again.');
      }
    } finally {
      if (_lease.active && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(
      top: false,
      child: SizedBox(
        height:
            (MediaQuery.sizeOf(context).height -
                MediaQuery.viewInsetsOf(context).bottom) *
            .85,
        child: Padding(
          padding: const EdgeInsets.all(16),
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
                      'Choose Merchant',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Select verified merchants. Other merchants will be declined.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Brand.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _query,
                      decoration: cardSearchDecoration('Search merchants'),
                      onChanged: (_) {
                        _debounce?.cancel();
                        _generation++;
                        _debounce = Timer(
                          const Duration(milliseconds: 300),
                          () => _load(),
                        );
                      },
                    ),
                    if (_error != null)
                      TextButton(onPressed: _load, child: Text(_error!)),
                    if (_loading) const LinearProgressIndicator(),
                    if (_rows.isEmpty && !_loading)
                      const ListTile(
                        title: Text('No verified matches'),
                        subtitle: Text(
                          'Enter an intended merchant in the card form and confirm its identity after a declined checkout.',
                        ),
                      ),
                    for (final row in _rows)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        secondary: CircleAvatar(
                          backgroundColor: const Color(0xFF2A292B),
                          child: Text(
                            '${row['label']}'.isEmpty
                                ? '?'
                                : '${row['label']}'[0].toUpperCase(),
                          ),
                        ),
                        title: Text(
                          row['label'] as String,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        subtitle: Text(
                          [
                            if (row['source'] == 'CATALOG') 'Reviewed catalog',
                            if (row['country'] != null) '${row['country']}',
                            if (row['descriptor'] != null)
                              '${row['descriptor']}',
                          ].join(' · '),
                          style: const TextStyle(fontSize: 12),
                        ),
                        value: _selected.contains(row['id']),
                        onChanged: (_) {
                          if (!_lease.active) return;
                          final id = row['id'] as String;
                          setState(() {
                            if (!_selected.remove(id)) _selected.add(id);
                          });
                          widget.onLabel?.call(id, row['label'] as String);
                          widget.onToggle(id);
                        },
                      ),
                    if (_cursor != null)
                      TextButton(
                        onPressed: _loading ? null : () => _load(more: true),
                        child: const Text('Load more'),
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
    ),
  );
}
