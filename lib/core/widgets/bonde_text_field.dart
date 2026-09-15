import 'package:flutter/material.dart';

/// Bonde text field with label, optional password visibility toggle and
/// inline error message.
class BondeTextField extends StatefulWidget {
  const BondeTextField({
    super.key,
    required this.controller,
    this.label,
    required this.hint,
    this.errorText,
    this.isPassword = false,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.enabled = true,
    this.onSubmitted,
    this.prefixIcon,
    this.suffixIcon,
    this.maxLines = 1,
    this.autofillHints,
    this.focusNode,
    this.onChanged,
  });

  final TextEditingController controller;
  final String? label;
  final String hint;
  final String? errorText;
  final bool isPassword;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final bool enabled;
  final ValueChanged<String>? onSubmitted;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final int maxLines;
  final Iterable<String>? autofillHints;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;

  @override
  State<BondeTextField> createState() => _BondeTextFieldState();
}

class _BondeTextFieldState extends State<BondeTextField> {
  late bool _obscured = widget.obscureText || widget.isPassword;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (widget.label case final label?) ...[
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
      ],
      TextField(
        controller: widget.controller,
        enabled: widget.enabled,
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        obscureText: _obscured,
        maxLines: widget.isPassword ? 1 : widget.maxLines,
        onSubmitted: widget.onSubmitted,
        onChanged: widget.onChanged,
        focusNode: widget.focusNode,
        autofillHints: widget.autofillHints,
        decoration: InputDecoration(
          hintText: widget.hint,
          errorText: widget.errorText,
          prefixIcon: widget.prefixIcon != null
              ? Icon(widget.prefixIcon, size: 22)
              : null,
          suffixIcon: widget.isPassword
              ? IconButton(
                  onPressed: () => setState(() => _obscured = !_obscured),
                  icon: Icon(
                    _obscured
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 22,
                  ),
                  tooltip: _obscured ? 'Show' : 'Hide',
                )
              : widget.suffixIcon,
        ),
      ),
    ],
  );
}
