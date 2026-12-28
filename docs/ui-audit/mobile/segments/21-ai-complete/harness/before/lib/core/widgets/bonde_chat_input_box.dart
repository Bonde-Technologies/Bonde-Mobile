import 'package:flutter/material.dart';

import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';

/// Reusable chat composer: a pill-shaped input with an add/plus action, a
/// mic button (`assets/icons/chat/mic.png`), and an orange send button
/// (`assets/icons/chat/send.png`).
///
/// Sends via the send button or the keyboard. Submits call [onSendPressed]
/// with the trimmed text and clear the field; empty input is ignored.
class BondeChatInputBox extends StatefulWidget {
  const BondeChatInputBox({
    super.key,
    this.hintText = 'Ask Bonde anything...',
    this.controller,
    this.focusNode,
    this.onSendPressed,
    this.onAddPressed,
    this.onMicPressed,
    this.enabled = true,
    this.hasAttachments = false,
  });

  final String hintText;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onSendPressed;
  final VoidCallback? onAddPressed;
  final VoidCallback? onMicPressed;
  final bool enabled;
  final bool hasAttachments;

  @override
  State<BondeChatInputBox> createState() => _BondeChatInputBoxState();
}

class _BondeChatInputBoxState extends State<BondeChatInputBox> {
  late final TextEditingController _controller =
      widget.controller ?? TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  void _handleSend() {
    final text = _controller.text.trim();
    if ((text.isEmpty && !widget.hasAttachments) ||
        !widget.enabled ||
        widget.onSendPressed == null) {
      return;
    }
    widget.onSendPressed?.call(text);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final canSend = _controller.text.trim().isNotEmpty || widget.hasAttachments;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.dsW(6),
        vertical: context.dsH(6),
      ),
      decoration: BoxDecoration(
        color: Brand.chatInputFill,
        borderRadius: BorderRadius.circular(context.dsR(32)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Semantics(
            label: 'Add content',
            button: true,
            enabled: widget.enabled && widget.onAddPressed != null,
            child: Material(
              color: Brand.chatActionFill,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: widget.enabled ? widget.onAddPressed : null,
                child: SizedBox(
                  width: context.dsR(40),
                  height: context.dsR(40),
                  child: Icon(
                    Icons.add,
                    color: Colors.white,
                    size: context.dsW(22),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(width: context.dsW(12)),
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: widget.focusNode,
              enabled: widget.enabled,
              style: TextStyle(color: Colors.white, fontSize: context.dsSp(14)),
              cursorColor: Brand.primary,
              decoration: InputDecoration(
                filled: false,
                fillColor: Colors.transparent,
                hintText: widget.hintText,
                hintStyle: TextStyle(
                  color: Brand.chatHint,
                  fontSize: context.dsSp(14),
                  fontWeight: FontWeight.w400,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: context.dsH(8)),
              ),
              onSubmitted: (_) => _handleSend(),
            ),
          ),
          IconButton(
            tooltip: 'Voice input',
            onPressed: widget.enabled ? widget.onMicPressed : null,
            splashRadius: context.dsR(20),
            padding: EdgeInsets.all(context.dsW(8)),
            constraints: const BoxConstraints(),
            icon: ColorFiltered(
              colorFilter: const ColorFilter.mode(
                Colors.white,
                BlendMode.srcIn,
              ),
              child: Image.asset(
                'assets/icons/chat/mic.png',
                excludeFromSemantics: true,
                width: context.dsR(20),
                height: context.dsR(20),
              ),
            ),
          ),
          SizedBox(width: context.dsW(6)),
          Semantics(
            label: 'Send message',
            button: true,
            enabled: canSend && widget.enabled && widget.onSendPressed != null,
            child: GestureDetector(
              onTap: canSend && widget.enabled && widget.onSendPressed != null
                  ? _handleSend
                  : null,
              child: Container(
                width: context.dsR(40),
                height: context.dsR(40),
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Brand.primary,
                  shape: BoxShape.circle,
                ),
                child: ColorFiltered(
                  colorFilter: const ColorFilter.mode(
                    Colors.white,
                    BlendMode.srcIn,
                  ),
                  child: Image.asset(
                    'assets/icons/chat/send.png',
                    excludeFromSemantics: true,
                    width: context.dsR(20),
                    height: context.dsR(20),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
