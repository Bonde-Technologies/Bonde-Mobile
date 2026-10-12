import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/responsive.dart';

/// Shared inline error banner shown under whichever step failed validation or
/// submit.
class CreateCardInlineError extends StatelessWidget {
  const CreateCardInlineError(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: context.dsW(14),
      vertical: context.dsH(12),
    ),
    decoration: BoxDecoration(
      color: Brand.error.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(context.dsR(12)),
      border: Border.all(color: Brand.error.withValues(alpha: 0.5)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(
          Icons.error_outline_rounded,
          color: Brand.error,
          size: context.dsW(18),
        ),
        SizedBox(width: context.dsW(8)),
        Expanded(
          child: Text(
            message,
            style: TextStyle(color: Brand.error, fontSize: context.dsSp(13)),
          ),
        ),
      ],
    ),
  );
}