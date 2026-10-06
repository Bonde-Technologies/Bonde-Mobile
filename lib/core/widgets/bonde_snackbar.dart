import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../utils/responsive.dart';

/// Semantic severity for app feedback.
enum FeedbackType { success, error, warning, info }

/// Themed floating snackbar used across the app.
class BondeSnackBar extends StatelessWidget {
  const BondeSnackBar({
    super.key,
    required this.message,
    this.type = FeedbackType.info,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final FeedbackType type;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (iconColor, icon) = switch (type) {
      FeedbackType.success => (colors.success, Icons.check_circle_rounded),
      FeedbackType.error => (colors.error, Icons.error_rounded),
      FeedbackType.warning => (colors.warning, Icons.warning_rounded),
      FeedbackType.info => (colors.info, Icons.info_rounded),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.dsW(14),
        vertical: context.dsH(12),
      ),
      decoration: BoxDecoration(
        color: colors.surfacePopup,
        borderRadius: BorderRadius.circular(context.dsR(14)),
        border: Border.all(color: iconColor.withValues(alpha: 0.4)),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Colors.black38,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      // The action slot used to be unconstrained, so a long action label forced
      // the whole row past the right edge. It is capped to a fraction of the
      // available width instead: short labels are unaffected, long ones
      // ellipsise rather than overflowing.
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) => Row(
          children: <Widget>[
            Icon(icon, color: iconColor, size: context.dsW(20)),
            SizedBox(width: context.dsW(10)),
            Expanded(
              child: Text(
                message,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            if (actionLabel != null && onAction != null) ...<Widget>[
              SizedBox(width: context.dsW(8)),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth * 0.4,
                ),
                child: TextButton(
                  onPressed: onAction,
                  child: Text(
                    actionLabel!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
