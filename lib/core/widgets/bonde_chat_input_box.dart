import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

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
  });

  final String hintText;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onSendPressed;
  final VoidCallback? onAddPressed;
  final VoidCallback? onMicPressed;
  final bool enabled;

  @override
  State<BondeChatInputBox> createState() => _BondeChatInputBoxState();
}

class _BondeChatInputBoxState extends State<BondeChatInputBox> {
  late final TextEditingController _controller =
      widget.controller ?? TextEditingController();

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  void _handleSend() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    widget.onSendPressed?.call(text);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final canSend = _controller.text.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: Brand.chatInputFill,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Row(
        children: [
          Material(
            color: Brand.chatActionFill,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: widget.enabled ? widget.onAddPressed : null,
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Icon(Icons.add, color: Colors.white, size: 24),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: widget.focusNode,
              enabled: widget.enabled,
              style: const TextStyle(color: Colors.white, fontSize: 16),
              cursorColor: Brand.primary,
              decoration: InputDecoration(
                hintText: widget.hintText,
                hintStyle: const TextStyle(
                  color: Brand.chatHint,
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _handleSend(),
            ),
          ),
          IconButton(
            onPressed: widget.enabled ? widget.onMicPressed : null,
            splashRadius: 20,
            padding: const EdgeInsets.all(8),
            icon: ColorFiltered(
              colorFilter: const ColorFilter.mode(
                Colors.white,
                BlendMode.srcIn,
              ),
              child: Image.asset(
                'assets/icons/chat/mic.png',
                width: 24,
                height: 24,
              ),
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: canSend && widget.enabled ? _handleSend : null,
            child: Container(
              width: 44,
              height: 44,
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
                  width: 24,
                  height: 24,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
