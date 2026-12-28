import 'package:flutter/material.dart';

import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';

/// Section heading with a trailing text action, e.g.
/// 'Recent transaction' + 'View all'.
class HomeSectionHeader extends StatelessWidget {
  const HomeSectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;

  /// When null (or [onAction] is null) the trailing action is omitted.
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: <Widget>[
      Expanded(
        child: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Brand.onSurface,
            fontSize: context.dsSp(16),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      if (actionLabel != null && onAction != null) ...<Widget>[
        SizedBox(width: context.dsW(12)),
        InkWell(
          onTap: onAction,
          borderRadius: BorderRadius.circular(context.dsR(8)),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.dsW(8),
              vertical: context.dsH(4),
            ),
            child: Text(
              actionLabel!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Brand.primary,
                fontSize: context.dsSp(14),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    ],
  );
}
