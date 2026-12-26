import 'dart:async';

import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/biometrics/presentation/widgets/biometric_scan_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/biometric_enrollment_fakes.dart';
import '../../helpers/biometric_prompt_fakes.dart';

void main() {
  Future<GoRouter> pump(
    WidgetTester t,
    BiometricScanMethod method,
    PromptTestService service,
    SyntheticApi api,
  ) async {
    SharedPreferences.setMockInitialValues({});
    mockImageAssets(t);
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    addTearDown(service.finishPending);
    final router = GoRouter(
      initialLocation: '/scan',
      routes: [
        GoRoute(
          path: '/scan',
          builder: (_, _) => BiometricScanScreen(
            method: method,
            biometricService: service,
            apiClient: api,
            enrollment: testEnrollment(service, api),
          ),
        ),
        GoRoute(
          path: '/cover',
          builder: (_, _) => const Scaffold(body: Text('COVER')),
        ),
        GoRoute(
          path: AppRoutes.biometrics,
          builder: (_, _) => const Scaffold(body: Text('SETUP')),
        ),
        GoRoute(
          path: AppRoutes.home,
          builder: (_, _) => const Scaffold(body: Text('HOME')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await t.pumpWidget(
      MaterialApp.router(theme: BondeTheme.dark(), routerConfig: router),
    );
    await t.pump();
    return router;
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.tap(f);
    await t.pumpAndSettle();
  }

  for (final method in BiometricScanMethod.values) {
    testWidgets(
      '${method.name} starts from the first frame, not an animation timer',
      (t) async {
        final s = PromptTestService(), a = promptApi();
        await pump(t, method, s, a);
        expect(s.prompts, 1);
        expect(
          find.text('Preparing secure\ndevice verification.'),
          findsNothing,
        );
        expect(s.writes, 0);
        expect(a.posts, 0);
        await t.pump(const Duration(seconds: 10));
        expect(s.prompts, 1);
        expect(a.posts, 0);
      },
    );
    testWidgets(
      '${method.name} Back stops once, ignores late success and never enrolls',
      (t) async {
        final s = PromptTestService(), a = promptApi();
        await pump(t, method, s, a);
        await t.tap(find.byTooltip('Back'));
        await t.pumpAndSettle();
        expect(s.stops, 1);
        expect(find.text('SETUP'), findsOneWidget);
        s.complete();
        await t.pumpAndSettle();
        expect(a.posts, 0);
        expect(s.writes, 0);
        expect(find.text('HOME'), findsNothing);
      },
    );
    testWidgets(
      '${method.name} disposal stops the owned prompt and suppresses late success',
      (t) async {
        final s = PromptTestService(), a = promptApi();
        await pump(t, method, s, a);
        await t.pumpWidget(const SizedBox());
        expect(s.stops, 1);
        s.complete();
        await t.pump();
        expect(a.posts, 0);
        expect(s.writes, 0);
      },
    );
    for (final state in [
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.detached,
    ]) {
      testWidgets(
        '${method.name} $state cancels and resume requires explicit retry',
        (t) async {
          final s = PromptTestService(), a = promptApi();
          await pump(t, method, s, a);
          t.binding.handleAppLifecycleStateChanged(state);
          await t.pump();
          expect(s.stops, 1);
          s.complete();
          await t.pump();
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
          await t.pumpAndSettle();
          expect(s.prompts, 1);
          expect(a.posts, 0);
          expect(s.writes, 0);
          await tap(t, find.widgetWithText(TextButton, 'Try Again'));
          expect(s.prompts, 2);
          expect(s.stops, 1);
          expect(a.posts, 0);
        },
      );
    }
    testWidgets(
      '${method.name} inactive native UI does not cancel; confirmed result waits for resume',
      (t) async {
        final s = PromptTestService(), a = promptApi();
        await pump(t, method, s, a);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        s.complete();
        await t.pump();
        expect(s.stops, 0);
        expect(a.posts, 0);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await t.pumpAndSettle();
        expect(a.posts, 1);
        expect(s.writes, 1);
        expect(find.text('Biometrics Enabled'), findsOneWidget);
      },
    );
    testWidgets(
      '${method.name} covering the route stops once and never auto-reprompts',
      (t) async {
        final s = PromptTestService(), a = promptApi();
        final r = await pump(t, method, s, a);
        unawaited(r.push('/cover'));
        await t.pumpAndSettle();
        expect(s.stops, 1);
        s.complete();
        await t.pump();
        r.pop();
        await t.pumpAndSettle();
        expect(s.prompts, 1);
        expect(a.posts, 0);
        expect(s.writes, 0);
        await tap(t, find.widgetWithText(TextButton, 'Try Again'));
        expect(s.prompts, 2);
      },
    );
    testWidgets(
      '${method.name} late capability reply after background cannot launch a prompt',
      (t) async {
        final s = PromptTestService(), a = promptApi();
        final cap = Completer<BiometricCapability>();
        s.capabilityReply = cap.future;
        await pump(t, method, s, a);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        cap.complete(
          const BiometricCapability(modalities: {BiometricModality.device}),
        );
        await t.pump();
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await t.pumpAndSettle();
        expect(s.prompts, 0);
        expect(a.posts, 0);
        await tap(t, find.widgetWithText(TextButton, 'Try Again'));
        expect(s.prompts, 1);
      },
    );
  }
}
