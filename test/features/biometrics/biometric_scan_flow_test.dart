import 'dart:async';
import 'dart:io';

import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/biometrics/presentation/face_recognition_screen.dart';
import 'package:bonde/features/biometrics/presentation/fingerprint_scan_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/biometric_enrollment_fakes.dart';

class ScanService implements BiometricService {
  Future<bool> Function()? available;
  Future<bool> Function()? auth;
  int checks = 0, authCalls = 0, writes = 0;
  bool enabled = false, failWrite = false;
  @override
  Future<bool> isBiometricAvailable() {
    checks++;
    return available?.call() ?? Future.value(true);
  }

  @override
  Future<bool> authenticate({required String reason}) {
    authCalls++;
    return auth?.call() ?? Future.value(false);
  }

  @override
  Future<bool> isBiometricEnabled() async => enabled;
  @override
  Future<void> setBiometricEnabled(bool value) async {
    writes++;
    if (failWrite) throw StateError('Simulated storage failure');
    enabled = value;
  }
}

class ScanApi extends Mock implements ApiClient {
  int posts = 0;
  bool fail = false;
  Future<void> Function()? gate;
  @override
  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    bool showProcessing = true,
  }) async {
    posts++;
    await gate?.call();
    if (fail) throw StateError('Simulated report failure');
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      data: <String, dynamic>{'status': 'ok'} as T,
      statusCode: 200,
    );
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  Future<GoRouter> pump(
    WidgetTester t,
    bool face,
    ScanService service,
    ScanApi api, {
    Size size = const Size(390, 844),
    double scale = 1,
    double side = 0,
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    t.view.padding = FakeViewPadding(
      top: 47,
      bottom: 34,
      left: side,
      right: side,
    );
    addTearDown(t.view.reset);
    final bytes = File('assets/fonts/Geist-Variable.ttf').readAsBytesSync();
    await (FontLoader(
      'Geist',
    )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    mockImageAssets(t);
    final router = GoRouter(
      initialLocation: face
          ? AppRoutes.faceRecognition
          : AppRoutes.fingerprintScan,
      routes: [
        GoRoute(
          path: AppRoutes.faceRecognition,
          builder: (_, _) => FaceRecognitionScreen(
            biometricService: service,
            apiClient: api,
            enrollment: testEnrollment(service, api),
          ),
        ),
        GoRoute(
          path: AppRoutes.fingerprintScan,
          builder: (_, _) => FingerprintScanScreen(
            biometricService: service,
            apiClient: api,
            enrollment: testEnrollment(service, api),
          ),
        ),
        GoRoute(
          path: AppRoutes.biometrics,
          builder: (_, _) => const Scaffold(body: Text('SETUP')),
        ),
        GoRoute(
          path: AppRoutes.home,
          builder: (_, _) => const Scaffold(body: Text('HOME')),
        ),
        GoRoute(
          path: '/cover',
          builder: (_, _) => const Scaffold(body: Text('COVER')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await t.pumpWidget(
      MaterialApp.router(
        theme: BondeTheme.dark(),
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
      ),
    );
    await t.pump();
    return router;
  }

  Future<void> finishAnimation(WidgetTester t) async {
    await t.pump(const Duration(seconds: 3));
    await t.pump();
  }

  Future<void> resume(WidgetTester t) async {
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
  }

  for (final face in [true, false]) {
    final name = face ? 'face' : 'fingerprint';
    testWidgets('$name animation never grants success or enables enrollment', (
      t,
    ) async {
      final s = ScanService();
      final a = ScanApi();
      final reply = Completer<bool>();
      s.auth = () => reply.future;
      await pump(t, face, s, a);
      await finishAnimation(t);
      expect(s.authCalls, 1);
      expect(s.enabled, isFalse);
      expect(a.posts, 0);
      expect(find.text('Biometrics Enabled'), findsNothing);
      final painter =
          t
                  .widget<CustomPaint>(
                    find.descendant(
                      of: find.byKey(const ValueKey('biometric-scan-ring')),
                      matching: find.byType(CustomPaint),
                    ),
                  )
                  .painter
              as CircularProgressArcPainter;
      expect(painter.progress, lessThan(1));
      await t.pumpWidget(const SizedBox());
      reply.complete(true);
      await t.pump();
      expect(a.posts, 0);
      expect(s.writes, 0);
    });
    testWidgets('$name Back during capability check prevents a prompt', (
      t,
    ) async {
      final s = ScanService();
      final a = ScanApi();
      final reply = Completer<bool>();
      s.available = () => reply.future;
      await pump(t, face, s, a);
      await t.tap(find.byTooltip('Back'));
      await t.pumpAndSettle();
      expect(find.text('SETUP'), findsOneWidget);
      expect(s.checks, 1);
      expect(s.authCalls, 0);
      reply.complete(true);
      await t.pump();
      expect(a.posts, 0);
    });
    testWidgets(
      '$name late availability reply after system Back cannot prompt',
      (t) async {
        final s = ScanService();
        final a = ScanApi();
        final reply = Completer<bool>();
        s.available = () => reply.future;
        await pump(t, face, s, a);
        await finishAnimation(t);
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
        reply.complete(true);
        await t.pump();
        expect(find.text('SETUP'), findsOneWidget);
        expect(s.authCalls, 0);
        expect(a.posts, 0);
        expect(s.writes, 0);
      },
    );
    testWidgets('$name background during a check requires explicit retry', (
      t,
    ) async {
      final s = ScanService();
      final a = ScanApi();
      final reply = Completer<bool>();
      s.available = () => reply.future;
      await pump(t, face, s, a);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      reply.complete(true);
      await t.pump(const Duration(seconds: 10));
      expect(s.authCalls, 0);
      await resume(t);
      await t.pumpAndSettle();
      expect(s.authCalls, 0);
      final retry = find.widgetWithText(TextButton, 'Try Again');
      await t.ensureVisible(retry);
      await t.tap(retry);
      await t.pumpAndSettle();
      expect(s.authCalls, 1);
      expect(a.posts, 0);
    });
    testWidgets(
      '$name availability cannot open a prompt behind another route',
      (t) async {
        final s = ScanService();
        final a = ScanApi();
        final reply = Completer<bool>();
        s.available = () => reply.future;
        final router = await pump(t, face, s, a);
        await finishAnimation(t);
        unawaited(router.push('/cover'));
        await t.pumpAndSettle();
        reply.complete(true);
        await t.pump();
        expect(s.authCalls, 0);
        expect(find.text('COVER'), findsOneWidget);
        router.pop();
        await t.pumpAndSettle();
        expect(s.authCalls, 0);
        final retry = find.widgetWithText(TextButton, 'Try Again');
        await t.ensureVisible(retry);
        await t.tap(retry);
        await t.pumpAndSettle();
        expect(s.authCalls, 1);
        expect(a.posts, 0);
      },
    );
    testWidgets(
      '$name a completed OS reply waits for foreground before persistence',
      (t) async {
        final s = ScanService();
        final a = ScanApi();
        final reply = Completer<bool>();
        s.auth = () => reply.future;
        await pump(t, face, s, a);
        await finishAnimation(t);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        reply.complete(true);
        await t.pump();
        expect(a.posts, 0);
        expect(s.writes, 0);
        await resume(t);
        await t.pumpAndSettle();
        expect(a.posts, 1);
        expect(s.enabled, isTrue);
        expect(find.text('Biometrics Enabled'), findsOneWidget);
      },
    );
    testWidgets(
      '$name an in-flight commit settles in background but shows no result until resume',
      (t) async {
        final service = ScanService()..auth = () => Future.value(true);
        final api = ScanApi();
        final reply = Completer<void>();
        api.gate = () => reply.future;
        await pump(t, face, service, api);
        await finishAnimation(t);
        expect(api.posts, 1);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        reply.complete();
        await t.pump();
        expect(service.enabled, isTrue);
        expect(find.text('Biometrics Enabled'), findsNothing);
        expect(find.text('HOME'), findsNothing);
        await resume(t);
        await t.pumpAndSettle();
        expect(find.text('Biometrics Enabled'), findsOneWidget);
      },
    );
    testWidgets('$name late successful OS reply after exit cannot enroll', (
      t,
    ) async {
      final s = ScanService();
      final a = ScanApi();
      final reply = Completer<bool>();
      s.auth = () => reply.future;
      await pump(t, face, s, a);
      await finishAnimation(t);
      await t.tap(find.byTooltip('Back'));
      await t.pumpAndSettle();
      reply.complete(true);
      await t.pumpAndSettle();
      expect(find.text('SETUP'), findsOneWidget);
      expect(a.posts, 0);
      expect(s.writes, 0);
    });
    testWidgets(
      '$name saving blocks Back until the server/local commit settles',
      (t) async {
        final s = ScanService()..auth = () => Future.value(true);
        final a = ScanApi();
        final reply = Completer<void>();
        a.gate = () => reply.future;
        await pump(t, face, s, a);
        await finishAnimation(t);
        expect(a.posts, 1);
        expect(s.writes, 0);
        expect(
          t
              .widget<IconButton>(
                find.widgetWithIcon(IconButton, Icons.arrow_back_ios_new),
              )
              .onPressed,
          isNull,
        );
        await t.binding.handlePopRoute();
        await t.pump();
        expect(find.text('SETUP'), findsNothing);
        reply.complete();
        await t.pumpAndSettle();
        expect(s.enabled, isTrue);
        expect(find.text('Biometrics Enabled'), findsOneWidget);
      },
    );
    testWidgets(
      '$name durable commit completes after route disposal without presenting stale success',
      (t) async {
        final s = ScanService()..auth = () => Future.value(true);
        final a = ScanApi();
        final reply = Completer<void>();
        a.gate = () => reply.future;
        final router = await pump(t, face, s, a);
        await finishAnimation(t);
        router.go(AppRoutes.home);
        await t.pumpAndSettle();
        reply.complete();
        await t.pumpAndSettle();
        expect(s.writes, 1);
        expect(s.enabled, isTrue);
        expect(find.text('HOME'), findsOneWidget);
      },
    );
    testWidgets('$name report failure does not enable or navigate home', (
      t,
    ) async {
      final s = ScanService()..auth = () => Future.value(true);
      final a = ScanApi()..fail = true;
      await pump(t, face, s, a);
      await finishAnimation(t);
      await t.pumpAndSettle();
      expect(s.writes, 0);
      expect(find.text('Could Not Finish Setup'), findsOneWidget);
      expect(find.text('HOME'), findsNothing);
    });
    testWidgets(
      '$name local storage failure remains a failed enrollment with no Home handoff',
      (t) async {
        final s = ScanService()..auth = () => Future.value(true);
        s.failWrite = true;
        final a = ScanApi();
        await pump(t, face, s, a);
        await finishAnimation(t);
        await t.pumpAndSettle();
        expect(a.posts, 1);
        expect(s.enabled, isFalse);
        expect(find.text('Could Not Finish Setup'), findsOneWidget);
        expect(find.text('HOME'), findsNothing);
      },
    );
    testWidgets(
      '$name accessible Retry after dismissal starts exactly one new attempt',
      (t) async {
        final s = ScanService();
        final a = ScanApi();
        await pump(t, face, s, a);
        await finishAnimation(t);
        await t.pumpAndSettle();
        expect(s.authCalls, 1);
        await t.tap(find.byKey(const ValueKey('biometric-sheet-close')));
        await t.pumpAndSettle();
        final retry = find.widgetWithText(TextButton, 'Retry');
        await t.ensureVisible(retry);
        final callback = t.widget<TextButton>(retry).onPressed!;
        callback();
        callback();
        await t.pump();
        await finishAnimation(t);
        await t.pumpAndSettle();
        expect(s.authCalls, 2);
        expect(a.posts, 0);
      },
    );
    for (final success in [true, false]) {
      testWidgets(
        '$name result primary and mixed Back settle once success=$success',
        (t) async {
          final service = ScanService()..auth = () => Future.value(success);
          final api = ScanApi();
          await pump(t, face, service, api);
          await finishAnimation(t);
          await t.pumpAndSettle();
          final action = t
              .widget<FilledButton>(
                find.byKey(const ValueKey('biometric-result-primary')),
              )
              .onPressed!;
          final close = t
              .widget<IconButton>(
                find.byKey(const ValueKey('biometric-sheet-close')),
              )
              .onPressed!;
          action();
          action();
          close();
          await t.binding.handlePopRoute();
          await t.pumpAndSettle();
          expect(find.text('SETUP'), findsNothing);
          if (success) {
            expect(find.text('HOME'), findsOneWidget);
            expect(service.authCalls, 1);
            expect(api.posts, 1);
          } else {
            expect(find.text('Verification Not Completed'), findsOneWidget);
            expect(service.authCalls, 2);
            expect(api.posts, 0);
          }
        },
      );
      testWidgets(
        '$name result close wins and mixed Back preserves scan success=$success',
        (t) async {
          final service = ScanService()..auth = () => Future.value(success);
          final api = ScanApi();
          await pump(t, face, service, api);
          await finishAnimation(t);
          await t.pumpAndSettle();
          final action = t
              .widget<FilledButton>(
                find.byKey(const ValueKey('biometric-result-primary')),
              )
              .onPressed!;
          final close = t
              .widget<IconButton>(
                find.byKey(const ValueKey('biometric-sheet-close')),
              )
              .onPressed!;
          close();
          action();
          await t.binding.handlePopRoute();
          await t.pumpAndSettle();
          expect(find.text('SETUP'), findsNothing);
          expect(service.authCalls, 1);
          if (success) {
            expect(find.text('HOME'), findsOneWidget);
          } else {
            expect(find.widgetWithText(TextButton, 'Retry'), findsOneWidget);
            expect(find.text('HOME'), findsNothing);
            expect(api.posts, 0);
          }
        },
      );
      testWidgets(
        '$name result dismissal waits for foreground success=$success',
        (t) async {
          final service = ScanService()..auth = () => Future.value(success);
          final api = ScanApi();
          await pump(t, face, service, api);
          await finishAnimation(t);
          await t.pumpAndSettle();
          t
              .widget<FilledButton>(
                find.byKey(const ValueKey('biometric-result-primary')),
              )
              .onPressed!();
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
          await t.pumpAndSettle();
          expect(find.text('HOME'), findsNothing);
          expect(service.authCalls, 1);
          await resume(t);
          await t.pumpAndSettle();
          if (success) {
            expect(find.text('HOME'), findsOneWidget);
            expect(service.authCalls, 1);
          } else {
            expect(find.text('Verification Not Completed'), findsNothing);
            expect(service.authCalls, 1);
            final retry = find.widgetWithText(TextButton, 'Retry');
            await t.ensureVisible(retry);
            await t.tap(retry);
            await t.pumpAndSettle();
            expect(service.authCalls, 2);
          }
        },
      );
    }
    for (final config in [
      (const Size(320, 568), 2.0, 0.0),
      (const Size(844, 390), 2.0, 44.0),
      (const Size(600, 960), 1.5, 0.0),
    ]) {
      testWidgets(
        '$name instructions and Back remain reachable ${config.$1} text${config.$2}',
        (t) async {
          final s = ScanService();
          final a = ScanApi();
          final reply = Completer<bool>();
          s.available = () => reply.future;
          await pump(
            t,
            face,
            s,
            a,
            size: config.$1,
            scale: config.$2,
            side: config.$3,
          );
          await finishAnimation(t);
          await t.ensureVisible(find.text('Checking device\navailability…'));
          await t.pump();
          expect(t.takeException(), isNull);
          final viewport = find.byKey(
            ValueKey('biometric-scan-$name-viewport'),
          );
          final rect = t.getRect(viewport);
          expect(rect.left, greaterThanOrEqualTo(config.$3 + 16));
          expect(
            rect.right,
            lessThanOrEqualTo(config.$1.width - config.$3 - 16),
          );
          await t.ensureVisible(find.byTooltip('Back'));
          await t.tap(find.byTooltip('Back'));
          await t.pumpAndSettle();
          expect(find.text('SETUP'), findsOneWidget);
          reply.complete(true);
          await t.pump();
          expect(s.authCalls, 0);
        },
      );
    }
    testWidgets('$name reference viewport, ring and text dimensions', (
      t,
    ) async {
      final s = ScanService();
      final a = ScanApi();
      await pump(t, face, s, a);
      await t.pump(const Duration(milliseconds: 400));
      expect(
        t.getSize(find.byKey(ValueKey('biometric-scan-$name-viewport'))),
        face ? const Size(280, 280) : const Size(180, 180),
      );
      expect(
        t.getSize(find.byKey(const ValueKey('biometric-scan-ring'))),
        face ? const Size(200, 200) : const Size(180, 180),
      );
      if (!face) {
        expect(
          t.getSize(find.byKey(const ValueKey('biometric-fingerprint-inner'))),
          const Size(160, 160),
        );
      }
      expect(
        t
            .widget<Text>(
              find.text(face ? 'Face Recognition' : 'Fingerprint Scan'),
            )
            .style!
            .fontSize,
        18,
      );
      await t.pumpWidget(const SizedBox());
    });
  }
}
