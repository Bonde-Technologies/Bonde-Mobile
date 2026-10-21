import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../di/di.dart';
import '../services/ui_feedback_service.dart';
import '../utils/responsive.dart';

/// Shared clipboard feedback for detail rows and standalone copy actions.
Future<void> copyBondeValue(
  String value, {
  String message = 'Copied to clipboard',
}) async {
  try {
    await Clipboard.setData(ClipboardData(text: value));
    getIt<UiFeedbackService>().showSnackBar(message);
  } catch (_) {
    getIt<UiFeedbackService>().showSnackBar(
      'Could not copy. Please try again.',
    );
  }
}

/// Responsive label/value row shared by wallet and transaction details.
class BondeDetailRow extends StatelessWidget {
  const BondeDetailRow({
    super.key,
    required this.label,
    required this.value,
    this.copy = false,
    this.fontSize,
    this.copyTooltip,
    this.valueColor,
    this.labelColor,
    this.emphasized = false,
    this.verticalPadding = 8,
    this.copyButtonSize,
    this.lineHeight,
    this.labelFlex = 4,
    this.valueFlex = 5,
  });
  final String label, value;
  final bool copy;
  final double? fontSize;
  final String? copyTooltip;
  final Color? valueColor, labelColor;
  final bool emphasized;
  final double verticalPadding;
  final double? copyButtonSize, lineHeight;
  final int labelFlex, valueFlex;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(vertical: context.dsH(verticalPadding)),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: labelFlex,
          child: Text(
            label,
            style: TextStyle(
              color: emphasized
                  ? Theme.of(context).colorScheme.onSurface
                  : labelColor ??
                        Theme.of(context).colorScheme.onSurfaceVariant,
              height: lineHeight,
              fontWeight: emphasized ? FontWeight.bold : FontWeight.normal,
              fontSize: fontSize == null ? null : context.dsSp(fontSize!),
            ),
          ),
        ),
        SizedBox(width: context.dsW(12)),
        Expanded(
          flex: valueFlex,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontWeight: emphasized ? FontWeight.bold : FontWeight.w500,
              color: valueColor,
              height: lineHeight,
              fontSize: fontSize == null ? null : context.dsSp(fontSize!),
            ),
          ),
        ),
        if (copy)
          SizedBox(
            width: copyButtonSize == null ? null : context.dsW(copyButtonSize!),
            height: copyButtonSize == null
                ? null
                : context.dsW(copyButtonSize!),
            child: IconButton(
              padding: copyButtonSize == null ? null : EdgeInsets.zero,
              tooltip: copyTooltip ?? 'Copy $label',
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.copy_outlined, size: context.dsW(16)),
              onPressed: () => copyBondeValue(value, message: '$label copied'),
            ),
          ),
      ],
    ),
  );
}
