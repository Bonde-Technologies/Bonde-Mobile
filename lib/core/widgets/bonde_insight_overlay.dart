import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../utils/responsive.dart';
import 'bonde_chat_input_box.dart';
import 'bonde_insight_header.dart';
import 'bonde_talk_card.dart';
import 'dashed_border_painter.dart';

/// Stacked Bonde insight overlay: a dashed, primary-bordered insight card with
/// the 'Talk to Bonde' card pulled up to overlap its bottom edge by
/// [overlapOffset].
///
/// The talk card embeds the reusable [BondeChatInputBox], so this widget is
/// self-contained: supply the copy and the input callbacks.
class BondeInsightOverlay extends StatelessWidget {
  const BondeInsightOverlay({
    super.key,
    required this.insightTitle,
    required this.insightBody,
    required this.talkTitle,
    required this.talkSubtitle,
    this.inputHint = 'Ask Bonde anything...',
    this.overlapOffset = -54,
    this.onSendPressed,
    this.onAddPressed,
    this.onMicPressed,
    this.onOpenChat,
    this.interactive = true,
  });

  final String insightTitle;
  final String insightBody;
  final String talkTitle;
  final String talkSubtitle;
  final String inputHint;

  /// Vertical offset that pulls the talk card up to overlap the insight card.
  final double overlapOffset;

  final ValueChanged<String>? onSendPressed;
  final VoidCallback? onAddPressed;
  final VoidCallback? onMicPressed;
  final VoidCallback? onOpenChat;

  /// Whether the talk card can receive input or open chat.
  final bool interactive;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      DashedBorder(
        color: Brand.primary,
        strokeWidth: 2.0,
        dashWidth: context.dsW(6),
        dashSpace: context.dsW(4),
        borderRadius: context.dsR(24),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(
            context.dsW(20.0),
            context.dsW(20.0),
            context.dsW(20.0),
            context.dsH(28.0),
          ),
          decoration: BoxDecoration(
            color: Brand.insightFill,
            borderRadius: BorderRadius.circular(context.dsR(24)),
          ),
          child: BondeInsightHeader(title: insightTitle, body: insightBody),
        ),
      ),
      Transform.translate(
        offset: Offset(0, overlapOffset),
        child: AbsorbPointer(
          absorbing: !interactive,
          child: ExcludeFocus(
            excluding: !interactive,
            child: BondeTalkCard(
              title: talkTitle,
              onTap: interactive ? onOpenChat : null,
              subtitle: talkSubtitle,
              inputBox: BondeChatInputBox(
                hintText: inputHint,
                enabled: interactive,
                onSendPressed: onSendPressed,
                onAddPressed: onAddPressed,
                onMicPressed: onMicPressed,
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
