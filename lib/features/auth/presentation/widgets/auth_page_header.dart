import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/responsive.dart';

/// Auth-flow page header: top safe-area padding, centered logo, optional title
/// and caller-supplied subtitle widget.
///
/// Keeps the spacing and type scale identical across login, sign-up, forgot
/// password and reset screens. Pass [subtitle] for the simple white60 strapline
/// or [subtitleWidget] when the screen needs a styled/padded block.
class AuthPageHeader extends StatelessWidget {
  const AuthPageHeader({
    super.key,
    this.title,
    this.subtitle,
    this.subtitleWidget,
  });

  final String? title;
  final String? subtitle;
  final Widget? subtitleWidget;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      SizedBox(height: context.dsH(64)),
      Center(
        child: Image.asset('assets/logo/logo.png', width: context.dsW(120)),
      ),
      SizedBox(height: context.dsH(36)),
      if (title != null)
        Center(
          child: Text(
            title!,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: context.dsSp(32),
            ),
          ),
        ),
      if (title != null && (subtitle != null || subtitleWidget != null))
        SizedBox(height: context.dsH(8)),
      if (subtitleWidget != null)
        subtitleWidget!
      else if (subtitle != null)
        Center(
          child: Text(
            subtitle!,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white60, fontSize: context.dsSp(15)),
          ),
        ),
      if (title != null || subtitle != null || subtitleWidget != null)
        SizedBox(height: context.dsH(36)),
    ],
  );
}

/// Auth-flow footer row: "prompt [action]" with the secondary action styled in
/// brand orange. Used by login, sign-up, forgot-password and reset screens.
class AuthFooterLink extends StatelessWidget {
  const AuthFooterLink({
    super.key,
    required this.prompt,
    required this.action,
    required this.onTap,
  });

  final String prompt;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Center(
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            prompt,
            style: TextStyle(color: Colors.white70, fontSize: context.dsSp(14)),
          ),
          GestureDetector(
            onTap: onTap,
            child: Text(
              action,
              style: TextStyle(
                color: Brand.primary,
                fontSize: context.dsSp(14),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Auth-flow terms-and-conditions checkbox row. Pulled out of the sign-up
/// screen so the stateful form logic stays readable.
class AuthTermsRow extends StatelessWidget {
  const AuthTermsRow({
    super.key,
    required this.isAgreed,
    required this.hasError,
    required this.onChanged,
  });

  final bool isAgreed;
  final bool hasError;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      SizedBox(
        width: context.dsW(24),
        height: context.dsH(24),
        child: Checkbox(
          value: isAgreed,
          activeColor: Brand.primary,
          checkColor: Colors.white,
          side: BorderSide(
            color: hasError ? Brand.error : Brand.primary,
            width: 1.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(context.dsR(6)),
          ),
          onChanged: (value) => onChanged(value ?? false),
        ),
      ),
      SizedBox(width: context.dsW(12)),
      Expanded(
        child: RichText(
          text: TextSpan(
            style: TextStyle(
              color: Colors.white70,
              fontSize: context.dsSp(13),
              height: 1.4,
            ),
            children: const <TextSpan>[
              TextSpan(text: 'By tapping here you agree to our '),
              TextSpan(
                text: 'Terms and Conditions',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextSpan(text: ' & '),
              TextSpan(
                text: 'Privacy Policy',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
