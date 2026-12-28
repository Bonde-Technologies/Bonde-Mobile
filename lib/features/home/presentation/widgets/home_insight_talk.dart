import 'package:flutter/material.dart';

/// Home's compact composition. Shared chat/AI widgets keep their own styling.
/// Padding beneath the insight belongs to the Talk surface, so there is no
/// translated child retaining an invisible gap in the document flow.
class HomeInsightTalk extends StatelessWidget {
  const HomeInsightTalk({
    super.key,
    required this.insight,
    required this.controller,
    required this.onSend,
    required this.onAdd,
    required this.onMic,
    required this.onOpen,
  });
  final String insight;
  final TextEditingController controller;
  final VoidCallback onSend, onAdd, onMic, onOpen;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('home-insight-talk'),
    decoration: const BoxDecoration(
      color: Color(0xFF1E120D),
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(20),
        bottom: Radius.circular(24),
      ),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CustomPaint(
          painter: const _InsightOutline(),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Bonde Insight',
                  style: TextStyle(
                    fontSize: 15,
                    height: 20 / 15,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFFF4B00),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  insight,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 16 / 12,
                    color: Color(0xFFC8C8C9),
                    fontFamilyFallback: ['Inter'],
                  ),
                ),
              ],
            ),
          ),
        ),
        Container(
          key: const Key('home-talk-card'),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 19),
          decoration: BoxDecoration(
            color: const Color(0xFF1B1B1D),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(16),
              bottom: Radius.circular(24),
            ),
            border: Border.all(color: Colors.white.withValues(alpha: .0824)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: .251),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                button: true,
                child: InkWell(
                  onTap: onOpen,
                  borderRadius: BorderRadius.circular(8),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Talk to Bonde',
                        style: TextStyle(
                          fontSize: 18,
                          height: 22 / 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Ask about your finance, budget management, or subscriptions.',
                        style: TextStyle(
                          fontSize: 14,
                          height: 16 / 14,
                          color: Color(0xFFC8C8C9),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ListenableBuilder(
                listenable: controller,
                builder: (context, _) => LayoutBuilder(
                  builder: (context, constraints) {
                    final stacked =
                        constraints.maxWidth < 310 ||
                        MediaQuery.textScalerOf(context).scale(14) > 21;
                    final field = TextField(
                      key: const Key('home-chat-draft'),
                      controller: controller,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => onSend(),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        color: Colors.white,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Ask Bonde anything...',
                        hintStyle: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          color: Color(0xFFC8C8C9),
                        ),
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 8),
                      ),
                    );
                    final add = _Action(
                      label: 'Add content',
                      icon: Icons.add,
                      onTap: onAdd,
                    );
                    final mic = _Action(
                      label: 'Voice input',
                      asset: 'assets/icons/chat/mic.png',
                      onTap: onMic,
                    );
                    final send = _Action(
                      label: 'Send message',
                      asset: 'assets/icons/chat/send.png',
                      orange: true,
                      onTap: controller.text.trim().isEmpty ? null : onSend,
                    );
                    return Container(
                      key: const Key('home-chat-composer'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF232225),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: .0824),
                        ),
                      ),
                      child: stacked
                          ? Column(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  child: field,
                                ),
                                Row(children: [add, const Spacer(), mic, send]),
                              ],
                            )
                          : Row(
                              children: [
                                add,
                                const SizedBox(width: 6),
                                Expanded(child: field),
                                mic,
                                send,
                              ],
                            ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Action extends StatelessWidget {
  const _Action({
    required this.label,
    this.icon,
    this.asset,
    this.orange = false,
    this.onTap,
  });
  final String label;
  final IconData? icon;
  final String? asset;
  final bool orange;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onTap,
    padding: EdgeInsets.zero,
    constraints: const BoxConstraints.tightFor(width: 44, height: 44),
    style: IconButton.styleFrom(
      minimumSize: const Size(44, 44),
      fixedSize: const Size(44, 44),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: EdgeInsets.zero,
    ),
    icon: Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: orange
            ? const Color(0xFFFF4B00)
            : icon == Icons.add
            ? const Color(0xFF2C2C2E)
            : Colors.transparent,
      ),
      child: asset == null
          ? Icon(icon, size: 22, color: Colors.white)
          : Image.asset(
              asset!,
              width: 20,
              height: 20,
              color: Colors.white,
              excludeFromSemantics: true,
            ),
    ),
  );
}

/// Figma outlines the top and sides of the insight, leaving the Talk seam open.
class _InsightOutline extends CustomPainter {
  const _InsightOutline();
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(.25, size.height)
      ..lineTo(.25, 20)
      ..quadraticBezierTo(.25, .25, 20, .25)
      ..lineTo(size.width - 20, .25)
      ..quadraticBezierTo(size.width - .25, .25, size.width - .25, 20)
      ..lineTo(size.width - .25, size.height);
    final dashed = Path();
    for (final metric in path.computeMetrics()) {
      for (var offset = 0.0; offset < metric.length; offset += 18) {
        dashed.addPath(metric.extractPath(offset, offset + 9), Offset.zero);
      }
    }
    canvas.drawPath(
      dashed,
      Paint()
        ..color = const Color(0xFFFF4B00)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .5,
    );
  }

  @override
  bool shouldRepaint(_InsightOutline oldDelegate) => false;
}
