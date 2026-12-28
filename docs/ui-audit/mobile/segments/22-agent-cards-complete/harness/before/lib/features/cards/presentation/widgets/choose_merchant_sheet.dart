import 'dart:async';
import 'package:flutter/material.dart';
import 'package:bonde/core/di/di.dart';
import '../../data/cards_repository.dart';

Future<void> showChooseMerchantSheet({
  required BuildContext context,
  required List<String> selected,
  required ValueChanged<String> onToggle,
  void Function(String id, String label)? onLabel,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) =>
      _MerchantPicker(selected: selected, onToggle: onToggle, onLabel: onLabel),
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
      if (!mounted || generation != _generation) return;
      setState(() {
        final rows = (data['items'] as List).cast<Map<String, dynamic>>();
        _rows = more ? [..._rows, ...rows] : rows;
        _cursor = data['nextCursor'] as String?;
      });
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _error = 'Could not load merchants. Try again.');
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SizedBox(
      height: MediaQuery.sizeOf(context).height * .75,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text(
              'Choose verified merchants',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            TextField(
              controller: _query,
              decoration: const InputDecoration(labelText: 'Search merchants'),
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
            Expanded(
              child: ListView(
                children: [
                  if (_rows.isEmpty && !_loading)
                    const ListTile(
                      title: Text('No verified matches'),
                      subtitle: Text(
                        'You can enter an intended merchant in the card form and confirm its identity after a declined checkout.',
                      ),
                    ),
                  for (final row in _rows)
                    CheckboxListTile(
                      title: Text(row['label'] as String),
                      subtitle: Text(
                        '${row['source'] == 'CATALOG' ? 'Reviewed catalog' : row['country']} · ${row['descriptor']}',
                      ),
                      value: _selected.contains(row['id']),
                      onChanged: (_) {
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
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    ),
  );
}
