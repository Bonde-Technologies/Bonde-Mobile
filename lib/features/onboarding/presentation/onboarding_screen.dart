import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/bonde_button.dart';
import '../../../core/widgets/bonde_scaffold.dart';

/// Onboarding carousel shown right after the splash screen.
///
/// Walks the user through BONDE's three value props using the phone-mockup
/// artwork in `assets/images/onboarding/`. Supports back/skip navigation,
/// page dots and a final CTA that routes to the sign-up flow.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const int _pageCount = 3;

  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < _pageCount - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _goToSignUp();
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _goToSignUp() => context.go(AppRoutes.register);

  void _goToLogin() => context.go(AppRoutes.login);

  @override
  Widget build(BuildContext context) => BondeScaffold(
    showBack: false,
    body: Column(
      children: [
        _OnboardingTopBar(
          canGoBack: _currentPage > 0,
          onBack: _previousPage,
          onSkip: _goToSignUp,
        ),
        Expanded(
          child: PageView(
            controller: _pageController,
            onPageChanged: (int page) {
              setState(() => _currentPage = page);
            },
            children: const [
              _OnboardingPage(
                image: 'assets/images/onboarding/onboarding1.png',
                title: 'Your AI Wallet',
                description:
                    'Manage your money, automate everyday spending, and let BONDE handle payments with smart, secure controls built around you',
              ),
              _OnboardingPage(
                image: 'assets/images/onboarding/onboarding2.png',
                title: 'Spend your way',
                description:
                    "Create cards with rules that fit your needs. Set limits, lock merchants or categories, control when a card works, or let it expire when you're done.",
              ),
              _OnboardingPage(
                image: 'assets/images/onboarding/onboarding3.png',
                title: "You're In Control",
                description:
                    'BONDE can suggest and automate payments, but you decide what gets approved. Review requests, set your preferences, and stay in control of every payment',
              ),
            ],
          ),
        ),
        _OnboardingBottomBar(
          pageCount: _pageCount,
          currentPage: _currentPage,
          onNext: _nextPage,
          onLogin: _goToLogin,
        ),
      ],
    ),
  );
}

/// Top navigation bar of the onboarding carousel: back arrow (hidden on the
/// first page) and a skip text button.
class _OnboardingTopBar extends StatelessWidget {
  const _OnboardingTopBar({
    required this.canGoBack,
    required this.onBack,
    required this.onSkip,
  });

  final bool canGoBack;
  final VoidCallback onBack;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(
      horizontal: context.dsW(20),
      vertical: context.dsH(12),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (canGoBack)
          GestureDetector(
            onTap: onBack,
            child: Container(
              padding: EdgeInsets.all(context.dsW(8)),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(context.dsR(12)),
              ),
              child: Icon(
                Icons.arrow_back_ios_new,
                size: context.dsW(16),
                color: Colors.white,
              ),
            ),
          )
        else
          SizedBox(width: context.dsW(32)),
        TextButton(
          onPressed: onSkip,
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            'Skip',
            style: TextStyle(
              color: Colors.white,
              fontSize: context.dsSp(16),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Bottom control strip of the onboarding carousel: page dots, primary CTA and
/// the "already have an account" footer shown on the last slide.
class _OnboardingBottomBar extends StatelessWidget {
  const _OnboardingBottomBar({
    required this.pageCount,
    required this.currentPage,
    required this.onNext,
    required this.onLogin,
  });

  final int pageCount;
  final int currentPage;
  final VoidCallback onNext;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: context.dsW(24)),
    child: Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(pageCount, (index) {
            final bool isActive = currentPage == index;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: EdgeInsets.symmetric(horizontal: context.dsW(3)),
              width: isActive ? context.dsW(24) : context.dsW(6),
              height: context.dsH(6),
              decoration: BoxDecoration(
                color: isActive ? Brand.primary : Colors.white24,
                borderRadius: BorderRadius.circular(context.dsR(3)),
              ),
            );
          }),
        ),
        SizedBox(height: context.dsH(28)),
        BondeButton.primary(
          onPressed: onNext,
          label: currentPage == pageCount - 1 ? 'Sign Up' : 'Next',
        ),
        SizedBox(height: context.dsH(16)),
        SizedBox(
          height: context.dsH(24),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: currentPage == pageCount - 1
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Already have an account? ',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: context.dsSp(14),
                        ),
                      ),
                      GestureDetector(
                        onTap: onLogin,
                        child: Text(
                          'Login',
                          style: TextStyle(
                            color: Brand.primary,
                            fontSize: context.dsSp(14),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ),
        SizedBox(height: context.dsH(16)),
      ],
    ),
  );
}

/// A single onboarding slide: phone-mockup artwork over title + description.
class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    required this.image,
    required this.title,
    required this.description,
  });

  final String image;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: context.dsW(24)),
    child: Column(
      children: [
        Expanded(
          flex: 4,
          child: Center(
            child: Stack(
              children: [
                Image.asset(
                  image,
                  width: context.dsW(312),
                  fit: BoxFit.contain,
                ),
                // Dark bottom fade so the artwork melts into the section below.
                const Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Brand.background],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: context.dsSp(28),
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: context.dsH(12)),
        Text(
          description,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white70,
            fontSize: context.dsSp(14),
            height: 1.4,
          ),
        ),
        const Spacer(),
      ],
    ),
  );
}
