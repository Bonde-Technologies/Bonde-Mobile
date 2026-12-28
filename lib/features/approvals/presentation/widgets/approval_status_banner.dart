import 'package:flutter/material.dart';
import '../../../../core/theme/app_palette.dart';
import 'approval_design.dart';

enum ApprovalBannerVariant { renewal, security }

class ApprovalStatusBanner extends StatelessWidget {
  const ApprovalStatusBanner({
    super.key,
    required this.variant,
    required this.title,
    required this.subtitle,
  });
  final ApprovalBannerVariant variant;
  final String title, subtitle;
  @override
  Widget build(BuildContext context) {
    final security = variant == ApprovalBannerVariant.security;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: security ? const Color(0xFF292511) : const Color(0xFF2D1B10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: security ? const Color(0xFF61551D) : const Color(0xFF542D17),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            security ? Icons.shield_outlined : Icons.calendar_today_outlined,
            color: security ? Brand.bannerYellowIcon : Brand.primary,
            size: 18,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: approvalType(13, weight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: approvalType(12, color: Brand.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
