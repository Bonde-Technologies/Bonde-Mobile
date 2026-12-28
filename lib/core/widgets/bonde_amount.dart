import 'package:flutter/material.dart';

/// A complete monetary value: never wraps inside number groups or changes
/// precision. Oversized values retain the OS text size and can be scrolled.
class BondeAmount extends StatefulWidget {
  const BondeAmount(
    this.value, {
    super.key,
    required this.style,
    this.center = false,
  });
  final String value;
  final TextStyle style;
  final bool center;

  @override
  State<BondeAmount> createState() => _BondeAmountState();
}

class _BondeAmountState extends State<BondeAmount> {
  final controller = ScrollController();

  @override
  void didUpdateWidget(covariant BondeAmount oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && controller.hasClients) {
      controller.jumpTo(0);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final style = DefaultTextStyle.of(context).style.merge(widget.style);
      final painter = TextPainter(
        text: TextSpan(text: widget.value, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      final scrolls = painter.width > bounds.maxWidth;
      painter.dispose();
      return Semantics(
        label: widget.value,
        hint: scrolls ? 'Scroll horizontally to read the full amount' : null,
        child: ExcludeSemantics(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Scrollbar(
                controller: controller,
                thumbVisibility: scrolls,
                notificationPredicate: (notification) =>
                    notification.depth == 0,
                child: SingleChildScrollView(
                  controller: controller,
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.only(bottom: scrolls ? 8 : 0),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: bounds.maxWidth),
                    child: Text(
                      widget.value,
                      softWrap: false,
                      maxLines: 1,
                      textAlign: widget.center
                          ? TextAlign.center
                          : TextAlign.start,
                      style: widget.style,
                    ),
                  ),
                ),
              ),
              if (scrolls)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    children: [
                      Icon(Icons.swipe, size: 18, color: style.color),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Swipe to see amount',
                          style: TextStyle(
                            fontFamily: 'Geist',
                            fontSize: 12,
                            height: 1.3,
                            color: style.color,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
