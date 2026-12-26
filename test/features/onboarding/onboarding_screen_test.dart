import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/features/onboarding/presentation/onboarding_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/set_design_size.dart';

void main() {
  testWidgets('shows the first page by default', (tester) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    await tester.pumpWidget(const MaterialApp(home: OnboardingScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Your AI Wallet'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    // Back arrow is hidden on the first page.
    expect(find.byIcon(Icons.arrow_back_ios_new), findsNothing);
  });

  testWidgets('Next advances through pages and the button becomes Sign UP', (
    tester,
  ) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    await tester.pumpWidget(const MaterialApp(home: OnboardingScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Spend your way'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text("You're In Control"), findsOneWidget);
    expect(find.text('Sign UP'), findsOneWidget);
    expect(find.text('Already have an account? '), findsOneWidget);
    expect(find.text('Skip'), findsNothing);
  });

  testWidgets('Skip jumps straight to the login route', (tester) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const OnboardingScreen()),
        GoRoute(path: AppRoutes.login, builder: (_, _) => const Placeholder()),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      AppRoutes.login,
    );
  });

  testWidgets(
    'system back steps through the carousel before allowing route exit',
    (tester) async {
      setDesignSize(tester);
      mockImageAssets(tester);
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(path: '/', builder: (_, _) => const OnboardingScreen()),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
      }
      expect(find.text("You're In Control"), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Spend your way'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Your AI Wallet'), findsOneWidget);
      expect(
        tester
            .widget<PopScope>(find.byWidgetPredicate((w) => w is PopScope))
            .canPop,
        isTrue,
      );
    },
  );

  testWidgets('reduced motion changes slides without a scroll animation', (
    tester,
  ) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: OnboardingScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pump();
    expect(find.text('Spend your way'), findsOneWidget);
    final controller = tester
        .widget<PageView>(find.byType(PageView))
        .controller!;
    expect(controller.position.isScrollingNotifier.value, isFalse);
    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    expect(find.text('Your AI Wallet'), findsOneWidget);
    expect(controller.position.isScrollingNotifier.value, isFalse);
  });
}

class Placeholder extends StatelessWidget {
  const Placeholder({super.key});

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: Text('Sign-up')));
}
