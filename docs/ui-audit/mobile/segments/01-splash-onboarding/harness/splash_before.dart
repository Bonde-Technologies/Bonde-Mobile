import 'package:flutter/material.dart';

import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_screen_background.dart';

/// Branded splash screen shown while the app boots.
///
/// Plays a staggered fade + scale entrance (logo, subtitle, bottom handle)
/// and fires [onFinished] when the sequence completes so the router can
/// advance to the next destination.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.onFinished});

  final VoidCallback? onFinished;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<double> _subtitleFade;
  late final Animation<Offset> _subtitleSlide;
  late final Animation<double> _handleFade;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 2500),
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed) {
            widget.onFinished?.call();
          }
        });

    _logoFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
    );
    _logoScale = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.45, curve: Curves.easeOutBack),
      ),
    );
    _subtitleFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.35, 0.75, curve: Curves.easeOut),
    );
    _subtitleSlide =
        Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.35, 0.75, curve: Curves.easeOutCubic),
          ),
        );
    _handleFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.6, 1.0, curve: Curves.easeOut),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    showBack: false,
    background: const BondeSolidBackground(color: Brand.splashBackground),
    body: Column(
      children: [
        const Spacer(),
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FadeTransition(
                opacity: _logoFade,
                child: ScaleTransition(
                  scale: _logoScale,
                  child: Image.asset(
                    'assets/logo/logo.png',
                    width: context.dsW(200),
                  ),
                ),
              ),
              SizedBox(height: context.dsH(20)),
              FadeTransition(
                opacity: _subtitleFade,
                child: SlideTransition(
                  position: _subtitleSlide,
                  child: Text(
                    'AI-POWERED WALLET',
                    style: TextStyle(
                      color: Brand.splashMuted,
                      fontSize: context.dsSp(14),
                      fontWeight: FontWeight.w500,
                      letterSpacing: context.dsSp(3),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        FadeTransition(
          opacity: _handleFade,
          child: Container(
            width: context.dsW(140),
            height: context.dsH(5),
            margin: EdgeInsets.only(bottom: context.dsH(8)),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(context.dsR(10)),
            ),
          ),
        ),
      ],
    ),
  );
}
