import 'package:flutter/material.dart';

/// Compact at the reference width; grows and moves its action below the copy
/// when screen width or text scaling cannot support an accessible inline row.
class HomeVerificationReminder extends StatelessWidget {
  const HomeVerificationReminder({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onAction,
    this.actionLabel = 'Verify',
    this.isLoading = false,
  });
  final Widget icon;
  final String title, subtitle, actionLabel;
  final VoidCallback? onAction;
  final bool isLoading;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final stacked =
          constraints.maxWidth < 330 ||
          MediaQuery.textScalerOf(context).scale(14) > 18.2;
      final action = FilledButton(
        onPressed: isLoading ? null : onAction,
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFFFF5500),
          foregroundColor: Colors.white,
          minimumSize: const Size(76, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Geist',
            fontSize: 14,
            height: 18 / 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        child: isLoading
            ? Semantics(
                label: 'Sending verification code',
                child: const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : Text(actionLabel, textAlign: TextAlign.center),
      );
      final copy = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Geist',
              fontSize: 14,
              height: 18 / 14,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(
              fontFamily: 'Geist',
              fontSize: 12,
              height: 16 / 12,
              color: Color(0xFFC8C8C9),
            ),
          ),
        ],
      );
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A1E),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: .0824)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 36,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0x14FF5500),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: ExcludeSemantics(child: icon),
                ),
                const SizedBox(width: 12),
                Expanded(child: copy),
                if (!stacked) ...[const SizedBox(width: 12), action],
              ],
            ),
            if (stacked) ...[
              const SizedBox(height: 12),
              Align(alignment: Alignment.centerRight, child: action),
            ],
          ],
        ),
      );
    },
  );
}
