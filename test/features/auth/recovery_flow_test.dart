import 'dart:async';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/data/auth_bloc.dart';
import 'package:bonde/features/auth/presentation/forgot_password_otp_screen.dart';
import 'package:bonde/features/auth/presentation/forgot_password_screen.dart';
import 'package:bonde/features/auth/presentation/set_new_password_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class MockRecoveryAuth extends Mock implements AuthBloc {}

void main() {
  late MockRecoveryAuth bloc;
  late StreamController<AuthState> states;
  late List<AuthEvent> events;
  late GoRouter router;
  setUp(() {
    bloc = MockRecoveryAuth();
    states = StreamController<AuthState>.broadcast();
    events = [];
    when(() => bloc.state).thenReturn(const AuthInitial());
    when(() => bloc.stream).thenAnswer((_) => states.stream);
    registerFallbackValue(
      const AuthForgotPasswordRequested(email: 'audit@example.com'),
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
    String page = 'request',
    Size size = const Size(390, 844),
    double scale = 1,
    double keyboard = 0,
    String email = 'audit@example.com',
    String token = 'offline-ticket',
    DateTime Function()? clock,
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    t.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    t.view.viewInsets = FakeViewPadding(bottom: keyboard);
    addTearDown(t.view.reset);
    final font = FontLoader('Geist')
      ..addFont(rootBundle.load('assets/fonts/Geist-Variable.ttf'));
    await font.load();
    router = GoRouter(
      initialLocation: page == 'request'
          ? AppRoutes.forgotPassword
          : page == 'code'
          ? '${AppRoutes.verifyResetOtp}/${Uri.encodeComponent(email)}'
          : '${AppRoutes.resetPassword}/${Uri.encodeComponent(token.isEmpty ? 'placeholder' : token)}',
      routes: [
        GoRoute(
          path: AppRoutes.login,
          builder: (_, _) => const Scaffold(body: Text('LOGIN DESTINATION')),
        ),
        GoRoute(
          path: AppRoutes.forgotPassword,
          builder: (_, s) => ForgotPasswordScreen(
            bloc: bloc,
            initialEmail: s.uri.queryParameters['email'],
          ),
        ),
        GoRoute(
          path: '${AppRoutes.verifyResetOtp}/:email',
          builder: (_, s) => ForgotPasswordOtpScreen(
            bloc: bloc,
            email: s.pathParameters['email']!,
            clock: clock ?? t.binding.clock.now,
          ),
        ),
        GoRoute(
          path: '${AppRoutes.resetPassword}/:resetToken',
          builder: (_, s) => SetNewPasswordScreen(
            bloc: bloc,
            resetToken: token.isEmpty ? '' : s.pathParameters['resetToken']!,
          ),
        ),
      ],
    );
    await t.pumpWidget(
      MaterialApp.router(
        debugShowCheckedModeBanner: false,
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

  FilledButton button(WidgetTester t, String label) =>
      t.widget<FilledButton>(find.widgetWithText(FilledButton, label));
  Future<void> fillPasswords(
    WidgetTester t, {
    String password = 'Password!123',
    String? confirm,
  }) async {
    await t.enterText(find.byType(TextField).first, password);
    await t.enterText(find.byType(TextField).last, confirm ?? password);
    t.testTextInput.hide();
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pumpAndSettle();
  }

  testWidgets(
    'oversized recipient link disables verification and resend without API requests',
    (t) async {
      await pump(t, page: 'code', email: '${'a' * 245}@example.com');
      expect(
        t
            .widgetList<TextField>(find.byType(TextField))
            .every((field) => field.enabled == false),
        isTrue,
      );
      await t.pump(const Duration(seconds: 60));
      await t.pump();
      expect(button(t, 'Verify').onPressed, isNull);
      expect(
        t
            .widget<TextButton>(find.widgetWithText(TextButton, 'Resend code'))
            .onPressed,
        isNull,
      );
      expect(
        find.text('Enter a valid email to request a code.'),
        findsOneWidget,
      );
      expect(events, isEmpty);
    },
  );

  testWidgets(
    'reference OTP boxes paint at64px with12px gaps and a56px Verify action',
    (t) async {
      await pump(t, page: 'code');
      final first = t.getRect(find.byKey(const ValueKey('recovery-otp-box-0')));
      final second = t.getRect(
        find.byKey(const ValueKey('recovery-otp-box-1')),
      );
      expect(first.size, const Size(64, 64));
      expect(second.left - first.right, 12);
      expect(first.left, 49);
      expect(t.getSize(find.widgetWithText(FilledButton, 'Verify')).height, 56);
      expect(first.top, closeTo(353, 1));
    },
  );

  testWidgets(
    'request validates email, blocks duplicate Done, locks input, and retries failure',
    (t) async {
      await pump(t);
      await t.enterText(find.byType(TextField), '${'a' * 245}@example.com');
      t.widget<TextField>(find.byType(TextField)).onSubmitted!('');
      await t.pump();
      expect(events, isEmpty);
      expect(find.text('Email must be at most 254 characters'), findsOneWidget);
      await t.enterText(find.byType(TextField), '08012345678');
      t.widget<TextField>(find.byType(TextField)).onSubmitted!('');
      await t.pump();
      expect(events, isEmpty);
      expect(find.text('Enter a valid email'), findsOneWidget);
      await t.enterText(find.byType(TextField), ' audit@example.com ');
      final done = t.widget<TextField>(find.byType(TextField)).onSubmitted!;
      done('');
      done('');
      await t.pump();
      expect(events, hasLength(1));
      expect(
        (events.single as AuthForgotPasswordRequested).email,
        'audit@example.com',
      );
      expect(t.widget<TextField>(find.byType(TextField)).enabled, isFalse);
      await emit(t, const AuthFailure('Request failed'));
      expect(button(t, 'Send Code').onPressed, isNotNull);
      expect(find.text('Request failed'), findsOneWidget);
      t.widget<TextField>(find.byType(TextField)).onSubmitted!('');
      await t.pump();
      expect(events, hasLength(2));
      await emit(
        t,
        const AuthNeedsVerification(
          email: 'audit@example.com',
          isResetFlow: true,
        ),
      );
      expect(find.text('Enter Code'), findsOneWidget);
    },
  );
  testWidgets('full code paste and autofill from any cell replace all digits', (
    t,
  ) async {
    await pump(t, page: 'code');
    await t.enterText(find.byType(TextField).first, '82 01');
    await t.pump();
    expect(
      t
          .widgetList<TextField>(find.byType(TextField))
          .map((x) => x.controller!.text)
          .join(),
      '8201',
    );
    expect(button(t, 'Verify').onPressed, isNotNull);
    await t.enterText(find.byType(TextField).at(2), '1234');
    await t.pump();
    expect(
      t
          .widgetList<TextField>(find.byType(TextField))
          .map((x) => x.controller!.text)
          .join(),
      '1234',
    );
    t.widget<TextField>(find.byType(TextField).last).onSubmitted!('');
    t.widget<TextField>(find.byType(TextField).last).onSubmitted!('');
    await t.pump();
    expect(events, hasLength(1));
    expect((events.single as AuthVerifyResetOtpRequested).otp, '1234');
    expect(t.widget<TextField>(find.byType(TextField).first).enabled, isFalse);
  });
  testWidgets(
    'three digits stay disabled, partial paste and clear move focus correctly',
    (t) async {
      await pump(t, page: 'code');
      await t.enterText(find.byType(TextField).first, '820');
      await t.pump();
      expect(button(t, 'Verify').onPressed, isNull);
      await t.enterText(find.byType(TextField).at(2), '01');
      await t.pump();
      expect(
        t
            .widgetList<TextField>(find.byType(TextField))
            .map((x) => x.controller!.text)
            .join(),
        '8201',
      );
      await t.enterText(find.byType(TextField).at(3), '');
      await t.pump();
      expect(
        t.widget<TextField>(find.byType(TextField).at(2)).focusNode!.hasFocus,
        isTrue,
      );
      expect(button(t, 'Verify').onPressed, isNull);
    },
  );
  testWidgets(
    'resend waits, blocks verify and repeats, allows immediate failure retry, then clears stale code',
    (t) async {
      await pump(t, page: 'code');
      await t.enterText(find.byType(TextField).first, '8201');
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pumpAndSettle();
      expect(
        t
            .widget<TextButton>(
              find.widgetWithText(TextButton, 'Resend code in 0:59'),
            )
            .onPressed,
        isNull,
      );
      await t.pump(const Duration(seconds: 60));
      await t.pump();
      final resend = t
          .widget<TextButton>(find.widgetWithText(TextButton, 'Resend code'))
          .onPressed!;
      resend();
      resend();
      await t.pump();
      expect(events, hasLength(1));
      expect(events.single, isA<AuthForgotPasswordRequested>());
      expect(button(t, 'Verify').onPressed, isNull);
      await emit(t, const AuthFailure('Send failed'));
      expect(find.text('Resend code'), findsOneWidget);
      await t.tap(find.text('Resend code'));
      await t.pump();
      expect(events, hasLength(2));
      await emit(
        t,
        const AuthNeedsVerification(
          email: 'audit@example.com',
          isResetFlow: true,
        ),
      );
      expect(
        t
            .widgetList<TextField>(find.byType(TextField))
            .every((x) => x.controller!.text.isEmpty),
        isTrue,
      );
      expect(button(t, 'Verify').onPressed, isNull);
      expect(
        find.textContaining('Resend code in 0:59', findRichText: true),
        findsOneWidget,
      );
    },
  );
  testWidgets('countdown accounts for elapsed background time', (t) async {
    var now = DateTime(2026);
    await pump(t, page: 'code', clock: () => now);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      t.binding.handleAppLifecycleStateChanged(state);
    }
    now = now.add(const Duration(seconds: 75));
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      t.binding.handleAppLifecycleStateChanged(state);
    }
    await t.pump();
    expect(
      t
          .widget<TextButton>(find.widgetWithText(TextButton, 'Resend code'))
          .onPressed,
      isNotNull,
    );
  });
  testWidgets(
    'missing reset ticket stays on code screen and unlocks Verify for retry',
    (t) async {
      await pump(t, page: 'code');
      await t.enterText(find.byType(TextField).first, '8201');
      t.widget<TextField>(find.byType(TextField).last).onSubmitted!('');
      await t.pump();
      await emit(
        t,
        const AuthResetTokenReady(email: 'audit@example.com', resetToken: '  '),
      );
      expect(find.text('Enter Code'), findsOneWidget);
      expect(button(t, 'Verify').onPressed, isNotNull);
      await t.ensureVisible(find.text('Change email'));
      await t.tap(find.text('Change email'));
      await t.pumpAndSettle();
      expect(find.text('Reset Password'), findsOneWidget);
      expect(
        t.widget<TextField>(find.byType(TextField)).controller!.text,
        'audit@example.com',
      );
    },
  );
  testWidgets(
    'expired ticket has restart path and empty ticket never submits',
    (t) async {
      await pump(t, page: 'password', token: '');
      expect(button(t, 'Change Password').onPressed, isNull);
      expect(
        find.textContaining('Your reset link is unavailable'),
        findsOneWidget,
      );
      await t.ensureVisible(find.text('Request a new code'));
      await t.tap(find.text('Request a new code'));
      await t.pumpAndSettle();
      expect(find.text('Reset Password'), findsOneWidget);
      expect(events, isEmpty);
    },
  );
  testWidgets(
    'password mismatch and maximum length block submission; success returns Login',
    (t) async {
      await pump(t, page: 'password');
      await fillPasswords(t, password: '😀' * 4);
      expect(button(t, 'Change Password').onPressed, isNull);
      expect(
        find.text('Password must be at least 8 characters'),
        findsOneWidget,
      );
      await fillPasswords(t, password: 'a' * 129);
      expect(button(t, 'Change Password').onPressed, isNull);
      expect(
        find.text('Password must be at most 128 characters'),
        findsOneWidget,
      );
      await fillPasswords(t, confirm: 'Different!123');
      expect(button(t, 'Change Password').onPressed, isNull);
      expect(find.text('Passwords do not match'), findsOneWidget);
      await fillPasswords(t);
      final done = t
          .widget<TextField>(find.byType(TextField).last)
          .onSubmitted!;
      done('');
      done('');
      await t.pump();
      expect(events, hasLength(1));
      await emit(t, const AuthFailure('Reset ticket expired'));
      expect(button(t, 'Change Password').onPressed, isNotNull);
      expect(find.text('Request a new code'), findsOneWidget);
      await emit(t, const AuthSuccess());
      expect(find.text('LOGIN DESTINATION'), findsOneWidget);
    },
  );
  for (final page in ['request', 'code', 'password']) {
    testWidgets('$page system back returns to a usable recovery destination', (
      t,
    ) async {
      await pump(t, page: page);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(
        find.text(page == 'code' ? 'Reset Password' : 'LOGIN DESTINATION'),
        findsOneWidget,
      );
    });
  }
  for (final page in ['request', 'code', 'password']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        '$page small phone text $scale keyboard and long email remain scrollable',
        (t) async {
          await pump(
            t,
            page: page,
            size: const Size(320, 568),
            scale: scale,
            keyboard: 280,
            email:
                'a.very.long.address.for.testing.wrapping+mobile@example.com',
          );
          final fields = find.byType(TextField);
          await t.ensureVisible(fields.last);
          await t.tap(fields.last);
          await t.enterText(fields.last, page == 'code' ? '1' : 'short');
          await t.pump();
          expect(t.takeException(), isNull);
          t.testTextInput.hide();
          FocusManager.instance.primaryFocus?.unfocus();
          await t.pumpAndSettle();
          final action = find.widgetWithText(
            FilledButton,
            page == 'request'
                ? 'Send Code'
                : page == 'code'
                ? 'Verify'
                : 'Change Password',
          );
          await t.ensureVisible(action);
          await t.pumpAndSettle();
          expect(t.getRect(action).bottom, lessThanOrEqualTo(288));
          expect(t.takeException(), isNull);
          final footer = find.text(
            page == 'request'
                ? 'Login'
                : page == 'code'
                ? 'Change email'
                : 'Request a new code',
          );
          await t.ensureVisible(footer);
          await t.pumpAndSettle();
          expect(t.getRect(footer).bottom, lessThanOrEqualTo(288));
          expect(t.takeException(), isNull);
        },
      );
    }
  }
}
