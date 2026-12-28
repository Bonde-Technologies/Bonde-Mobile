import 'package:flutter/material.dart';
import '../../../../core/theme/app_palette.dart';
import 'approval_design.dart';

/// The API does not supply AI advice. This panel explicitly labels real context.
class ApprovalAiRecommendationCard extends StatelessWidget {
  const ApprovalAiRecommendationCard({super.key, required this.recommendation});
  final String recommendation;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFF26180E),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFF472913)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.auto_awesome_outlined,
              size: 18,
              color: Brand.primary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Request context',
                style: approvalType(
                  14,
                  color: Brand.primary,
                  weight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          recommendation,
          style: approvalType(13, color: Brand.onSurfaceVariant),
        ),
      ],
    ),
  );
}
