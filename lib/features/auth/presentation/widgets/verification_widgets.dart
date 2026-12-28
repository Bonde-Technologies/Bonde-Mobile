import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'auth_entry_widgets.dart';

/// Email and phone OTP fields. Full paste/autofill replaces the entire code;
/// the phone row keeps six digits while adapting its square cells to width.
class VerificationCodeFields extends StatelessWidget {
  const VerificationCodeFields({
    super.key,
    required this.controllers,
    required this.focusNodes,
    required this.onChanged,
    required this.onSubmitted,
    this.enabled = true,
  });
  final List<TextEditingController> controllers;
  final List<FocusNode> focusNodes;
  final VoidCallback onChanged, onSubmitted;
  final bool enabled;

  int get _count => controllers.length;

  void _change(int index, String value) {
    if (value.length > 1) {
      final start = value.length == _count ? 0 : index;
      if (value.length == _count) {
        for (final c in controllers) {
          c.clear();
        }
      }
      for (
        var offset = 0;
        offset < value.length && start + offset < _count;
        offset++
      ) {
        controllers[start + offset].value = TextEditingValue(
          text: value[offset],
          selection: const TextSelection.collapsed(offset: 1),
        );
      }
      focusNodes[math.min(start + value.length, _count - 1)].requestFocus();
    } else {
      controllers[index].value = TextEditingValue(
        text: value,
        selection: TextSelection.collapsed(offset: value.length),
      );
      if (value.isEmpty && index > 0) {
        focusNodes[index - 1].requestFocus();
      } else if (value.isNotEmpty && index < _count - 1) {
        focusNodes[index + 1].requestFocus();
      }
    }
    onChanged();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final gap = _count == 4 ? 12.0 : 8.0;
      final width = math.min(
        64.0,
        math.max(0.0, (constraints.maxWidth - gap * (_count - 1)) / _count),
      );
      final height = math.max(
        _count == 4 ? 64.0 : width,
        MediaQuery.textScalerOf(context).scale(24) * 1.2 +
            (_count == 4 ? 16 : 12),
      );
      return SizedBox(
        height: math.max(64.0, height),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_count, (index) {
            final highlighted =
                controllers[index].text.isNotEmpty ||
                focusNodes[index].hasFocus;
            return Padding(
              padding: EdgeInsets.only(right: index < _count - 1 ? gap : 0),
              child: Container(
                key: ValueKey('verification-otp-box-$index'),
                width: width,
                height: height,
                decoration: BoxDecoration(
                  color: const Color(0x0EFFFFFF),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: highlighted
                        ? authEntryOrange
                        : const Color(0x14FFFFFF),
                    width: highlighted ? 1.5 : 1,
                  ),
                ),
                child: Center(
                  child: Focus(
                    onFocusChange: (_) => onChanged(),
                    child: Semantics(
                      label: 'Digit ${index + 1} of $_count',
                      child: TextField(
                        controller: controllers[index],
                        focusNode: focusNodes[index],
                        enabled: enabled,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        textInputAction: index == _count - 1
                            ? TextInputAction.done
                            : TextInputAction.next,
                        autofillHints: index == 0
                            ? const [AutofillHints.oneTimeCode]
                            : null,
                        autocorrect: false,
                        enableSuggestions: false,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(_count),
                        ],
                        onTap: () =>
                            controllers[index].selection = TextSelection(
                              baseOffset: 0,
                              extentOffset: controllers[index].text.length,
                            ),
                        onChanged: (value) => _change(index, value),
                        onSubmitted: (_) {
                          if (index == _count - 1) {
                            onSubmitted();
                          } else {
                            focusNodes[index + 1].requestFocus();
                          }
                        },
                        style: const TextStyle(
                          fontFamily: 'Geist',
                          fontSize: 24,
                          height: 1.2,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                        decoration: const InputDecoration(
                          isCollapsed: true,
                          filled: false,
                          contentPadding: EdgeInsets.zero,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      );
    },
  );
}

String normalizeVerificationPhone(String value) =>
    value.trim().replaceAll(RegExp(r'[\s().-]'), '');

class VerificationPage extends StatelessWidget {
  const VerificationPage({
    super.key,
    required this.title,
    required this.icon,
    required this.subtitle,
    required this.children,
    this.trailing,
  });
  final String title, icon;
  final Widget subtitle;
  final List<Widget> children;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      AuthEntryPage(
        title: title,
        subtitle: '',
        header: Center(
          child: Image.asset(
            icon,
            width: 54,
            height: 54,
            excludeFromSemantics: true,
          ),
        ),
        headerGap: 32,
        subtitleWidget: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 316),
            child: subtitle,
          ),
        ),
        children: children,
      ),
      if (trailing != null)
        Positioned(
          top: MediaQuery.paddingOf(context).top,
          right: MediaQuery.paddingOf(context).right + 16,
          child: trailing!,
        ),
    ],
  );
}

const verificationBody = TextStyle(
  fontFamily: 'Geist',
  fontSize: 14,
  height: 18 / 14,
  color: authEntryMuted,
  fontWeight: FontWeight.w400,
);

class VerificationAction extends StatelessWidget {
  const VerificationAction({
    super.key,
    required this.label,
    required this.onPressed,
  });
  final String label;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => Center(
    child: TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 44),
        padding: EdgeInsets.zero,
        foregroundColor: authEntryOrange,
        textStyle: const TextStyle(
          fontFamily: 'Geist',
          fontSize: 14,
          height: 18 / 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      child: Text(label, textAlign: TextAlign.center),
    ),
  );
}

class VerificationFeedback extends StatelessWidget {
  const VerificationFeedback(this.message, {super.key});
  final String message;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Semantics(
      liveRegion: true,
      child: Text(
        message,
        style: verificationBody.copyWith(color: const Color(0xFFE53935)),
        textAlign: TextAlign.center,
      ),
    ),
  );
}

/// A resend deadline, independent of rebuilds and reconciled when resuming.
/// Screens restart only after a confirmed delivery response, or allow retry on failure.
class VerificationCountdown extends ChangeNotifier with WidgetsBindingObserver {
  VerificationCountdown({DateTime Function()? clock, bool ready = false})
    : _clock = clock ?? DateTime.now {
    WidgetsBinding.instance.addObserver(this);
    if (ready) {
      allowRetry();
    } else {
      restart();
    }
  }
  final DateTime Function() _clock;
  late DateTime _deadline;
  Timer? _timer;
  int remaining = 0;
  bool get ready => remaining == 0;
  void restart() {
    _timer?.cancel();
    remaining = 59;
    _deadline = _clock().add(const Duration(seconds: 59));
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => refresh());
    notifyListeners();
  }

  void allowRetry() {
    _timer?.cancel();
    _deadline = _clock();
    remaining = 0;
    notifyListeners();
  }

  void refresh() {
    final next = (_deadline.difference(_clock()).inMilliseconds / 1000)
        .ceil()
        .clamp(0, 59);
    if (next != remaining) {
      remaining = next;
      notifyListeners();
    }
    if (next == 0) _timer?.cancel();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}

class VerificationResend extends StatelessWidget {
  const VerificationResend({
    super.key,
    required this.countdown,
    required this.onPressed,
    this.sending = false,
    this.enabled = true,
    this.requestCode = false,
  });
  final VerificationCountdown countdown;
  final VoidCallback onPressed;
  final bool sending, enabled, requestCode;
  @override
  Widget build(BuildContext context) => Center(
    child: TextButton(
      onPressed: enabled && !sending && (countdown.ready || requestCode)
          ? onPressed
          : null,
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 44),
        padding: EdgeInsets.zero,
        alignment: Alignment.topCenter,
        foregroundColor: authEntryOrange,
        textStyle: verificationBody.copyWith(fontWeight: FontWeight.w600),
      ),
      child: sending
          ? const Text('Sending code…')
          : requestCode
          ? const Text('Send code')
          : countdown.ready
          ? const Text('Resend code')
          : Text.rich(
              TextSpan(
                style: verificationBody,
                children: [
                  const TextSpan(text: 'Resend code in '),
                  TextSpan(
                    text: '0:${countdown.remaining.toString().padLeft(2, '0')}',
                    style: const TextStyle(
                      color: authEntryOrange,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
            ),
    ),
  );
}
