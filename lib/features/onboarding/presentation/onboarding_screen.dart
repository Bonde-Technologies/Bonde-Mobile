import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/widgets/bonde_back_button.dart';

const _background = Color(0xFF141313);
const _orange = Color(0xFFFF5500);
const _titleStyle = TextStyle(
  fontFamily: 'Geist',
  color: Colors.white,
  fontSize: 28,
  height: 34 / 28,
  fontWeight: FontWeight.w700,
);
const _descriptionStyle = TextStyle(
  fontFamily: 'Geist',
  color: Color(0xFFC8C8C9),
  fontSize: 16,
  height: 4 / 3,
  fontWeight: FontWeight.w400,
);

/// The three Figma onboarding segments, with a scrollable fallback for short
/// screens and larger accessibility text. Entry-screen dimensions are kept at
/// the reference scale rather than inheriting the app's compact form density.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _slides = [
    (
      image: 'assets/images/onboarding/onboarding1.png',
      title: 'Your AI Wallet',
      description:
          'Manage your money, automate everyday spending, and let BONDE handle payments with smart, secure controls built around you',
    ),
    (
      image: 'assets/images/onboarding/onboarding2.png',
      title: 'Spend your way',
      description:
          "Create cards with rules that fit your needs. Set limits, lock merchants or categories, control when a card works, or let it expire when you're done.",
    ),
    (
      image: 'assets/images/onboarding/onboarding3.png',
      title: "You're In Control",
      description:
          'BONDE can suggest and automate payments, but you decide what gets approved. Review requests, set your preferences, and stay in control of every payment',
    ),
  ];

  final _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage == _slides.length - 1) {
      context.go(AppRoutes.register);
    } else {
      _goToPage(_currentPage + 1);
    }
  }

  void _goToPage(int page) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _pageController.jumpToPage(page);
    } else {
      _pageController.animateToPage(
        page,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _previousPage() => _goToPage(_currentPage - 1);

  void _goToLogin() => context.go(AppRoutes.login);

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: _background,
      systemNavigationBarContrastEnforced: false,
    ),
    child: PopScope(
      canPop: _currentPage == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _currentPage > 0) _previousPage();
      },
      child: Scaffold(
        backgroundColor: _background,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 390),
              child: Column(
                children: [
                  SizedBox(
                    height: 48,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (_currentPage > 0)
                            BondeBackButton(onPressed: _previousPage)
                          else
                            const SizedBox(width: 36),
                          if (_currentPage < _slides.length - 1)
                            TextButton(
                              onPressed: _goToLogin,
                              style: TextButton.styleFrom(
                                foregroundColor: const Color(0xFFC8C8C9),
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(48, 48),
                                alignment: Alignment.centerRight,
                                textStyle: const TextStyle(
                                  fontFamily: 'Geist',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                              child: const Text('Skip'),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: PageView(
                      controller: _pageController,
                      onPageChanged: (page) =>
                          setState(() => _currentPage = page),
                      children: [
                        for (var index = 0; index < _slides.length; index++)
                          _OnboardingPage(
                            image: _slides[index].image,
                            title: _slides[index].title,
                            description: _slides[index].description,
                            index: index,
                            pageCount: _slides.length,
                            onNext: _nextPage,
                            onLogin: _goToLogin,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    required this.image,
    required this.title,
    required this.description,
    required this.index,
    required this.pageCount,
    required this.onNext,
    required this.onLogin,
  });

  final String image, title, description;
  final int index, pageCount;
  final VoidCallback onNext, onLogin;

  bool get isLast => index == pageCount - 1;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final textWidth = constraints.maxWidth - 32;
      final scaler = MediaQuery.textScalerOf(context);
      Size measure(String text, TextStyle style, {double? width}) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          textScaler: scaler,
          textDirection: Directionality.of(context),
        )..layout(maxWidth: width ?? textWidth);
        final size = painter.size;
        painter.dispose();
        return size;
      }

      final infoHeight =
          measure(title, _titleStyle).height +
          12 +
          measure(description, _descriptionStyle).height;
      final buttonHeight = math.max(56.0, scaler.scale(16) * 1.25 + 32);
      final footerLabel = measure(
        'Already have an account? ',
        const TextStyle(fontFamily: 'Geist', fontSize: 14, height: 18 / 14),
        width: double.infinity,
      );
      final loginWidth = math.max(
        48.0,
        measure(
          'Login',
          const TextStyle(
            fontFamily: 'Geist',
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          width: double.infinity,
        ).width,
      );
      final footerHeight = isLast
          ? math.max(40.0, scaler.scale(14) * 18 / 14) +
                6 +
                (footerLabel.width + loginWidth > textWidth
                    ? footerLabel.height
                    : 0)
          : 34.0;
      // Shrink the decorative mockup before making the content scroll. At the
      // reference size it retains its 346px area; small phones keep the action
      // visible, while enlarged text can scroll without being scaled down.
      final artHeight =
          (constraints.maxHeight -
                  infoHeight -
                  buttonHeight -
                  footerHeight -
                  32 -
                  8 -
                  24 -
                  24)
              .clamp(100.0, 346.0);

      return SingleChildScrollView(
        key: PageStorageKey('onboarding-$index'),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  SizedBox(
                    height: artHeight,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: ShaderMask(
                        blendMode: BlendMode.dstIn,
                        shaderCallback: (bounds) => const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white,
                            Colors.white,
                            Colors.transparent,
                          ],
                          stops: [0, .48, 1],
                        ).createShader(bounds),
                        child: Image.asset(
                          image,
                          width: math.min(304, artHeight * .9),
                          fit: BoxFit.contain,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(height: 24),
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: _titleStyle,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    description,
                    textAlign: TextAlign.center,
                    style: _descriptionStyle,
                  ),
                  const SizedBox(height: 32),
                  Semantics(
                    label: 'Page ${index + 1} of $pageCount',
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var dot = 0; dot < pageCount; dot++)
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: dot == index ? 24 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: dot == index
                                  ? _orange
                                  : const Color(0xFF3A3A3C),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: onNext,
                    style: FilledButton.styleFrom(
                      backgroundColor: _orange,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 56),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 16,
                      ),
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(
                        fontFamily: 'Geist',
                        fontSize: 16,
                        height: 1.25,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: Text(isLast ? 'Sign UP' : 'Next'),
                  ),
                  if (isLast) ...[
                    const SizedBox(height: 4),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'Already have an account? ',
                          style: TextStyle(
                            fontFamily: 'Geist',
                            color: Color(0xFF8E8E93),
                            fontSize: 14,
                            height: 18 / 14,
                          ),
                        ),
                        TextButton(
                          onPressed: onLogin,
                          style: TextButton.styleFrom(
                            foregroundColor: _orange,
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(48, 40),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            textStyle: const TextStyle(
                              fontFamily: 'Geist',
                              fontSize: 14,
                              height: 18 / 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          child: const Text('Login'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                  ] else
                    const SizedBox(height: 34),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
