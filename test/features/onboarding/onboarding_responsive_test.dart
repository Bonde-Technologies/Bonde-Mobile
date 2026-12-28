import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/onboarding/presentation/onboarding_screen.dart';
import 'package:bonde/features/onboarding/presentation/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/asset_mock.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    // Layout assertions use the shipped typeface, not Flutter's Ahem test font.
    final geist = FontLoader('Geist')
      ..addFont(rootBundle.load('assets/fonts/Geist-Variable.ttf'));
    await geist.load();
  });
  final layouts = [
    (
      name: 'small iPhone',
      size: const Size(320, 568),
      top: 20.0,
      bottom: 0.0,
      text: 1.0,
    ),
    (
      name: 'small Android, larger text',
      size: const Size(360, 640),
      top: 24.0,
      bottom: 24.0,
      text: 1.5,
    ),
    (
      name: 'reference iPhone',
      size: const Size(390, 844),
      top: 47.0,
      bottom: 34.0,
      text: 1.0,
    ),
    (
      name: 'large iPhone',
      size: const Size(414, 896),
      top: 44.0,
      bottom: 34.0,
      text: 1.0,
    ),
    (
      name: 'large notched phone, double text',
      size: const Size(430, 932),
      top: 59.0,
      bottom: 34.0,
      text: 2.0,
    ),
    (
      name: 'landscape',
      size: const Size(568, 320),
      top: 0.0,
      bottom: 24.0,
      text: 1.0,
    ),
    (
      name: 'wide foldable',
      size: const Size(600, 960),
      top: 24.0,
      bottom: 24.0,
      text: 1.5,
    ),
    (
      name: 'small phone, double text',
      size: const Size(320, 568),
      top: 20.0,
      bottom: 0.0,
      text: 2.0,
    ),
    (
      name: 'notched landscape',
      size: const Size(844, 390),
      top: 0.0,
      bottom: 21.0,
      text: 1.0,
    ),
  ];

  for (final layout in layouts) {
    testWidgets(
      '${layout.name}: every page stays readable and signup reachable',
      (tester) async {
        tester.view.physicalSize = layout.size;
        tester.view.devicePixelRatio = 1;
        tester.view.padding = FakeViewPadding(
          top: layout.top,
          bottom: layout.bottom,
          left: layout.name == 'notched landscape' ? 44 : 0,
          right: layout.name == 'notched landscape' ? 44 : 0,
        );
        addTearDown(tester.view.reset);
        mockImageAssets(tester);
        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(path: '/', builder: (_, _) => const OnboardingScreen()),
            GoRoute(
              path: AppRoutes.register,
              builder: (_, _) => const Scaffold(body: Text('REGISTER')),
            ),
            GoRoute(
              path: AppRoutes.login,
              builder: (_, _) => const Scaffold(body: Text('LOGIN')),
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          MaterialApp.router(
            theme: BondeTheme.dark(),
            routerConfig: router,
            builder: (_, child) => MediaQuery(
              data: MediaQueryData(
                size: layout.size,
                padding: EdgeInsets.only(
                  top: layout.top,
                  bottom: layout.bottom,
                  left: layout.name == 'notched landscape' ? 44 : 0,
                  right: layout.name == 'notched landscape' ? 44 : 0,
                ),
                textScaler: TextScaler.linear(layout.text),
              ),
              child: child!,
            ),
          ),
        );
        await tester.pumpAndSettle();
        for (final title in [
          'Your AI Wallet',
          'Spend your way',
          "You're In Control",
        ]) {
          expect(find.text(title), findsOneWidget);
          expect(tester.takeException(), isNull);
          final action = find.widgetWithText(
            FilledButton,
            title == "You're In Control" ? 'Sign UP' : 'Next',
          );
          if (layout.text == 1 && layout.size.height >= 568) {
            expect(action.hitTestable(), findsOneWidget);
            expect(
              tester.getRect(action).bottom,
              lessThanOrEqualTo(layout.size.height - layout.bottom),
            );
          }
          if (title == "You're In Control") {
            final login = find.widgetWithText(TextButton, 'Login');
            await tester.ensureVisible(login);
            await tester.pumpAndSettle();
            expect(login.hitTestable(), findsOneWidget);
          }
          await tester.ensureVisible(action);
          await tester.pumpAndSettle();
          final bounds = tester.getRect(action);
          expect(bounds.left, greaterThanOrEqualTo(0));
          expect(bounds.right, lessThanOrEqualTo(layout.size.width));
          expect(bounds.height, greaterThanOrEqualTo(56));
          expect(action.hitTestable(), findsOneWidget);
          if (title == "You're In Control") {
            expect(find.text('Skip'), findsNothing);
          }
          await tester.tap(action);
          await tester.pumpAndSettle();
        }
        expect(find.text('REGISTER'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '${layout.name}: splash completion fires once without overflow',
      (tester) async {
        tester.view.physicalSize = layout.size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        mockImageAssets(tester);
        var completed = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: BondeTheme.dark(),
            builder: (_, child) => MediaQuery(
              data: MediaQueryData(
                size: layout.size,
                textScaler: TextScaler.linear(layout.text),
              ),
              child: child!,
            ),
            home: SplashScreen(onFinished: () => completed++),
          ),
        );
        await tester.pump(const Duration(milliseconds: 2600));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 3));
        expect(completed, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
