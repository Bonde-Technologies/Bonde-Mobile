import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../utils/responsive.dart';

/// Reusable "Resend code in 0:MM / Resend code" control with its own
/// countdown, shared by every OTP/verification screen.
///
/// Starts counting down from [seconds] on mount, stays disabled while the
/// countdown runs, and becomes tappable once it reaches zero — firing
/// [onResend] and restarting the countdown.
class BondeResendCountdown extends StatefulWidget {
  const BondeResendCountdown({
    super.key,
    required this.onResend,
    this.seconds = 59,
  });

  final VoidCallback onResend;
  final int seconds;

  @override
  State<BondeResendCountdown> createState() => _BondeResendCountdownState();
}

class _BondeResendCountdownState extends State<BondeResendCountdown> {
  late int _secondsRemaining = widget.seconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void didUpdateWidget(BondeResendCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seconds != widget.seconds) {
      _startTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _secondsRemaining = widget.seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
      } else {
        timer.cancel();
      }
    });
  }

  void _resend() {
    _startTimer();
    widget.onResend();
  }

  @override
  Widget build(BuildContext context) {
    final bool canResend = _secondsRemaining == 0;

    final Widget child = canResend
        ? Text(
            'Resend code',
            style: TextStyle(
              color: Brand.primary,
              fontSize: context.dsSp(14),
              fontWeight: FontWeight.bold,
            ),
          )
        : RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: TextStyle(
                color: Colors.white70,
                fontSize: context.dsSp(14),
              ),
              children: [
                const TextSpan(text: 'Resend code in '),
                TextSpan(
                  text: '0:${_secondsRemaining.toString().padLeft(2, '0')}',
                  style: const TextStyle(
                    color: Brand.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          );

    return GestureDetector(onTap: canResend ? _resend : null, child: child);
  }
}
