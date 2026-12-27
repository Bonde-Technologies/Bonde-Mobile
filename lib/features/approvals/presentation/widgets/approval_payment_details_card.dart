import 'package:flutter/material.dart';
import '../../../../core/theme/app_palette.dart';
import 'approval_design.dart';

typedef ApprovalDetailRow = ({String label, String value});

class ApprovalPaymentDetailsCard extends StatelessWidget {
  const ApprovalPaymentDetailsCard({super.key, required this.rows});
  final List<ApprovalDetailRow> rows;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFF1B1B1D),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Payment Details',
          style: approvalType(12, color: Brand.onSurfaceVariant),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) const Divider(height: 1, color: Color(0xFF242326)),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: LayoutBuilder(
              builder: (_, box) {
                final label = Text(
                      rows[i].label,
                      style: approvalType(12, color: Brand.onSurfaceVariant),
                    ),
                    value = Text(
                      rows[i].value,
                      style: approvalType(12, weight: FontWeight.w500),
                    );
                if (box.maxWidth < 280 ||
                    MediaQuery.textScalerOf(context).scale(12) > 19) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [label, const SizedBox(height: 4), value],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: label),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: value,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ],
    ),
  );
}
