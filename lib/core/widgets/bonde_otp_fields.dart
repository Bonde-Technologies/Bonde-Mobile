import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_palette.dart';
import '../utils/responsive.dart';

/// Reusable OTP entry row used by the email/phone verification screens.
///
/// Drives [controllers]/[focusNodes] owned by the parent (so callers can read
/// the digits for submission) and handles digit-only formatting, auto-advance
/// to the next box and focus-back on clear. [onChanged] fires with the box
/// index after the internal caret logic has run.
class BondeOtpFields extends StatelessWidget {
  const BondeOtpFields({
    super.key,
    required this.controllers,
    required this.focusNodes,
    this.onChanged,
    this.onSubmittedLast,
    this.boxWidth = 68,
    this.boxHeight = 68,
    this.gap = 6,
  });

  final List<TextEditingController> controllers;
  final List<FocusNode> focusNodes;

  /// Called after focus auto-advance, with the box index and new value.
  final void Function(int index, String value)? onChanged;

  /// Called when the last box is submitted (keyboard done).
  final VoidCallback? onSubmittedLast;

  final double boxWidth;
  final double boxHeight;
  final double gap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final effectiveWidth = math.min(
        context.dsW(boxWidth),
        math.max(
          0.0,
          constraints.maxWidth / controllers.length - 2 * context.dsW(gap),
        ),
      );
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(controllers.length, (index) {
          final isLast = index == controllers.length - 1;
          return Padding(
            padding: EdgeInsets.symmetric(horizontal: context.dsW(gap)),
            child: Container(
              // The box must hold the digits at the current platform font scale:
              // a fixed height clips once the OS font grows past the design size.
              width: effectiveWidth,
              height: math.max(
                context.dsH(boxHeight),
                context.fitTextHeight(26, verticalPadding: 4),
              ),
              decoration: BoxDecoration(
                color: const Color(0xFF221E1F).withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(context.dsR(20)),
                border: Border.all(
                  color: controllers[index].text.isNotEmpty
                      ? Brand.primary
                      : Colors.white.withValues(alpha: 0.08),
                  width: controllers[index].text.isNotEmpty ? 1.5 : 1.0,
                ),
              ),
              child: Center(
                child: TextField(
                  controller: controllers[index],
                  focusNode: focusNodes[index],
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(1),
                  ],
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: context.dsSp(26),
                    fontWeight: FontWeight.bold,
                  ),
                  decoration: const InputDecoration(
                    isCollapsed: true,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                  textInputAction: isLast
                      ? TextInputAction.done
                      : TextInputAction.next,
                  onChanged: (value) {
                    if (value.isEmpty && index > 0) {
                      focusNodes[index - 1].requestFocus();
                    } else if (value.isNotEmpty && !isLast) {
                      focusNodes[index + 1].requestFocus();
                    }
                    onChanged?.call(index, value);
                  },
                  onSubmitted: isLast ? (_) => onSubmittedLast?.call() : null,
                ),
              ),
            ),
          );
        }),
      );
    },
  );
}
