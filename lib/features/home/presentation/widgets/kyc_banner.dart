import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/bonde_button.dart';

/// Nudge shown while the account's identity is unverified. Callers render it
/// conditionally on `!profile.identityVerified` and push the KYC screen from
/// [onAction].
class KycBanner extends StatelessWidget {
  const KycBanner({super.key, required this.onAction});

  final VoidCallback onAction;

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
          child: Image.asset(
            'assets/icons/kyc/identity.png',
            width: context.dsW(20),
            height: context.dsW(20),
            color: Brand.primary,
          ),
        ),
        SizedBox(width: context.dsW(12)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'Verify your identity',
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
                'Verify your BVN to unlock more',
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
        SizedBox(
          width: context.dsW(_actionWidth),
          child: BondeButton.primary(
            label: 'Verify',
            expanded: true,
            onPressed: onAction,
          ),
        ),
      ],
    ),
  );
}
