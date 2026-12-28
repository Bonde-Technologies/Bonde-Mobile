import 'package:flutter/material.dart';

import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_button.dart';

/// Nudge shown while the account's identity is unverified. Callers render it
/// conditionally on `!profile.identityVerified` and push the KYC screen from
/// [onAction].
class KycBanner extends StatelessWidget {
  const KycBanner({super.key, required this.onAction});

  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: context.dsW(12),
      vertical: context.dsH(12),
    ),
    decoration: BoxDecoration(
      color: const Color(0xFF1B191A),
      borderRadius: BorderRadius.circular(context.dsR(16)),
    ),
    child: Row(
      children: <Widget>[
        Image.asset(
          'assets/icons/kyc/identity.png',
          width: context.dsR(44),
          height: context.dsR(44),
          color: const Color(0xFFFF4500),
          fit: BoxFit.contain,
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
                  color: Colors.white,
                  fontSize: context.dsSp(12),
                  height: 1.3,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: context.dsH(2)),
              Text(
                'Complete your banking verification',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: context.dsSp(12),
                  height: 1.3,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
        SizedBox(width: context.dsW(12)),
        SizedBox(
          width: context.dsR(76),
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
