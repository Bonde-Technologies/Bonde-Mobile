import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/responsive.dart';

/// A labelled identity field in a card: an icon tile, a title, a short
/// explanation of why the detail is needed, and a bordered number input.
///
/// Mirrors the KYC prototype's BVN/NIN cards; sized through the responsive
/// helpers so it holds up on narrow screens.
class KycInputCard extends StatelessWidget {
  const KycInputCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.label,
    required this.hintText,
    required this.controller,
    this.focusNode,
    this.errorText,
    this.enabled = true,
  });

  final IconData icon;
  final String title;
  final String description;
  final String label;
  final String hintText;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String? errorText;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(context.dsW(16)),
    decoration: BoxDecoration(
      color: Brand.surfaceContainer,
      borderRadius: BorderRadius.circular(context.dsR(16)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: context.dsW(40),
              height: context.dsW(40),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Brand.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(context.dsR(12)),
              ),
              child: Icon(icon, color: Brand.onSurface, size: context.dsW(20)),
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
                      fontSize: context.dsSp(16),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: context.dsH(4)),
                  Text(
                    description,
                    style: TextStyle(
                      color: Brand.onSurfaceVariant,
                      fontSize: context.dsSp(12),
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: context.dsH(16)),
        Text(
          label,
          style: TextStyle(
            color: Brand.onSurfaceVariant,
            fontSize: context.dsSp(13),
          ),
        ),
        SizedBox(height: context.dsH(8)),
        TextField(
          controller: controller,
          focusNode: focusNode,
          enabled: enabled,
          keyboardType: TextInputType.number,
          style: TextStyle(
            color: Brand.onSurface,
            fontSize: context.dsSp(16),
            fontWeight: FontWeight.w500,
          ),
          cursorColor: Brand.primary,
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: TextStyle(
              color: Brand.onSurfaceVariant,
              fontSize: context.dsSp(15),
            ),
            errorText: errorText,
            filled: true,
            fillColor: Brand.surfaceContainer,
            contentPadding: EdgeInsets.symmetric(
              horizontal: context.dsW(16),
              vertical: context.dsH(14),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(context.dsR(12)),
              borderSide: const BorderSide(color: Brand.outline),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(context.dsR(12)),
              borderSide: const BorderSide(color: Brand.primary, width: 1.5),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(context.dsR(12)),
              borderSide: const BorderSide(color: Brand.outline),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(context.dsR(12)),
              borderSide: const BorderSide(color: Brand.error),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(context.dsR(12)),
              borderSide: const BorderSide(color: Brand.error, width: 1.5),
            ),
          ),
        ),
      ],
    ),
  );
}
