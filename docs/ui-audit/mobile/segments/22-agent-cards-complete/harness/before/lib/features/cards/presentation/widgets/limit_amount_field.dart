import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'card_png_icon.dart';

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

/// Money field for the create-card wizard: digits with an optional `.00`
/// suffix and a `₦`-style prefix icon slot.
///
/// When [emphasized] is true the border is brand-orange in every state — the
/// mock uses that treatment for the budget / maximum-spend inputs.
class LimitAmountField extends StatelessWidget {
  const LimitAmountField({
    super.key,
    required this.controller,
    this.label,
    this.hint = '0.00',
    this.errorText,
    this.enabled = true,
    this.emphasized = false,
    this.prefixIconAsset,
    this.onChanged,
  });

  final TextEditingController controller;
  final String? label;
  final String hint;
  final String? errorText;
  final bool enabled;
  final bool emphasized;
  final String? prefixIconAsset;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final Color border = emphasized ? Brand.primary : Brand.outline;
    final OutlineInputBorder enabledBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(context.dsR(12)),
      borderSide: BorderSide(color: border, width: emphasized ? 1.5 : 1),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (label case final String label?) ...<Widget>[
          Text(
            label,
            style: TextStyle(
              color: Brand.onSurfaceVariant,
              fontSize: context.dsSp(13),
            ),
          ),
          SizedBox(height: context.dsH(8)),
        ],
        TextField(
          controller: controller,
          enabled: enabled,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: onChanged,
          inputFormatters: const <TextInputFormatter>[AmountInputFormatter()],
          style: TextStyle(
            color: Brand.onSurface,
            fontSize: context.dsSp(16),
            fontWeight: FontWeight.w700,
          ),
          decoration: InputDecoration(
            hintText: hint,
            errorText: errorText,
            filled: true,
            fillColor: Brand.surfaceContainerHigh,
            contentPadding: EdgeInsets.symmetric(
              horizontal: context.dsW(16),
              vertical: context.dsH(14),
            ),
            prefixIcon: prefixIconAsset == null
                ? null
                : Padding(
                    padding: EdgeInsets.symmetric(horizontal: context.dsW(12)),
                    child: CardPngIcon(
                      prefixIconAsset!,
                      color: Brand.fieldIcon,
                      size: context.dsW(22),
                    ),
                  ),
            enabledBorder: enabledBorder,
            disabledBorder: enabledBorder,
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(context.dsR(12)),
              borderSide: BorderSide(
                color: Brand.primary,
                width: emphasized ? 1.5 : 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
