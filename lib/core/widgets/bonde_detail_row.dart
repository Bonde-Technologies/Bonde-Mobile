import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../di/di.dart';
import '../services/ui_feedback_service.dart';
import '../theme/app_palette.dart';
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
  });
  final String label, value;
  final bool copy;
  final double? fontSize;
  final String? copyTooltip;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(vertical: context.dsH(8)),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Text(
            label,
            style: TextStyle(
              color: Brand.onSurfaceVariant,
              fontSize: fontSize == null ? null : context.dsSp(fontSize!),
            ),
          ),
        ),
        SizedBox(width: context.dsW(12)),
        Expanded(
          flex: 5,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: fontSize == null ? null : context.dsSp(fontSize!),
            ),
          ),
        ),
        if (copy)
          IconButton(
            tooltip: copyTooltip ?? 'Copy $label',
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.copy_outlined, size: context.dsW(16)),
            onPressed: () => copyBondeValue(value, message: '$label copied'),
          ),
      ],
    ),
  );
}
