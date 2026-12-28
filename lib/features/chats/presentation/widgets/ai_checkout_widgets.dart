import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';

class AiPanel extends StatelessWidget {
  const AiPanel({super.key, required this.child, this.selected = false});
  final Widget child;
  final bool selected;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: const Color(0xFF202023),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? Brand.primary : const Color(0xFF2D2D34),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: const EdgeInsets.all(14), child: child),
    ),
  );
}

class AiStage extends StatelessWidget {
  const AiStage(
    this.title,
    this.detail, {
    super.key,
    this.complete = false,
    this.failed = false,
  });
  final String title, detail;
  final bool complete, failed;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          failed
              ? Icons.error_outline
              : complete
              ? Icons.check_circle_outline
              : Icons.radio_button_unchecked,
          size: 22,
          color: failed
              ? Brand.error
              : complete
              ? Brand.primary
              : Brand.onSurfaceVariant,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                detail,
                style: const TextStyle(
                  fontSize: 12,
                  color: Brand.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

ButtonStyle aiPrimaryStyle() => FilledButton.styleFrom(
  textStyle: const TextStyle(
    fontFamily: 'Geist',
    fontFamilyFallback: ['Inter'],
    fontSize: 14,
    fontWeight: FontWeight.w600,
  ),
  minimumSize: const Size(0, 48),
  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  shape: const StadiumBorder(),
);
