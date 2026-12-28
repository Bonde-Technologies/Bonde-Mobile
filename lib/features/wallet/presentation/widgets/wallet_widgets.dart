import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/di/di.dart';
import '../../../../core/services/ui_feedback_service.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/money_formatter.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/bonde_button.dart';
import '../../../../core/widgets/bonde_snackbar.dart';
import '../../../approvals/presentation/approval_action_owner.dart';
import '../wallet_ownership.dart';

class WalletPanel extends StatelessWidget {
  const WalletPanel({
    super.key,
    required this.child,
    this.color,
    this.border,
    this.padding = const EdgeInsets.all(16),
  });
  final EdgeInsetsGeometry padding;
  final Widget child;
  final Color? color;
  final BorderSide? border;
  @override
  Widget build(BuildContext context) => Material(
    color: color ?? const Color(0xFF1B1B1D),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: border ?? const BorderSide(color: Color(0xFF232225)),
    ),
    child: SizedBox(
      width: double.infinity,
      child: Padding(padding: padding, child: child),
    ),
  );
}

class WalletDetailRow extends StatelessWidget {
  const WalletDetailRow(this.label, this.value, {super.key, this.copy = false});
  final String label, value;
  final bool copy;
  Future<void> _copy(BuildContext context) async {
    final owner = ApprovalActionOwner(context);
    try {
      if (!owner.active) return;
      await Clipboard.setData(ClipboardData(text: value));
      if (owner.active) {
        getIt<UiFeedbackService>().showSnackBar(
          '$label copied',
          type: FeedbackType.success,
        );
      }
    } finally {
      owner.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: LayoutBuilder(
      builder: (context, bounds) {
        final labelText = Text(
          label,
          style: const TextStyle(fontSize: 12, color: Brand.onSurfaceVariant),
        );
        final valueText = Text(
          value,
          textAlign: MediaQuery.textScalerOf(context).scale(1) > 1.3
              ? TextAlign.start
              : TextAlign.end,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        );
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: MediaQuery.textScalerOf(context).scale(1) > 1.3
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        labelText,
                        const SizedBox(height: 6),
                        valueText,
                      ],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: labelText),
                        const SizedBox(width: 12),
                        Flexible(flex: 4, child: valueText),
                      ],
                    ),
            ),
            if (copy)
              IconButton(
                tooltip: 'Copy $label',
                onPressed: () => _copy(context),
                icon: const Icon(Icons.copy_outlined, size: 18),
              ),
          ],
        );
      },
    ),
  );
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
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                children: [
                  WalletPanel(
                    child: Column(
                      children: [
                        Text(
                          widget.label,
                          style: const TextStyle(color: Brand.onSurfaceVariant),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          MoneyFormatter.format(
                            _amount,
                            prefix: widget.currency == 'USD'
                                ? r'$'
                                : MoneyFormatter.prefixFor(widget.currency),
                          ),
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 20,
                            height: 1.3,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (widget.showPresets)
                    LayoutBuilder(
                      builder: (context, size) => Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [50, 100, 500, 1000, 5000, 10000]
                            .map(
                              (value) => SizedBox(
                                width:
                                    MediaQuery.textScalerOf(context).scale(1) >
                                        1.3
                                    ? (size.maxWidth - 10) / 2
                                    : (size.maxWidth - 20) / 3,
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 10,
                                    ),
                                    minimumSize: const Size(44, 44),
                                    backgroundColor: const Color(0xFF1B1B1D),
                                    disabledBackgroundColor: const Color(
                                      0xFF1B1B1D,
                                    ),
                                    foregroundColor: const Color(0xFFFFFFFF),
                                    disabledForegroundColor: const Color(
                                      0xFF515153,
                                    ),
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
                                  child: Text(
                                    MoneyFormatter.format(
                                      '$value',
                                      prefix: widget.currency == 'USD'
                                          ? r'$'
                                          : MoneyFormatter.prefixFor(
                                              widget.currency,
                                            ),
                                    ),
                                    style: const TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  if (widget.header != null) ...[
                    const SizedBox(height: 16),
                    widget.header!,
                  ],
                ],
              ),
              Column(
                children: [
                  const SizedBox(height: 24),
                  BondeButton.primary(
                    label: widget.busy ? 'Please wait…' : 'Continue',
                    borderRadius: 28,
                    onPressed:
                        widget.busy || !RegExp(r'[1-9]').hasMatch(_amount)
                        ? null
                        : () => widget.onContinue(_amount),
                  ),
                  const SizedBox(height: 20),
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
                                    backgroundColor: const Color(0xFF737373),
                                    disabledBackgroundColor: const Color(
                                      0xFFB5B5B5,
                                    ),
                                    foregroundColor: const Color(0xFFFFFFFF),
                                    disabledForegroundColor: const Color(
                                      0xFF515153,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    minimumSize: Size(
                                      44,
                                      (MediaQuery.textScalerOf(
                                                context,
                                              ).scale(34.8) +
                                              16)
                                          .clamp(52.0, double.infinity),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 8,
                                    ),
                                    textStyle: const TextStyle(
                                      fontFamily: 'Geist',
                                    ),
                                  ),
                                  onPressed: widget.busy
                                      ? null
                                      : () => _key(key),
                                  child: key == 'delete'
                                      ? const Icon(
                                          Icons.backspace_outlined,
                                          semanticLabel: 'Delete digit',
                                        )
                                      : Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              key,
                                              style: const TextStyle(
                                                fontSize: 20,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            if (_letters[key] != null)
                                              Text(
                                                _letters[key]!,
                                                style: const TextStyle(
                                                  color: Color(0xFFFFFFFF),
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
            ],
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

/// One sheet result, shared by the close affordance and every content action.
/// The caller's action owner waits for the reverse transition before continuing.
Future<T?> showWalletActionSheet<T>(
  BuildContext context,
  Widget Function(ValueChanged<T?> close) content,
) {
  var closed = false;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      void close(T? result) {
        if (closed ||
            !sheetContext.mounted ||
            ModalRoute.of(sheetContext)?.isCurrent != true) {
          return;
        }
        closed = true;
        Navigator.of(sheetContext).pop(result);
      }

      return WalletSessionGuard(
        child: Container(
          decoration: const BoxDecoration(
            color: Color(0xFF1B1B1D),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: EdgeInsets.fromLTRB(
            24,
            16,
            24,
            24 + MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    tooltip: 'Close',
                    onPressed: () => close(null),
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFF29292B),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.close, size: 18),
                  ),
                ),
                const SizedBox(height: 12),
                content(close),
              ],
            ),
          ),
        ),
      );
    },
  );
}
