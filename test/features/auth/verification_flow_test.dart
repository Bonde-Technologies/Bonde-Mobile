import 'dart:async';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/features/auth/data/auth_bloc.dart';
import 'package:bonde/features/auth/presentation/phone_otp_screen.dart';
import 'package:bonde/features/auth/presentation/phone_verification_screen.dart';
import 'package:bonde/features/auth/presentation/verify_email_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class MockVerificationAuth extends Mock implements AuthBloc {}

void main() {
  late MockVerificationAuth bloc;
  late StreamController<AuthState> states;
  late List<AuthEvent> events;
  late GoRouter router;
  setUp(() {
    bloc = MockVerificationAuth();
    states = StreamController<AuthState>.broadcast();
    events = [];
    when(() => bloc.state).thenReturn(const AuthInitial());
    when(() => bloc.stream).thenAnswer((_) => states.stream);
    when(() => bloc.hasActiveSession).thenReturn(false);
    registerFallbackValue(
      const AuthResendVerificationOtp(email: 'audit@example.com'),
    );
    when(() => bloc.add(any())).thenAnswer((call) {
      events.add(call.positionalArguments.first as AuthEvent);
    });
    if (!getIt.isRegistered<UiFeedbackService>()) {
      getIt.registerSingleton<UiFeedbackService>(UiFeedbackService());
    }
  });
  tearDown(() async {
    router.dispose();
    await states.close();
    AppGlobals.pendingAutoLogin = null;
  });
  Future<void> pump(
    WidgetTester t, {
    String page = 'email',
    String? token = 'offline-ticket',
    String email = 'audit@example.com',
    String phone = '+2348123456789',
    Size size = const Size(390, 844),
    double scale = 1,
    double keyboard = 0,
    DateTime Function()? clock,
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = size;
    t.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    t.view.viewInsets = FakeViewPadding(bottom: keyboard);
    addTearDown(t.view.reset);
    final font = FontLoader('Geist')
      ..addFont(rootBundle.load('assets/fonts/Geist-Variable.ttf'));
    await font.load();
    router = GoRouter(
      initialLocation: page == 'email'
          ? '${AppRoutes.verifyEmail}?email=${Uri.encodeQueryComponent(email)}'
          : page == 'phone'
          ? AppRoutes.phoneVerification
          : '${AppRoutes.phoneOtp}?phone=${Uri.encodeQueryComponent(phone)}',
      routes: [
        GoRoute(
          path: AppRoutes.verifyEmail,
          builder: (_, s) => VerifyEmailScreen(
            bloc: bloc,
            email: s.uri.queryParameters['email'] ?? '',
            registrationToken: token,
            clock: clock ?? t.binding.clock.now,
          ),
        ),
        GoRoute(
          path: AppRoutes.phoneVerification,
          builder: (_, s) => PhoneVerificationScreen(
            bloc: bloc,
            initialPhone: s.uri.queryParameters['phone'],
          ),
        ),
        GoRoute(
          path: AppRoutes.phoneOtp,
          builder: (_, s) => PhoneOtpScreen(
            bloc: bloc,
            phone: s.uri.queryParameters['phone'] ?? '',
            clock: clock ?? t.binding.clock.now,
          ),
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (_, _) => const Scaffold(body: Text('LOGIN DESTINATION')),
        ),
        GoRoute(
          path: AppRoutes.home,
          builder: (_, _) => const Scaffold(body: Text('HOME DESTINATION')),
        ),
      ],
    );
    await t.pumpWidget(
      MaterialApp.router(
        theme: BondeTheme.dark(),
        scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> emit(WidgetTester t, AuthState state) async {
    states.add(state);
    await t.pump();
    await t.pumpAndSettle();
  }

  FilledButton verify(WidgetTester t) =>
      t.widget<FilledButton>(find.widgetWithText(FilledButton, 'Verify'));
  Future<void> fillCode(WidgetTester t, String digits) async {
    await t.enterText(find.byType(TextField).first, digits);
    t.testTextInput.hide();
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pumpAndSettle();
  }

  testWidgets(
    'phone Skip stays inside the landscape notch safe area at200% text',
    (t) async {
      await pump(t, page: 'phone', size: const Size(844, 390), scale: 2);
      t.view.padding = const FakeViewPadding(left: 44, right: 44, bottom: 21);
      await t.pumpAndSettle();
      final rect = t.getRect(find.widgetWithText(TextButton, 'Skip'));
      expect(rect.right, lessThanOrEqualTo(784));
      expect(rect.left, greaterThanOrEqualTo(44));
      expect(rect.height, greaterThanOrEqualTo(44));
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'pending initial email-code request can be cancelled without retaining credentials',
    (t) async {
      AppGlobals.pendingAutoLogin = (
        email: 'audit@example.com',
        password: 'synthetic-password',
      );
      await pump(t, token: null);
      expect(events, hasLength(1));
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('LOGIN DESTINATION'), findsOneWidget);
      expect(AppGlobals.pendingAutoLogin, isNull);
    },
  );

  testWidgets(
    'missing token requests once, never enables Verify, and can immediately retry preparation failure',
    (t) async {
      await pump(t, token: null);
      expect(events, hasLength(1));
      expect(events.single, isA<AuthResendVerificationOtp>());
      expect(verify(t).onPressed, isNull);
      await emit(
        t,
        const AuthFailure(
          'Could not prepare email verification. Please request a new code.',
        ),
      );
      t.widget<TextField>(find.byType(TextField).first).onChanged!('8201');
      await t.pump();
      expect(verify(t).onPressed, isNull);
      expect(
        t
            .widgetList<TextField>(find.byType(TextField))
            .every((x) => x.enabled == false),
        isTrue,
      );
      final send = t
          .widget<TextButton>(find.widgetWithText(TextButton, 'Send code'))
          .onPressed!;
      send();
      send();
      await t.pump();
      expect(events, hasLength(2));
      await emit(
        t,
        const AuthNeedsVerification(
          email: 'audit@example.com',
          registrationToken: 'fresh-ticket',
        ),
      );
      expect(
        t
            .widgetList<TextField>(find.byType(TextField))
            .every((x) => x.controller!.text.isEmpty),
        isTrue,
      );
      await fillCode(t, '8201');
      expect(verify(t).onPressed, isNotNull);
      verify(t).onPressed!();
      await t.pump();
      expect((events.last as AuthVerifyEmailRequested).token, 'fresh-ticket');
    },
  );
  for (final page in ['email', 'sms']) {
    testWidgets(
      '$page paste/autofill replaces complete code and repeated Done submits once',
      (t) async {
        await pump(t, page: page);
        final digits = page == 'email' ? '8201' : '820156';
        await fillCode(t, digits);
        expect(
          t
              .widgetList<TextField>(find.byType(TextField))
              .map((x) => x.controller!.text)
              .join(),
          digits,
        );
        final replacement = page == 'email' ? '1234' : '123456';
        await t.enterText(find.byType(TextField).at(2), replacement);
        await t.pump();
        expect(
          t
              .widgetList<TextField>(find.byType(TextField))
              .map((x) => x.controller!.text)
              .join(),
          replacement,
        );
        final done = t
            .widget<TextField>(find.byType(TextField).last)
            .onSubmitted!;
        done('');
        done('');
        await t.pump();
        expect(events, hasLength(1));
        expect(
          t
              .widgetList<TextField>(find.byType(TextField))
              .every((x) => x.enabled == false),
          isTrue,
        );
        if (page == 'email') {
          expect((events.single as AuthVerifyEmailRequested).otp, replacement);
        } else {
          expect(
            (events.single as AuthVerifyPhoneOtpRequested).otp,
            replacement,
          );
        }
      },
    );
    testWidgets(
      '$page partial code stays disabled and paste filtering/focus-back remain usable',
      (t) async {
        await pump(t, page: page);
        await fillCode(t, page == 'email' ? '820' : '82015');
        expect(verify(t).onPressed, isNull);
        await t.enterText(find.byType(TextField).last, '1');
        await t.pump();
        await t.enterText(find.byType(TextField).last, '');
        await t.pump();
        expect(
          t
              .widget<TextField>(
                find.byType(TextField).at(page == 'email' ? 2 : 4),
              )
              .focusNode!
              .hasFocus,
          isTrue,
        );
        await fillCode(t, page == 'email' ? '82 01' : '82-01 56');
        expect(verify(t).onPressed, isNotNull);
      },
    );
    testWidgets(
      '$page resend blocks verify and repeats, retries failure, and clears code only after confirmed success',
      (t) async {
        await pump(t, page: page);
        await fillCode(t, page == 'email' ? '8201' : '820156');
        await t.pump(const Duration(seconds: 60));
        await t.pump();
        final resend = t
            .widget<TextButton>(find.widgetWithText(TextButton, 'Resend code'))
            .onPressed!;
        resend();
        resend();
        await t.pump();
        expect(events, hasLength(1));
        expect(verify(t).onPressed, isNull);
        await emit(t, const AuthFailure('Send failed'));
        expect(find.text('Send failed'), findsOneWidget);
        await t.ensureVisible(
          find.text(page == 'email' ? 'Send code' : 'Resend code'),
        );
        await t.tap(find.text(page == 'email' ? 'Send code' : 'Resend code'));
        await t.pump();
        expect(events, hasLength(2));
        await emit(
          t,
          page == 'email'
              ? const AuthNeedsVerification(
                  email: 'audit@example.com',
                  registrationToken: 'replacement-ticket',
                )
              : const AuthPhoneCodeSent(phone: '+2348123456789'),
        );
        expect(
          t
              .widgetList<TextField>(find.byType(TextField))
              .every((x) => x.controller!.text.isEmpty),
          isTrue,
        );
        expect(verify(t).onPressed, isNull);
        expect(
          find.textContaining('Resend code in 0:59', findRichText: true),
          findsOneWidget,
        );
      },
    );
    testWidgets('$page resend deadline accounts for elapsed background time', (
      t,
    ) async {
      var now = DateTime(2026);
      await pump(t, page: page, clock: () => now);
      for (final s in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        t.binding.handleAppLifecycleStateChanged(s);
      }
      now = now.add(const Duration(seconds: 75));
      for (final s in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        t.binding.handleAppLifecycleStateChanged(s);
      }
      await t.pump();
      expect(
        t
            .widget<TextButton>(find.widgetWithText(TextButton, 'Resend code'))
            .onPressed,
        isNotNull,
      );
    });
  }
  testWidgets(
    'formatted international phone normalizes its payload and stays locked while sending',
    (t) async {
      await pump(t, page: 'phone');
      await t.enterText(find.byType(TextField), '+234 (812) 345-6789');
      await t.pump();
      final done = t.widget<TextField>(find.byType(TextField)).onSubmitted!;
      done('');
      done('');
      await t.pump();
      expect(events, hasLength(1));
      expect(
        (events.single as AuthUpdatePhoneRequested).phone,
        '+2348123456789',
      );
      expect(t.widget<TextField>(find.byType(TextField)).enabled, isFalse);
      expect(
        t.widget<TextButton>(find.widgetWithText(TextButton, 'Skip')).onPressed,
        isNull,
      );
      await emit(t, const AuthFailure('SMS could not be sent'));
      expect(find.text('SMS could not be sent'), findsOneWidget);
      expect(t.widget<TextField>(find.byType(TextField)).enabled, isTrue);
    },
  );
  testWidgets('invalid phone never submits and Skip/Back leave it unverified', (
    t,
  ) async {
    await pump(t, page: 'phone');
    await t.enterText(find.byType(TextField), '08123456789');
    t.widget<TextField>(find.byType(TextField)).onSubmitted!('');
    await t.pump();
    expect(events, isEmpty);
    expect(
      find.textContaining('Enter a valid international phone number'),
      findsOneWidget,
    );
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('HOME DESTINATION'), findsOneWidget);
    expect(events, isEmpty);
  });
  testWidgets(
    'phone OTP system Back returns to entry and preserves the actual recipient',
    (t) async {
      await pump(t, page: 'sms');
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(
        t.widget<TextField>(find.byType(TextField)).controller!.text,
        '+2348123456789',
      );
      expect(events, isEmpty);
    },
  );
  testWidgets(
    'email Back clears only in-memory pending login and returns Login',
    (t) async {
      await pump(t);
      AppGlobals.pendingAutoLogin = (
        email: 'audit@example.com',
        password: 'synthetic-password',
      );
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('LOGIN DESTINATION'), findsOneWidget);
      expect(AppGlobals.pendingAutoLogin, isNull);
      expect(events, isEmpty);
    },
  );
  testWidgets(
    'authenticated email exit signs out rather than bypassing its verification gate',
    (t) async {
      when(() => bloc.hasActiveSession).thenReturn(true);
      await pump(t);
      await t.tap(find.text('Sign out'));
      await t.pump();
      expect(events.single, isA<AuthLogoutRequested>());
      await emit(t, const AuthLoggedOut());
      expect(find.text('LOGIN DESTINATION'), findsOneWidget);
    },
  );
  testWidgets(
    'failed auto-login returns Login instead of reusing a consumed verification code',
    (t) async {
      await pump(t);
      AppGlobals.pendingAutoLogin = (
        email: 'AUDIT@example.com',
        password: 'synthetic-password',
      );
      await fillCode(t, '8201');
      verify(t).onPressed!();
      await t.pump();
      states.add(const AuthEmailVerified(email: 'audit@example.com'));
      await t.pump();
      await t.pump();
      expect(events.whereType<AuthLoginRequested>(), hasLength(1));
      expect(AppGlobals.pendingAutoLogin, isNull);
      await emit(t, const AuthFailure('Sign in again'));
      expect(find.text('LOGIN DESTINATION'), findsOneWidget);
      expect(find.text('Sign in again'), findsOneWidget);
    },
  );
  for (final cancel in [false, true]) {
    testWidgets(
      'auto-login MFA ${cancel ? 'cancel returns Login' : 'retains challenge and verifies before phone handoff'}',
      (t) async {
        await pump(t);
        AppGlobals.pendingAutoLogin = (
          email: 'audit@example.com',
          password: 'synthetic-password',
        );
        await fillCode(t, '8201');
        verify(t).onPressed!();
        await t.pump();
        states.add(const AuthEmailVerified(email: 'audit@example.com'));
        await t.pump();
        await t.pump();
        states.add(
          AuthTwoFactorRequired(
            email: 'audit@example.com',
            challengeId: 'synthetic-challenge',
            expiresAt: DateTime.now().add(const Duration(minutes: 5)),
          ),
        );
        await t.pump();
        await t.pump(const Duration(milliseconds: 300));
        expect(find.text('Two-factor authentication'), findsOneWidget);
        if (cancel) {
          await t.tap(find.text('Cancel'));
          await t.pumpAndSettle();
          expect(find.text('LOGIN DESTINATION'), findsOneWidget);
          expect(events.whereType<AuthMfaLoginRequested>(), isEmpty);
        } else {
          await t.enterText(find.byType(TextField).last, '123456');
          await t.tap(find.widgetWithText(BondeButton, 'Verify'));
          await t.pump();
          await t.pump(const Duration(milliseconds: 300));
          expect(
            events
                .whereType<AuthMfaLoginRequested>()
                .single
                .challenge
                .challengeId,
            'synthetic-challenge',
          );
          await emit(t, const AuthSuccess());
          expect(find.byType(PhoneVerificationScreen), findsOneWidget);
        }
        expect(AppGlobals.pendingAutoLogin, isNull);
      },
    );
  }
  for (final page in ['email', 'sms']) {
    testWidgets('$page malformed recipient link cannot send or verify', (
      t,
    ) async {
      await pump(
        t,
        page: page,
        email: '${'a' * 245}@example.com',
        phone: '08123456789',
        token: null,
      );
      expect(events, isEmpty);
      expect(verify(t).onPressed, isNull);
      expect(
        t
            .widgetList<TextField>(find.byType(TextField))
            .every((x) => x.enabled == false),
        isTrue,
      );
    });
  }
  for (final page in ['email', 'sms']) {
    testWidgets(
      '$page reference geometry has54px artwork and square OTP cells',
      (t) async {
        await pump(t, page: page);
        final icon = find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName.contains('verification/'),
        );
        expect(t.getSize(icon), const Size(54, 54));
        expect(t.getRect(icon).top, 144);
        final box = t.getRect(
          find.byKey(const ValueKey('verification-otp-box-0')),
        );
        expect(box.height, closeTo(box.width, .01));
        expect(
          t.getSize(find.widgetWithText(FilledButton, 'Verify')).height,
          56,
        );
        if (page == 'email') {
          expect(box.size, const Size(64, 64));
        } else {
          expect(box.width, closeTo(52.933, 0.01));
        }
      },
    );
  }
  for (final page in ['email', 'phone', 'sms']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        '$page small phone text$scale keyboard and long recipient remain scrollable',
        (t) async {
          await pump(
            t,
            page: page,
            size: const Size(320, 568),
            scale: scale,
            keyboard: 280,
            email:
                'a.very.long.address.for.testing.wrapping+verification@example.com',
          );
          await t.ensureVisible(find.byType(TextField).last);
          await t.tap(find.byType(TextField).last);
          await t.enterText(
            find.byType(TextField).last,
            page == 'phone' ? '+2348123456789' : '1',
          );
          await t.pump();
          expect(t.takeException(), isNull);
          t.testTextInput.hide();
          FocusManager.instance.primaryFocus?.unfocus();
          await t.pumpAndSettle();
          final action = find.widgetWithText(
            FilledButton,
            page == 'phone' ? 'Send Code' : 'Verify',
          );
          await t.ensureVisible(action);
          await t.pumpAndSettle();
          expect(t.getRect(action).bottom, lessThanOrEqualTo(288));
          expect(t.takeException(), isNull);
          if (page != 'phone') {
            final link = find.text(
              page == 'email' ? 'Back to Login' : 'Change phone number',
            );
            await t.ensureVisible(link);
            await t.pumpAndSettle();
            expect(t.getRect(link).bottom, lessThanOrEqualTo(288));
          }
          expect(t.takeException(), isNull);
        },
      );
    }
  }
}
