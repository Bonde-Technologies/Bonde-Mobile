import 'package:flutter/material.dart';

import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_button.dart';

/// Nudge shown on the home screen while the account's email is unverified.
///
/// Phone verification is already a hard router gate, so email is the one flag
/// this banner can usefully surface. Callers render it conditionally on
/// `!profile.emailVerified`.
class HomeVerifyBanner extends StatelessWidget {
  const HomeVerifyBanner({
    super.key,
    this.title = 'Complete your verification',
    this.subtitle = 'Unlock all features',
    this.actionLabel = 'Verify',
    this.onAction,
    this.isLoading = false,
  });

  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback? onAction;

  /// Shows an inline spinner and blocks the tap while the request is in flight
  /// — the resend endpoint is rate limited and a double tap would lock it out.
  final bool isLoading;

  /// Fixed slot for the action button so it never competes with the copy for
  /// width on narrow screens.
  static const double _actionWidth = 92;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: context.dsW(16),
      vertical: context.dsH(14),
    ),
    decoration: BoxDecoration(
      color: Brand.surfaceContainer,
      borderRadius: BorderRadius.circular(context.dsR(16)),
    ),
    child: Row(
      children: <Widget>[
        Container(
          padding: EdgeInsets.all(context.dsW(8)),
          decoration: BoxDecoration(
            color: Brand.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(context.dsR(10)),
          ),
          child: Icon(
            Icons.shield_outlined,
            color: Brand.primary,
            size: context.dsW(20),
          ),
        ),
        SizedBox(width: context.dsW(12)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Brand.onSurface,
                  fontSize: context.dsSp(14),
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: context.dsH(2)),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Brand.onSurfaceVariant,
                  fontSize: context.dsSp(12),
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
        SizedBox(width: context.dsW(12)),
        // `BondeButton` inherits a theme minimumSize of `Size.fromHeight(52)`,
        // i.e. an *infinite* min width — invalid for a button laid out
        // unbounded in this Row. A bounded width also lets the button lay out
        // at all; the label ellipsizes if it ever outgrows the slot.
        SizedBox(
          width: context.dsW(_actionWidth),
          child: BondeButton.primary(
            label: actionLabel,
            expanded: true,
            isLoading: isLoading,
            onPressed: isLoading ? null : onAction,
          ),
        ),
      ],
    ),
  );
}
