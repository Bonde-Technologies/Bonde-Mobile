import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../utils/responsive.dart';

/// Card that introduces Bonde with a title, subtitle, and an arbitrary
/// input box (such as a chat composer) anchored at the bottom.
class BondeTalkCard extends StatelessWidget {
  const BondeTalkCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.inputBox,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final Widget inputBox;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.dsW(20.0)),
      decoration: BoxDecoration(
        color: Brand.talkCardFill,
        borderRadius: BorderRadius.circular(context.dsR(24)),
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
            style: TextStyle(
              color: Colors.white,
              fontSize: context.dsSp(22),
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: context.dsH(6)),
          Text(
            subtitle,
            textAlign: TextAlign.left,
            style: TextStyle(
              color: Brand.chatHint,
              fontSize: context.dsSp(14),
              height: 1.35,
            ),
          ),
          SizedBox(height: context.dsH(20)),
          inputBox,
        ],
      ),
    ),
  );
}
