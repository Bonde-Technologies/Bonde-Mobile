import 'package:flutter/material.dart';
import 'approval_design.dart';

class ApprovalAvatar extends StatelessWidget {
  const ApprovalAvatar({
    super.key,
    required this.letter,
    required this.seed,
    this.size,
  });
  final String letter;
  final int seed;
  final double? size;
  @override
  Widget build(BuildContext context) {
    const accents = [
      Color(0xFFA843F1),
      Color(0xFFDAA628),
      Color(0xFF54A8BD),
      Color(0xFFD34949),
    ];
    final accent = accents[seed % accents.length];
    return Container(
      width: size ?? 40,
      height: size ?? 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: .06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: .65)),
      ),
      child: Text(
        letter,
        textAlign: TextAlign.center,
        style: approvalType(14, weight: FontWeight.w600),
      ),
    );
  }
}
