import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// Card that introduces Bonde with a title, subtitle, and an arbitrary
/// input box (such as a chat composer) anchored at the bottom.
class BondeTalkCard extends StatelessWidget {
  const BondeTalkCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.inputBox,
  });

  final String title;
  final String subtitle;
  final Widget inputBox;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20.0),
    decoration: BoxDecoration(
      color: Brand.talkCardFill,
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.6),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          textAlign: TextAlign.left,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          textAlign: TextAlign.left,
          style: const TextStyle(
            color: Brand.chatHint,
            fontSize: 14,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 20),
        inputBox,
      ],
    ),
  );
}
