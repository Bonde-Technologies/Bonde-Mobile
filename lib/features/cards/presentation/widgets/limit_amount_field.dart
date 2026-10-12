import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/widgets/bonde_text_field.dart';

/// Keeps a free-typed amount in a backend-friendly shape: digits only, at most
/// one decimal separator and at most two decimal places. The value is left as
/// raw text (e.g. `10000` or `1250.5`); destination fields normalize it to a
/// strict two-decimal string before it leaves the feature.
class AmountInputFormatter extends TextInputFormatter {
  const AmountInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final String cleaned = _clean(newValue.text);
    if (cleaned == newValue.text) return newValue;
    return TextEditingValue(
      text: cleaned,
      selection: TextSelection.collapsed(offset: cleaned.length),
    );
  }

  String _clean(String value) {
    final StringBuffer buffer = StringBuffer();
    bool dotSeen = false;
    int decimals = 0;
    for (final int rune in value.runes) {
      final String char = String.fromCharCode(rune);
      if (char == '.') {
        if (dotSeen) continue;
        dotSeen = true;
        buffer.write(char);
      } else if (char.codeUnitAt(0) >= 0x30 && char.codeUnitAt(0) <= 0x39) {
        if (dotSeen) {
          if (decimals >= 2) continue;
          decimals += 1;
        }
        buffer.write(char);
      } else {
        // Drop any other character (letters, currency symbols, spaces).
      }
    }
    return buffer.toString();
  }
}

/// A the amount-shaped text field for the create-card wizard: digits with an
/// optional `.00` suffix, a `₦`-style prefix icon slot and the shared
/// [BondeTextField] styling. The underlying value stays a plain string — see
/// [AmountInputFormatter].
class LimitAmountField extends StatelessWidget {
  const LimitAmountField({
    super.key,
    required this.controller,
    this.label,
    this.hint = '0.00',
    this.errorText,
    this.enabled = true,
    this.prefixIconAsset,
    this.onChanged,
  });

  final TextEditingController controller;
  final String? label;
  final String hint;
  final String? errorText;
  final bool enabled;
  final String? prefixIconAsset;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => BondeTextField(
    controller: controller,
    label: label,
    hint: hint,
    errorText: errorText,
    enabled: enabled,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    prefixIconAsset: prefixIconAsset,
    onChanged: onChanged,
    inputFormatters: const <TextInputFormatter>[AmountInputFormatter()],
  );
}