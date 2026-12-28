import 'dart:async';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/biometric_enrollment_recovery.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/biometrics/presentation/enable_biometrics_screen.dart';
import 'package:bonde/features/biometrics/presentation/widgets/biometric_scan_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/biometric_enrollment_recovery_test.dart'
    show RecoveryService, RecoveryApi;
import '../../helpers/asset_mock.dart';
import '../../helpers/biometric_enrollment_fakes.dart';

class FlowService extends RecoveryService implements DetailedBiometricService {
  bool uncertainWrite = false, unreadable = false;
  @override
  Future<bool> isBiometricEnabled() async {
    if (unreadable || (uncertainWrite && writes > 0)) {
      throw StateError('Preference unreadable');
    }
    return super.isBiometricEnabled();
  }

  @override
  Future<void> setBiometricEnabled(bool value) async {
    await super.setBiometricEnabled(value);
    if (uncertainWrite) {
      throw StateError('Uncertain preference acknowledgement');
    }
  }

  int prompts = 0;
  bool ready = true;
  BiometricIssue? failure;
  @override
  Future<BiometricCapability> checkCapability() async => ready
      ? const BiometricCapability(modalities: {BiometricModality.device})
      : const BiometricCapability(issue: BiometricIssue.noHardware);
  @override
  Future<BiometricOutcome> verify({required String reason}) async {
    prompts++;
    return failure == null
        ? const BiometricOutcome.success()
        : BiometricOutcome.failure(failure!);
  }
}

void main() {
  late FlowService service;
  late RecoveryApi api;
  late MemoryEnrollmentStore store;
  late BiometricEnrollmentRecovery recovery;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    service = FlowService();
    api = RecoveryApi();
    store = MemoryEnrollmentStore();
    recovery = testEnrollment(service, api, store: store);
  });
  Future<void> pump(WidgetTester t, {bool setup = false}) async {
    mockImageAssets(t);
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final router = GoRouter(
      initialLocation: setup ? AppRoutes.biometrics : '/scan',
      routes: [
        GoRoute(
          path: '/scan',
          builder: (_, _) => BiometricScanScreen(
            method: BiometricScanMethod.device,
            biometricService: service,
            apiClient: api,
            enrollment: recovery,
          ),
        ),
        GoRoute(
          path: AppRoutes.deviceBiometrics,
          builder: (_, _) => BiometricScanScreen(
            method: BiometricScanMethod.device,
            biometricService: service,
            apiClient: api,
            enrollment: recovery,
          ),
        ),
        GoRoute(
          path: AppRoutes.biometrics,
          builder: (_, _) => EnableBiometricsScreen(
            biometricService: service,
            enrollment: recovery,
          ),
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
    await t.pumpAndSettle();
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.tap(f);
    await t.pumpAndSettle();
  }

  testWidgets(
    'local failure offers Resume Setup; retry verifies again without repeating acknowledged report',
    (t) async {
      service.failWrite = true;
      await pump(t);
      expect(
        find.textContaining('Biometric access is still off.'),
        findsNWidgets(2),
      );
      expect(service.prompts, 1);
      expect(api.payloads, hasLength(1));
      service.failWrite = false;
      await tap(t, find.widgetWithText(FilledButton, 'Resume Setup'));
      expect(service.prompts, 2);
      expect(api.payloads, hasLength(1));
      expect(find.text('Biometrics Enabled'), findsOneWidget);
      expect(store.value, isNull);
    },
  );
  testWidgets('canceled re-enrollment accurately preserves existing access', (
    t,
  ) async {
    service.enabled = true;
    service.failure = BiometricIssue.canceled;
    await pump(t);
    expect(
      find.textContaining('Your existing biometric access has not changed.'),
      findsNWidgets(2),
    );
    expect(service.enabled, isTrue);
    expect(api.payloads, isEmpty);
    expect(store.value, isNull);
  });
  testWidgets(
    'pending restore does not prompt or report; explicit Resume Setup verifies once',
    (t) async {
      store.value = const BiometricEnrollmentPending(
        accountId: 'test-account',
        deviceId: 'old-install',
        enabled: true,
        reported: true,
      ).encode();
      await pump(t, setup: true);
      expect(service.prompts, 0);
      expect(api.payloads, isEmpty);
      await tap(t, find.widgetWithText(FilledButton, 'Resume Setup'));
      expect(service.prompts, 1);
      expect(api.payloads, isEmpty);
      expect(service.enabled, isTrue);
    },
  );
  testWidgets('pending disable can sync without biometric hardware', (t) async {
    service.ready = false;
    store.value = const BiometricEnrollmentPending(
      accountId: 'test-account',
      deviceId: 'old-install',
      enabled: false,
      reported: false,
    ).encode();
    await pump(t, setup: true);
    await tap(t, find.widgetWithText(FilledButton, 'Retry Sync'));
    expect(service.prompts, 0);
    expect(api.payloads.single['isActive'], isFalse);
    expect(store.value, isNull);
  });
  testWidgets(
    'saving waits for local preference before success; Back remains blocked',
    (t) async {
      final gate = Completer<void>();
      service.beforeWrite = (_) => gate.future;
      await pump(t);
      expect(find.text('Biometrics Enabled'), findsNothing);
      expect(find.text('Finishing biometric setup…'), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pump();
      expect(find.text('HOME'), findsNothing);
      gate.complete();
      await t.pumpAndSettle();
      expect(find.text('Biometrics Enabled'), findsOneWidget);
    },
  );
  testWidgets(
    'cleanup failure preserves enabled access and accurately offers recovery',
    (t) async {
      store.failClear = true;
      await pump(t);
      expect(service.enabled, isTrue);
      expect(
        find.textContaining('Your existing access has been kept.'),
        findsNWidgets(2),
      );
      expect(find.text('Biometrics Enabled'), findsNothing);
      store.failClear = false;
      await tap(t, find.widgetWithText(FilledButton, 'Resume Setup'));
      expect(service.prompts, 2);
      expect(api.payloads, hasLength(1));
      expect(find.text('Biometrics Enabled'), findsOneWidget);
    },
  );
  testWidgets(
    'unreadable preference after uncertain write does not falsely claim access is off',
    (t) async {
      service.uncertainWrite = true;
      await pump(t);
      expect(
        find.textContaining('could not confirm the saved access setting'),
        findsNWidgets(2),
      );
      expect(
        find.textContaining('Biometric access is still off.'),
        findsNothing,
      );
      expect(find.text('Biometrics Enabled'), findsNothing);
      expect(store.value, isNotNull);
    },
  );
  testWidgets(
    'unreadable progress uses storage recovery guidance before opening a device prompt',
    (t) async {
      service.unreadable = true;
      await pump(t);
      expect(
        find.textContaining('could not confirm the saved access setting'),
        findsNWidgets(2),
      );
      expect(find.text('Biometrics Unavailable'), findsNothing);
      expect(service.prompts, 0);
      expect(api.payloads, isEmpty);
    },
  );
}
