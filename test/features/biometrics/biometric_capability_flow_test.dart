import 'dart:async';

import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/biometrics/presentation/enable_biometrics_screen.dart';
import 'package:bonde/features/biometrics/presentation/widgets/biometric_scan_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/biometric_capability_fakes.dart';
import '../../helpers/biometric_enrollment_fakes.dart';

class DelayedCapabilities extends SyntheticBiometrics {
  DelayedCapabilities() : super('generic');
  final pending = <Completer<BiometricCapability>>[];
  @override
  Future<BiometricCapability> checkCapability() {
    final reply = Completer<BiometricCapability>();
    pending.add(reply);
    return reply.future;
  }
}

void main() {
  Future<GoRouter> pump(
    WidgetTester t,
    SyntheticBiometrics service,
    SyntheticApi api, {
    bool scan = false,
    BiometricScanMethod method = BiometricScanMethod.device,
  }) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    mockImageAssets(t);
    final router = GoRouter(
      initialLocation: '/start',
      routes: [
        GoRoute(
          path: '/start',
          builder: (_, _) => scan
              ? BiometricScanScreen(
                  method: method,
                  biometricService: service,
                  apiClient: api,
                  enrollment: testEnrollment(service, api),
                )
              : EnableBiometricsScreen(
                  biometricService: service,
                  enrollment: testEnrollment(service, api),
                ),
        ),
        GoRoute(
          path: AppRoutes.deviceBiometrics,
          builder: (_, _) => const Scaffold(body: Text('DEVICE SCAN')),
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
    await t.pumpAndSettle();
    return router;
  }

  for (final scenario in [
    'face',
    'fingerprint',
    'generic',
    'both',
    'no-hardware',
    'not-enrolled',
    'not-ready',
    'unavailable',
  ]) {
    testWidgets(
      '$scenario offers only evidenced methods without authentication or persistence',
      (t) async {
        final s = SyntheticBiometrics(scenario);
        final a = SyntheticApi();
        await pump(t, s, a);
        expect(
          find.text('Face Recognition'),
          ['face', 'both'].contains(scenario) ? findsOneWidget : findsNothing,
        );
        expect(
          find.text('Fingerprint Scan'),
          ['fingerprint', 'both'].contains(scenario)
              ? findsOneWidget
              : findsNothing,
        );
        expect(
          find.text('Device Biometrics'),
          scenario == 'generic' ? findsOneWidget : findsNothing,
        );
        expect(
          t
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Continue'),
              )
              .onPressed,
          ['face', 'fingerprint', 'generic', 'both'].contains(scenario)
              ? isNotNull
              : isNull,
        );
        expect(s.prompts, 0);
        expect(s.writes, 0);
        expect(a.posts, 0);
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'a stale capability probe cannot overwrite the settings-return refresh',
    (t) async {
      final s = DelayedCapabilities();
      final a = SyntheticApi();
      await pump(t, s, a);
      expect(find.text('Checking device biometrics…'), findsOneWidget);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      s.pending.last.complete(
        const BiometricCapability(modalities: {BiometricModality.fingerprint}),
      );
      await t.pumpAndSettle();
      s.pending.first.complete(
        const BiometricCapability(modalities: {BiometricModality.face}),
      );
      await t.pumpAndSettle();
      expect(find.text('Fingerprint Scan'), findsOneWidget);
      expect(find.text('Face Recognition'), findsNothing);
      expect(s.prompts, 0);
      expect(a.posts, 0);
    },
  );
  testWidgets(
    'settings return refreshes enrollment and Continue rechecks before routing',
    (t) async {
      final s = SyntheticBiometrics('not-enrolled');
      final a = SyntheticApi();
      await pump(t, s, a);
      expect(find.text('Set Up Device Biometrics'), findsOneWidget);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      s.scenario = 'generic';
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpAndSettle();
      expect(find.text('Device Biometrics'), findsOneWidget);
      s.scenario = 'no-hardware';
      await t.ensureVisible(find.text('Continue'));
      await t.tap(find.text('Continue'));
      await t.pumpAndSettle();
      expect(find.text('DEVICE SCAN'), findsNothing);
      expect(find.text('Biometrics Not Available'), findsOneWidget);
      expect(s.prompts, 0);
    },
  );
  testWidgets(
    'generic Continue opens device presentation; decline writes nothing',
    (t) async {
      final s = SyntheticBiometrics('generic');
      final a = SyntheticApi();
      final r = await pump(t, s, a);
      await t.ensureVisible(find.text('Continue'));
      await t.tap(find.text('Continue'));
      await t.pumpAndSettle();
      expect(find.text('DEVICE SCAN'), findsOneWidget);
      r.pop();
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Not Right Now'));
      await t.tap(find.text('Not Right Now'));
      await t.pumpAndSettle();
      expect(find.text('HOME'), findsOneWidget);
      expect(s.writes, 0);
      expect(a.posts, 0);
    },
  );
  final issues = {
    'no-hardware': BiometricIssue.noHardware,
    'not-enrolled': BiometricIssue.notEnrolled,
    'not-ready': BiometricIssue.notReady,
    'unavailable': BiometricIssue.unavailable,
    'canceled': BiometricIssue.canceled,
    'temporary-lockout': BiometricIssue.temporaryLockout,
    'locked-out': BiometricIssue.lockedOut,
    'busy': BiometricIssue.busy,
    'not-recognized': BiometricIssue.notRecognized,
  };
  for (final e in issues.entries) {
    testWidgets(
      '${e.key} is accurate, never enables and follows the appropriate action',
      (t) async {
        final s = SyntheticBiometrics(e.key);
        final a = SyntheticApi();
        await pump(t, s, a, scan: true);
        expect(find.text(e.value.title), findsOneWidget);
        expect(find.text(e.value.message), findsNWidgets(2));
        expect(s.writes, 0);
        expect(a.posts, 0);
        expect(find.text('HOME'), findsNothing);
        if ([
          'no-hardware',
          'not-enrolled',
          'not-ready',
          'unavailable',
        ].contains(e.key)) {
          expect(s.prompts, 0);
        }
        final primary = find.byKey(const ValueKey('biometric-result-primary'));
        await t.ensureVisible(primary);
        await t.tap(primary);
        await t.pumpAndSettle();
        if (e.value.retryable) {
          expect(find.text('SETUP'), findsNothing);
          expect(find.text(e.value.title), findsOneWidget);
        } else {
          expect(find.text('SETUP'), findsOneWidget);
        }
        expect(s.writes, 0);
        expect(a.posts, 0);
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'a removed requested modality returns to setup without an OS prompt',
    (t) async {
      final s = SyntheticBiometrics('fingerprint');
      final a = SyntheticApi();
      await pump(t, s, a, scan: true, method: BiometricScanMethod.face);
      expect(find.text('Available Method Changed'), findsOneWidget);
      expect(s.prompts, 0);
      expect(s.writes, 0);
      expect(a.posts, 0);
      final action = find.byKey(const ValueKey('biometric-result-primary'));
      await t.ensureVisible(action);
      await t.tap(action);
      await t.pumpAndSettle();
      expect(find.text('SETUP'), findsOneWidget);
    },
  );
  testWidgets(
    'confirmed generic verification records DEVICE and enables only after server report',
    (t) async {
      final s = SyntheticBiometrics('generic');
      final a = SyntheticApi();
      await pump(t, s, a, scan: true);
      expect(s.prompts, 1);
      expect(a.posts, 1);
      expect(a.payload, containsPair('biometricType', 'DEVICE'));
      expect(s.writes, 1);
      expect(find.text('Biometrics Enabled'), findsOneWidget);
    },
  );
}
