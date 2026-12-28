import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Reference-sized components shared by the reviewed authentication screens.
const authEntryOrange = Color(0xFFFF5500);
const authEntryMuted = Color(0xFFC8C8C9);

class AuthEntryPage extends StatelessWidget {
  const AuthEntryPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    this.subtitleWidget,
    this.header,
    this.headerGap,
  });
  final String title, subtitle;
  final Widget? subtitleWidget, header;
  final double? headerGap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: const Color(0xFF141313),
      systemNavigationBarContrastEnforced: false,
    ),
    child: Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Color(0xFF141313)),
        // This is the two-bloom artwork supplied with the Figma assets. Keep it
        // behind the resizing Scaffold so opening the keyboard doesn't squash it.
        Positioned.fill(
          child: IgnorePointer(
            child: Opacity(
              opacity: 1,
              child: Image.asset(
                'assets/images/background/background-blur.png',
                fit: BoxFit.fill,
                excludeFromSemantics: true,
              ),
            ),
          ),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (layoutContext, constraints) {
                final compact = constraints.maxHeight < 700;
                final top = compact
                    ? 24.0
                    : math.max(24.0, 144 - MediaQuery.paddingOf(context).top);
                return Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 389.6),
                    child: AutofillGroup(
                      child: SingleChildScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: EdgeInsets.fromLTRB(16, top, 16, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            header ??
                                Center(
                                  child: Image.asset(
                                    'assets/logo/logo.png',
                                    width: 130,
                                    height: 130 * 63 / 200,
                                    semanticLabel: 'Bonde',
                                  ),
                                ),
                            SizedBox(height: headerGap ?? (compact ? 32 : 56)),
                            Semantics(
                              header: true,
                              child: Text(
                                title,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontFamily: 'Geist',
                                  fontSize: 30,
                                  height: 1.2,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            subtitleWidget ??
                                Text(
                                  subtitle,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontFamily: 'Geist',
                                    fontSize: 14,
                                    height: 1.5,
                                    color: authEntryMuted,
                                  ),
                                ),
                            const SizedBox(height: 32),
                            ...children,
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    ),
  );
}

class AuthEntryField extends StatefulWidget {
  const AuthEntryField({
    super.key,
    required this.controller,
    required this.hint,
    required this.iconAsset,
    this.isPassword = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
    this.errorText,
    this.enabled = true,
  });
  final TextEditingController controller;
  final String hint, iconAsset;
  final bool isPassword, enabled;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged, onSubmitted;
  final String? errorText;
  @override
  State<AuthEntryField> createState() => _AuthEntryFieldState();
}

class _AuthEntryFieldState extends State<AuthEntryField> {
  late bool _obscured = widget.isPassword;
  OutlineInputBorder border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(28),
    borderSide: BorderSide(color: color),
  );
  @override
  Widget build(BuildContext context) => TextField(
    controller: widget.controller,
    enabled: widget.enabled,
    keyboardType: widget.keyboardType,
    textInputAction: widget.textInputAction,
    autofillHints: widget.autofillHints,
    onChanged: widget.onChanged,
    onSubmitted: widget.onSubmitted,
    obscureText: _obscured,
    autocorrect: widget.keyboardType == TextInputType.name,
    enableSuggestions: widget.keyboardType == TextInputType.name,
    textCapitalization: widget.keyboardType == TextInputType.name
        ? TextCapitalization.words
        : TextCapitalization.none,
    style: const TextStyle(
      fontFamily: 'Geist',
      fontSize: 16,
      height: 1.5,
      color: Colors.white,
    ),
    decoration: InputDecoration(
      hintText: widget.hint,
      errorText: widget.errorText,
      errorMaxLines: 4,
      hintStyle: const TextStyle(
        fontFamily: 'Geist',
        fontSize: 16,
        height: 1.5,
        color: authEntryMuted,
      ),
      errorStyle: const TextStyle(
        fontFamily: 'Geist',
        fontSize: 12,
        height: 1.4,
      ),
      filled: true,
      fillColor: const Color(0x0EFFFFFF),
      isDense: true,
      constraints: const BoxConstraints(minHeight: 56),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: border(const Color(0x24FFFFFF)),
      disabledBorder: border(const Color(0x24FFFFFF)),
      focusedBorder: border(authEntryOrange),
      errorBorder: border(const Color(0xFFE53935)),
      focusedErrorBorder: border(const Color(0xFFE53935)),
      prefixIconConstraints: const BoxConstraints(minWidth: 48, minHeight: 56),
      prefixIcon: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Image.asset(
          widget.iconAsset,
          width: 20,
          height: 20,
          color: authEntryMuted,
          excludeFromSemantics: true,
        ),
      ),
      suffixIconConstraints: const BoxConstraints(minWidth: 48, minHeight: 56),
      suffixIcon: widget.isPassword
          ? IconButton(
              onPressed: widget.enabled
                  ? () => setState(() => _obscured = !_obscured)
                  : null,
              tooltip: _obscured ? 'Show password' : 'Hide password',
              icon: CustomPaint(
                size: const Size(20, 20),
                painter: _EyePainter(slashed: _obscured),
              ),
            )
          : null,
    ),
  );
}

/// The reference's20px linear eye, including its bottom-left/top-right slash.
class _EyePainter extends CustomPainter {
  const _EyePainter({required this.slashed});
  final bool slashed;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 20, size.height / 20);
    final p = Paint()
      ..color = authEntryMuted
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final eye = Path()
      ..moveTo(1.5, 10)
      ..cubicTo(3.5, 6.1, 6.4, 4.6, 10, 4.6)
      ..cubicTo(13.6, 4.6, 16.5, 6.1, 18.5, 10)
      ..cubicTo(16.5, 13.9, 13.6, 15.4, 10, 15.4)
      ..cubicTo(6.4, 15.4, 3.5, 13.9, 1.5, 10);
    canvas.drawPath(eye, p);
    canvas.drawCircle(const Offset(10, 10), 2.9, p);
    if (slashed) canvas.drawLine(const Offset(3, 17), const Offset(17, 3), p);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_EyePainter oldDelegate) => oldDelegate.slashed != slashed;
}

class AuthEntryButton extends StatelessWidget {
  const AuthEntryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: isLoading ? null : onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: authEntryOrange,
      disabledBackgroundColor: const Color(0xFF732200),
      foregroundColor: Colors.white,
      disabledForegroundColor: Colors.white,
      minimumSize: const Size(double.infinity, 56),
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      textStyle: const TextStyle(
        fontFamily: 'Geist',
        fontSize: 16,
        height: 1.25,
        fontWeight: FontWeight.w600,
      ),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading) ...[
          const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 10),
        ],
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    ),
  );
}

class AuthEntryFooter extends StatelessWidget {
  const AuthEntryFooter({
    super.key,
    required this.prompt,
    required this.action,
    required this.onTap,
  });
  final String prompt, action;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.start,
    children: [
      Text(
        prompt,
        style: const TextStyle(
          fontFamily: 'Geist',
          fontSize: 14,
          height: 18 / 14,
          color: authEntryMuted,
        ),
      ),
      TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          alignment: Alignment.topCenter,
          padding: EdgeInsets.zero,
          minimumSize: const Size(48, 44),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          foregroundColor: authEntryOrange,
          textStyle: const TextStyle(
            fontFamily: 'Geist',
            fontSize: 14,
            height: 18 / 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        child: Text(action),
      ),
    ],
  );
}

class AuthEntryTerms extends StatefulWidget {
  const AuthEntryTerms({
    super.key,
    required this.isAgreed,
    required this.hasError,
    required this.onChanged,
    required this.onTerms,
    required this.onPrivacy,
    this.enabled = true,
  });
  final bool isAgreed, hasError, enabled;
  final ValueChanged<bool> onChanged;
  final VoidCallback onTerms, onPrivacy;
  @override
  State<AuthEntryTerms> createState() => _AuthEntryTermsState();
}

class _AuthEntryTermsState extends State<AuthEntryTerms> {
  final _terms = TapGestureRecognizer(), _privacy = TapGestureRecognizer();
  @override
  void dispose() {
    _terms.dispose();
    _privacy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _terms.onTap = widget.enabled ? widget.onTerms : null;
    _privacy.onTap = widget.enabled ? widget.onPrivacy : null;
    const linkStyle = TextStyle(
      color: Colors.white,
      fontWeight: FontWeight.w500,
      decoration: TextDecoration.underline,
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: widget.enabled ? () => widget.onChanged(!widget.isAgreed) : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              label: 'Agree to the Terms and Conditions and Privacy Policy',
              child: SizedBox.square(
                dimension: 20,
                child: Checkbox(
                  value: widget.isAgreed,
                  onChanged: widget.enabled
                      ? (value) => widget.onChanged(value ?? false)
                      : null,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  activeColor: authEntryOrange,
                  checkColor: Colors.white,
                  side: BorderSide(
                    color: widget.hasError
                        ? const Color(0xFFE53935)
                        : authEntryOrange,
                    width: 1,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(
                TextSpan(
                  style: const TextStyle(
                    fontFamily: 'Geist',
                    fontSize: 14,
                    height: 18 / 14,
                    color: authEntryMuted,
                  ),
                  children: [
                    const TextSpan(text: 'By tapping here you agree to our '),
                    TextSpan(
                      text: 'Terms and Conditions',
                      style: linkStyle,
                      recognizer: _terms,
                    ),
                    const TextSpan(text: ' & '),
                    TextSpan(
                      text: 'Privacy Policy',
                      style: linkStyle,
                      recognizer: _privacy,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
