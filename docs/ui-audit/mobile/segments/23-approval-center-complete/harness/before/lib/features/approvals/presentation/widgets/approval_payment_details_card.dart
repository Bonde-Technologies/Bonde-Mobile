import 'package:flutter/material.dart';

import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';

/// Key/value list card for the payment-details section of an Approval.
typedef ApprovalDetailRow = ({String label, String value});

class ApprovalPaymentDetailsCard extends StatelessWidget {
  const ApprovalPaymentDetailsCard({super.key, required this.rows});

  final List<ApprovalDetailRow> rows;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: EdgeInsets.fromLTRB(
      context.dsW(16),
      context.dsH(16),
      context.dsW(16),
      context.dsH(8),
    ),
    decoration: BoxDecoration(
      color: Brand.surfaceContainer,
      borderRadius: BorderRadius.circular(context.dsR(16)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Payment Details',
          style: TextStyle(
            color: Brand.onSurface,
            fontSize: context.dsSp(16),
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: context.dsH(8)),
        for (int i = 0; i < rows.length; i++) ...<Widget>[
          if (i > 0) Divider(height: context.dsH(1), color: Brand.outline),
          SizedBox(height: context.dsH(14)),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Text(
                  rows[i].label,
                  style: TextStyle(
                    color: Brand.onSurfaceVariant,
                    fontSize: context.dsSp(13),
                  ),
                ),
              ),
              SizedBox(width: context.dsW(16)),
              Expanded(
                child: Text(
                  rows[i].value,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: Brand.onSurface,
                    fontSize: context.dsSp(13),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: context.dsH(14)),
        ],
      ],
    ),
  );
}
