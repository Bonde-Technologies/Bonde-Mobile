import 'package:flutter/material.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/money_formatter.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/bonde_button.dart';
import '../../../../core/widgets/bonde_detail_row.dart';

class WalletPanel extends StatelessWidget {
  const WalletPanel({super.key, required this.child, this.color, this.border});
  final Widget child;
  final Color? color;
  final BorderSide? border;
  @override
  Widget build(BuildContext context) => Material(
    color: color ?? Brand.surfaceContainer,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(context.dsR(16)),
      side: border ?? BorderSide.none,
    ),
    child: SizedBox(
      width: double.infinity,
      child: Padding(padding: EdgeInsets.all(context.dsW(20)), child: child),
    ),
  );
}

class WalletDetailRow extends StatelessWidget {
  const WalletDetailRow(this.label, this.value, {super.key, this.copy = false});
  final String label;
  final String value;
  final bool copy;
  @override
  Widget build(BuildContext context) =>
      BondeDetailRow(label: label, value: value, copy: copy);
}

/// Money entry shared by funding and withdrawals; the stored value is an
/// integer count of minor units, never a floating point amount.
class WalletAmountEntry extends StatefulWidget {
  const WalletAmountEntry({
    super.key,
    required this.currency,
    required this.onContinue,
    this.busy = false,
    this.initialAmount,
    this.header,
    this.label = 'Amount',
    this.showPresets = true,
  });
  final String currency;
  final ValueChanged<String> onContinue;
  final bool busy;
  final String? initialAmount;
  final Widget? header;
  final String label;
  final bool showPresets;
  @override
  State<WalletAmountEntry> createState() => _WalletAmountEntryState();
}

class _WalletAmountEntryState extends State<WalletAmountEntry> {
  static const _letters = {
    '2': 'ABC',
    '3': 'DEF',
    '4': 'GHI',
    '5': 'JKL',
    '6': 'MNO',
    '7': 'PQRS',
    '8': 'TUV',
    '9': 'WXYZ',
  };
  late String _value = widget.initialAmount ?? '';
  String get _amount => _value.isEmpty
      ? '0.00'
      : '${_value.split('.').first}.${_value.contains('.') ? _value.split('.').last.padRight(2, '0') : '00'}';
  void _key(String key) {
    if (widget.busy) return;
    setState(() {
      if (key == 'delete') {
        if (_value.isNotEmpty) _value = _value.substring(0, _value.length - 1);
        return;
      }
      if (key == '.') {
        if (!_value.contains('.')) _value = '${_value.isEmpty ? '0' : _value}.';
        return;
      }
      if (_value.contains('.') && _value.split('.').last.length >= 2) return;
      if (_value.split('.').first.length >= 9 && !_value.contains('.')) return;
      _value = _value == '0' ? key : _value + key;
    });
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: bounds.maxHeight),
        child: Padding(
          padding: EdgeInsets.all(context.dsW(16)),
          child: IntrinsicHeight(
            child: Column(
              children: [
                Column(
                  children: [
                    if (widget.header != null) ...[
                      widget.header!,
                      const SizedBox(height: 20),
                    ],
                    WalletPanel(
                      child: Column(
                        children: [
                          Text(
                            widget.label,
                            style: const TextStyle(
                              color: Brand.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 8),
                          FittedBox(
                            child: Text(
                              MoneyFormatter.format(
                                _amount,
                                prefix: MoneyFormatter.prefixFor(
                                  widget.currency,
                                ),
                              ),
                              style: const TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (widget.showPresets)
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [50, 100, 500, 1000, 5000, 10000]
                            .map(
                              (value) => SizedBox(
                                width:
                                    (bounds.maxWidth - context.dsW(32) - 20) /
                                    3,
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: Brand.surfaceContainer,
                                    disabledBackgroundColor:
                                        Brand.surfaceContainer,
                                    foregroundColor: Brand.onSurface,
                                    disabledForegroundColor: Brand.onSurface,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    side: BorderSide(
                                      width: _amount == '$value.00' ? 1.5 : 1,
                                      color: _amount == '$value.00'
                                          ? Brand.primary
                                          : Brand.outline,
                                    ),
                                  ),
                                  onPressed: widget.busy
                                      ? null
                                      : () => setState(() => _value = '$value'),
                                  child: FittedBox(
                                    child: Text(
                                      MoneyFormatter.format(
                                        '$value',
                                        prefix: MoneyFormatter.prefixFor(
                                          widget.currency,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                  ],
                ),
                Expanded(
                  child: Column(
                    children: [
                      const SizedBox(height: 24),
                      BondeButton.primary(
                        label: 'Continue',
                        isLoading: widget.busy,
                        onPressed:
                            widget.busy || !RegExp(r'[1-9]').hasMatch(_amount)
                            ? null
                            : () => widget.onContinue(_amount),
                      ),
                      const SizedBox(height: 20),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            for (final row in [
                              ['1', '2', '3'],
                              ['4', '5', '6'],
                              ['7', '8', '9'],
                              ['.', '0', 'delete'],
                            ])
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  children: [
                                    for (final key in row)
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                          ),
                                          child: FilledButton(
                                            style: FilledButton.styleFrom(
                                              backgroundColor:
                                                  Brand.surfaceContainer,
                                              disabledBackgroundColor:
                                                  Brand.surfaceContainer,
                                              foregroundColor: Brand.onSurface,
                                              disabledForegroundColor:
                                                  Brand.onSurface,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              minimumSize: const Size(0, 52),
                                            ),
                                            onPressed: widget.busy
                                                ? null
                                                : () => _key(key),
                                            child: key == 'delete'
                                                ? const Icon(
                                                    Icons.backspace_outlined,
                                                    semanticLabel:
                                                        'Delete digit',
                                                  )
                                                : Column(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Text(
                                                        key,
                                                        style: const TextStyle(
                                                          fontSize: 20,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                        ),
                                                      ),
                                                      if (_letters[key] != null)
                                                        Text(
                                                          _letters[key]!,
                                                          style: const TextStyle(
                                                            color: Brand
                                                                .onSurfaceVariant,
                                                            fontSize: 9,
                                                            letterSpacing: 1.5,
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

Future<T?> showWalletSheet<T>(
  BuildContext context,
  Widget child, {
  bool dismissible = true,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  isDismissible: dismissible,
  enableDrag: dismissible,
  backgroundColor: Colors.transparent,
  builder: (context) => SafeArea(
    child: Container(
      decoration: const BoxDecoration(
        color: Brand.surfaceContainer,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.all(24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                tooltip: 'Close',
                style: IconButton.styleFrom(
                  backgroundColor: Brand.surfaceContainerHigh,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, size: 18),
              ),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    ),
  ),
);
