import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_palette.dart';
import '../utils/responsive.dart';

/// Bonde text field with label, optional password visibility toggle, inline
/// error message, prefix/suffix icons and multiline support.
///
/// Visual styling is inherited from the shared [Theme] `inputDecorationTheme`
/// (translucent fill, subtle border, brand focus). Convenience constructors:
/// - [BondeTextField.emailOrPhone] — email/phone input (mail icon)
/// - [BondeTextField.password] — obscured input (lock icon + visibility toggle)
/// - [BondeTextField.name] — full-name input (person icon)
/// - [BondeTextField.multiline] — auto-height textarea
class BondeTextField extends StatefulWidget {
  const BondeTextField({
    super.key,
    required this.controller,
    this.label,
    this.hint = '',
    this.errorText,
    this.isPassword = false,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.enabled = true,
    this.onSubmitted,
    this.prefixIcon,
    this.prefixIconAsset,
    this.suffixIcon,
    this.maxLines = 1,
    this.minLines,
    this.autofillHints,
    this.focusNode,
    this.onChanged,
    this.inputFormatters,
  });

  const BondeTextField.emailOrPhone({
    super.key,
    required this.controller,
    this.label,
    this.hint = 'Email or Phone Number',
    this.errorText,
    this.textInputAction,
    this.enabled = true,
    this.onSubmitted,
    this.autofillHints,
    this.focusNode,
    this.onChanged,
  }) : isPassword = false,
       obscureText = false,
       keyboardType = TextInputType.emailAddress,
       prefixIcon = null,
       prefixIconAsset = 'assets/icons/input/email.png',
       suffixIcon = null,
       maxLines = 1,
       minLines = null,
       inputFormatters = null;

  const BondeTextField.password({
    super.key,
    required this.controller,
    this.label,
    this.hint = 'Password',
    this.errorText,
    this.textInputAction,
    this.enabled = true,
    this.onSubmitted,
    this.autofillHints,
    this.focusNode,
    this.onChanged,
  }) : isPassword = true,
       obscureText = false,
       keyboardType = null,
       prefixIcon = null,
       prefixIconAsset = 'assets/icons/input/padlock.png',
       suffixIcon = null,
       maxLines = 1,
       minLines = null,
       inputFormatters = null;

  const BondeTextField.name({
    super.key,
    required this.controller,
    this.label,
    this.hint = 'Name',
    this.errorText,
    this.textInputAction,
    this.enabled = true,
    this.onSubmitted,
    this.autofillHints,
    this.focusNode,
    this.onChanged,
  }) : isPassword = false,
       obscureText = false,
       keyboardType = TextInputType.name,
       prefixIcon = null,
       prefixIconAsset = 'assets/icons/input/user.png',
       suffixIcon = null,
       maxLines = 1,
       minLines = null,
       inputFormatters = null;

  const BondeTextField.multiline({
    super.key,
    required this.controller,
    this.label,
    this.hint = '',
    this.errorText,
    this.enabled = true,
    this.onSubmitted,
    this.focusNode,
    this.onChanged,
    this.maxLines = 6,
    this.minLines = 3,
  }) : isPassword = false,
       obscureText = false,
       keyboardType = TextInputType.multiline,
       textInputAction = TextInputAction.newline,
       prefixIcon = null,
       prefixIconAsset = null,
       suffixIcon = null,
       autofillHints = null,
       inputFormatters = null;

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

  /// Image asset rendered as the leading icon; takes precedence over
  /// [prefixIcon].
  final String? prefixIconAsset;
  final Widget? suffixIcon;
  final int maxLines;
  final int? minLines;
  final Iterable<String>? autofillHints;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;

  /// Restricts what can be typed (e.g. a decimal-only amount formatter).
  final List<TextInputFormatter>? inputFormatters;

  @override
  State<BondeTextField> createState() => _BondeTextFieldState();
}

class _BondeTextFieldState extends State<BondeTextField> {
  late bool _obscured = widget.obscureText || widget.isPassword;
  bool get _isMultiline => widget.maxLines > 1;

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
        SizedBox(height: context.dsH(8)),
      ],
      TextField(
        style: TextStyle(fontSize: context.dsSp(16)),
        controller: widget.controller,
        enabled: widget.enabled,
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        obscureText: _obscured,
        maxLines: widget.isPassword ? 1 : widget.maxLines,
        minLines: widget.isPassword ? null : widget.minLines,
        textAlignVertical: _isMultiline ? TextAlignVertical.top : null,
        onSubmitted: widget.onSubmitted,
        onChanged: widget.onChanged,
        focusNode: widget.focusNode,
        autofillHints: widget.autofillHints,
        inputFormatters: widget.inputFormatters,
        decoration: InputDecoration(
          isDense: true,
          hintStyle: TextStyle(
            color: Brand.fieldHint,
            fontSize: context.dsSp(16),
          ),
          constraints: const BoxConstraints(
            minHeight: kMinInteractiveDimension,
          ),
          contentPadding: EdgeInsets.symmetric(
            horizontal: context.dsW(16),
            vertical: context.dsH(12),
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: kMinInteractiveDimension,
            minHeight: kMinInteractiveDimension,
          ),
          hintText: widget.hint,
          errorText: widget.errorText,
          errorMaxLines: 3,
          prefixIcon: widget.prefixIconAsset != null
              ? Padding(
                  padding: EdgeInsets.symmetric(horizontal: context.dsW(12)),
                  child: ColorFiltered(
                    colorFilter: const ColorFilter.mode(
                      Brand.fieldIcon,
                      BlendMode.srcIn,
                    ),
                    child: Image.asset(
                      widget.prefixIconAsset!,
                      width: context.dsW(22),
                      height: context.dsW(22),
                    ),
                  ),
                )
              : widget.prefixIcon != null
              ? Icon(widget.prefixIcon, size: context.dsW(22))
              : null,
          suffixIcon: widget.isPassword
              ? IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: kMinInteractiveDimension,
                    minHeight: kMinInteractiveDimension,
                  ),
                  onPressed: () => setState(() => _obscured = !_obscured),
                  icon: Icon(
                    _obscured
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: context.dsW(22),
                  ),
                  tooltip: _obscured ? 'Show' : 'Hide',
                )
              : widget.suffixIcon,
        ),
      ),
    ],
  );
}
