import 'package:flutter/material.dart';

import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';

/// Which tonal variant of the static approval banner to render.
enum ApprovalBannerVariant { renewal, security }

/// Full-width banner atop the Approval Detail screen: orange for an upcoming
/// subscription renewal, yellow for a flagged security review.
class ApprovalStatusBanner extends StatelessWidget {
  const ApprovalStatusBanner({
    super.key,
    required this.variant,
    required this.title,
    required this.subtitle,
  });

  final ApprovalBannerVariant variant;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final (
      Color fill,
      Color border,
      Color accent,
      IconData icon,
    ) = switch (variant) {
      ApprovalBannerVariant.renewal => (
        Brand.bannerOrangeFill,
        Brand.bannerOrangeBorder,
        Brand.primary,
        Icons.calendar_today_rounded,
      ),
      ApprovalBannerVariant.security => (
        Brand.bannerYellowFill,
        Brand.bannerYellowBorder,
        Brand.bannerYellowIcon,
        Icons.error_outline_rounded,
      ),
    };

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.dsW(14)),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(context.dsR(16)),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: context.dsR(40),
            height: context.dsR(40),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(context.dsR(12)),
            ),
            child: Icon(icon, color: accent, size: context.dsW(20)),
          ),
          SizedBox(width: context.dsW(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: TextStyle(
                    color: Brand.onSurface,
                    fontSize: context.dsSp(13),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: context.dsH(3)),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Brand.onSurfaceVariant,
                    fontSize: context.dsSp(12),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
