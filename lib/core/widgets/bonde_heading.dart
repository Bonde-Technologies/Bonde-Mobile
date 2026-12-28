import 'package:flutter/material.dart';

/// Heading typography at the Figma width, with a smaller phone base size.
/// The OS TextScaler remains unchanged. Extra horizontal room is supplied by
/// the owning layout rather than compressing a large-text line after painting.
class BondeHeading extends StatelessWidget {
  const BondeHeading(
    this.text, {
    super.key,
    required this.style,
    this.textAlign,
  });
  final String text;
  final TextStyle style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: textAlign,
    style: style.copyWith(
      fontSize:
          (style.fontSize ?? 22) *
          (MediaQuery.sizeOf(context).width / 390).clamp(320 / 390, 1.0),
    ),
  );
}
