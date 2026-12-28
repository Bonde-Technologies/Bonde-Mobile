import 'package:flutter/material.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/dashed_border_painter.dart';

/// Transaction-specific surfaces from screens/transactions, without changing
/// the appearance of other features that share Bonde widgets.
abstract final class TransactionColors {
  static const background = Color(0xFF121212);
  static const surface = Color(0xFF1B1B1D);
  static const border = Color(0xFF2C2C2E);
  static const muted = Color(0xFF9A9FA8);
  static const success = Color(0xFF43B02A);
  static const pending = Color(0xFFE2CC00);
  static const failed = Color(0xFFFF163D);
}

class TransactionDivider extends StatelessWidget {
  const TransactionDivider({super.key});
  @override
  Widget build(BuildContext context) => DashedBorder(
    color: TransactionColors.border,
    horizontalLine: true,
    strokeWidth: 1,
    borderRadius: 0,
    dashWidth: context.dsW(4),
    dashSpace: context.dsW(4),
    child: const SizedBox(height: 1, width: double.infinity),
  );
}
