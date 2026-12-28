import 'dart:async';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/data/auth_bloc.dart';
import 'package:bonde/features/auth/presentation/login_screen.dart';
import 'package:bonde/features/auth/presentation/sign_up_screen.dart';
import 'package:bonde/features/auth/presentation/widgets/auth_entry_widgets.dart';
import 'package:bonde/features/auth/presentation/widgets/auth_website.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuth extends Mock implements AuthBloc {}

void main() {
  late MockAuth bloc;
  late StreamController<AuthState> states;
  late List<AuthEvent> events;
  setUp(() {
    bloc = MockAuth();
    states = StreamController<AuthState>.broadcast();
    events = [];
    when(() => bloc.state).thenReturn(const AuthInitial());
    when(() => bloc.stream).thenAnswer((_) => states.stream);
    registerFallbackValue(
      const AuthLoginRequested(email: 'a@b.com', password: 'password'),
    );
    when(() => bloc.add(any())).thenAnswer((call) {
      events.add(call.positionalArguments.first as AuthEvent);
    });
    if (!getIt.isRegistered<UiFeedbackService>()) {
      getIt.registerSingleton<UiFeedbackService>(UiFeedbackService());
    }
  });
  tearDown(() async {
    await states.close();
    AppGlobals.pendingAutoLogin = null;
  });

  Future<void> pump(
    WidgetTester t, {
    bool signup = true,
    Future<bool> Function(Uri)? launch,
    Size size = const Size(390, 844),
    double scale = 1,
    double keyboard = 0,
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = size;
    t.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    t.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
    t.view.viewInsets = FakeViewPadding(bottom: keyboard);
    addTearDown(t.view.reset);
    final font = FontLoader('Geist')
      ..addFont(rootBundle.load('assets/fonts/Geist-Variable.ttf'));
    await font.load();
    await t.pumpWidget(
      MaterialApp(
        theme: BondeTheme.dark(),
        scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: signup
            ? SignUpScreen(bloc: bloc, openLegalUrl: launch)
            : LoginScreen(bloc: bloc),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> fill(WidgetTester t) async {
    await t.enterText(find.byType(TextField).at(0), ' Audit User ');
    await t.enterText(find.byType(TextField).at(1), ' audit@example.com ');
    await t.enterText(find.byType(TextField).at(2), 'Password!123 ');
    t.testTextInput.hide();
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pumpAndSettle();
    await t.ensureVisible(find.byType(Checkbox));
    await t.tap(find.byType(Checkbox));
    await t.pumpAndSettle();
  }

  Future<void> tapSpan(WidgetTester t, String text) async {
    final finder = find.descendant(
      of: find.byType(AuthEntryTerms),
      matching: find.byType(RichText),
    );
    await t.ensureVisible(finder);
    final rich = t.widget<RichText>(finder);
    final plain = rich.text.toPlainText();
    final start = plain.indexOf(text);
    expect(start, greaterThanOrEqualTo(0));
    final render = t.renderObject<RenderParagraph>(finder);
    final box = render
        .getBoxesForSelection(
          TextSelection(baseOffset: start, extentOffset: start + text.length),
        )
        .first;
    await t.tapAt(
      render.localToGlobal(
        Offset((box.left + box.right) / 2, (box.top + box.bottom) / 2),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets(
    'legal links open canonical website pages without accepting terms',
    (t) async {
      final opened = <Uri>[];
      await pump(
        t,
        launch: (uri) async {
          opened.add(uri);
          return true;
        },
      );
      await tapSpan(t, 'Terms and Conditions');
      await tapSpan(t, 'Privacy Policy');
      expect(opened, [AuthWebsite.terms, AuthWebsite.privacy]);
      expect(t.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
      expect(events, isEmpty);
      await t.tap(find.byType(Checkbox));
      await t.pump();
      expect(t.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
    },
  );
  for (final throwsError in [false, true]) {
    testWidgets(
      'legal launch failure stays on form (${throwsError ? 'exception' : 'false'})',
      (t) async {
        await pump(
          t,
          launch: (_) async {
            if (throwsError) throw Exception('unavailable');
            return false;
          },
        );
        await tapSpan(t, 'Privacy Policy');
        expect(
          find.text('Could not open the page. Please try again.'),
          findsOneWidget,
        );
        expect(t.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
        expect(events, isEmpty);
      },
    );
  }
  testWidgets(
    'Signup keyboard cannot submit twice and missing token allows retry',
    (t) async {
      await pump(t);
      await fill(t);
      final done = t
          .widget<TextField>(find.byType(TextField).last)
          .onSubmitted!;
      done('');
      done('');
      await t.pump();
      expect(events, hasLength(1));
      final request = events.single as AuthRegisterRequested;
      expect(request.email, 'audit@example.com');
      expect(request.fullName, 'Audit User');
      expect(request.password, 'Password!123 ');
      expect(
        t.widget<TextField>(find.byType(TextField).first).enabled,
        isFalse,
      );
      states.add(const AuthNeedsVerification(email: 'audit@example.com'));
      await t.pump();
      await t.pump();
      expect(
        find.text('We could not start verification. Please try again.'),
        findsOneWidget,
      );
      expect(t.widget<TextField>(find.byType(TextField).first).enabled, isTrue);
      t.widget<TextField>(find.byType(TextField).last).onSubmitted!('');
      await t.pump();
      expect(events, hasLength(2));
    },
  );
  testWidgets(
    'Login accepts email only and keyboard submission respects busy guard',
    (t) async {
      await pump(t, signup: false);
      expect(
        t.widget<TextField>(find.byType(TextField).first).keyboardType,
        TextInputType.emailAddress,
      );
      expect(find.text('Email or Phone Number'), findsNothing);
      await t.enterText(find.byType(TextField).first, '08012345678');
      await t.enterText(find.byType(TextField).last, 'Password!123');
      t.widget<TextField>(find.byType(TextField).last).onSubmitted!('');
      await t.pump();
      expect(events, isEmpty);
      await t.enterText(find.byType(TextField).first, ' audit@example.com ');
      final done = t
          .widget<TextField>(find.byType(TextField).last)
          .onSubmitted!;
      done('');
      done('');
      await t.pump();
      expect(events, hasLength(1));
      expect((events.single as AuthLoginRequested).email, 'audit@example.com');
    },
  );
  for (final signup in [false, true]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        '${signup ? 'Signup' : 'Login'} small screen text $scale keyboard remains scrollable',
        (t) async {
          await pump(
            t,
            signup: signup,
            size: const Size(320, 568),
            scale: scale,
            keyboard: 280,
          );
          final last = find.byType(TextField).last;
          await t.ensureVisible(last);
          await t.tap(last);
          await t.enterText(last, 'short');
          await t.pump();
          expect(t.takeException(), isNull);
          t.testTextInput.hide();
          FocusManager.instance.primaryFocus?.unfocus();
          await t.pumpAndSettle();
          final action = find.widgetWithText(
            FilledButton,
            signup ? 'Sign Up' : 'Login',
          );
          await t.ensureVisible(action);
          await t.pumpAndSettle();
          expect(t.getRect(action).bottom, lessThanOrEqualTo(568 - 280));
          expect(t.takeException(), isNull);
          final footer = find.widgetWithText(
            TextButton,
            signup ? 'Sign In' : 'Sign Up',
          );
          await t.ensureVisible(footer);
          await t.pumpAndSettle();
          expect(t.getRect(footer).bottom, lessThanOrEqualTo(568 - 280));
          expect(t.takeException(), isNull);
        },
      );
    }
  }
}
