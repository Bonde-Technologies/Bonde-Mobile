import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'auth_entry_widgets.dart';

class RecoveryBackScope extends StatelessWidget {
  const RecoveryBackScope({
    super.key,
    required this.onBack,
    required this.child,
  });
  final VoidCallback onBack;
  final Widget child;
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop) onBack();
    },
    child: child,
  );
}

class RecoverySubtitle extends StatelessWidget {
  const RecoverySubtitle(
    this.text, {
    super.key,
    this.color = authEntryMuted,
    this.child,
  });
  final String text;
  final Color color;
  final Widget? child;
  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 316),
      child:
          child ??
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Geist',
              fontSize: 14,
              height: 18 / 14,
              color: color,
            ),
          ),
    ),
  );
}

/// Recovery-only OTP row. A complete pasted/autofilled code replaces all four
/// cells; partial pastes continue from the selected cell. Other OTP flows keep
/// their existing widgets until their own segment review.
class RecoveryOtpFields extends StatelessWidget {
  const RecoveryOtpFields({
    super.key,
    required this.controllers,
    required this.focusNodes,
    required this.onChanged,
    required this.onSubmitted,
    this.enabled = true,
  });
  final List<TextEditingController> controllers;
  final List<FocusNode> focusNodes;
  final VoidCallback onChanged, onSubmitted;
  final bool enabled;

  void _change(int index, String value) {
    if (value.length > 1) {
      final start = value.length == 4 ? 0 : index;
      if (value.length == 4) {
        for (final c in controllers) {
          c.clear();
        }
      }
      for (
        var offset = 0;
        offset < value.length && start + offset < 4;
        offset++
      ) {
        controllers[start + offset].value = TextEditingValue(
          text: value[offset],
          selection: const TextSelection.collapsed(offset: 1),
        );
      }
      focusNodes[math.min(start + value.length, 3)].requestFocus();
    } else {
      controllers[index].value = TextEditingValue(
        text: value,
        selection: TextSelection.collapsed(offset: value.length),
      );
      if (value.isEmpty && index > 0) {
        focusNodes[index - 1].requestFocus();
      } else if (value.isNotEmpty && index < 3) {
        focusNodes[index + 1].requestFocus();
      }
    }
    onChanged();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = math.min(
        64.0,
        math.max(0.0, (constraints.maxWidth - 36) / 4),
      );
      final height = math.max(
        64.0,
        MediaQuery.textScalerOf(context).scale(24) * 1.2 + 16,
      );
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(4, (index) {
          final highlighted =
              controllers[index].text.isNotEmpty || focusNodes[index].hasFocus;
          return Padding(
            padding: EdgeInsets.only(right: index < 3 ? 12 : 0),
            child: Container(
              key: ValueKey('recovery-otp-box-$index'),
              width: width,
              height: height,
              decoration: BoxDecoration(
                color: const Color(0x0EFFFFFF),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: highlighted
                      ? authEntryOrange
                      : const Color(0x14FFFFFF),
                  width: highlighted ? 1.5 : 1,
                ),
              ),
              child: Center(
                child: Focus(
                  onFocusChange: (_) => onChanged(),
                  child: Semantics(
                    label: 'Digit ${index + 1} of 4',
                    child: TextField(
                      controller: controllers[index],
                      focusNode: focusNodes[index],
                      enabled: enabled,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      textInputAction: index == 3
                          ? TextInputAction.done
                          : TextInputAction.next,
                      autofillHints: index == 0
                          ? const [AutofillHints.oneTimeCode]
                          : null,
                      autocorrect: false,
                      enableSuggestions: false,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(4),
                      ],
                      onTap: () => controllers[index].selection = TextSelection(
                        baseOffset: 0,
                        extentOffset: controllers[index].text.length,
                      ),
                      onChanged: (value) => _change(index, value),
                      onSubmitted: (_) {
                        if (index == 3) {
                          onSubmitted();
                        } else {
                          focusNodes[index + 1].requestFocus();
                        }
                      },
                      style: const TextStyle(
                        fontFamily: 'Geist',
                        fontSize: 24,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                      decoration: const InputDecoration(
                        isCollapsed: true,
                        filled: false,
                        contentPadding: EdgeInsets.zero,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      );
    },
  );
}
