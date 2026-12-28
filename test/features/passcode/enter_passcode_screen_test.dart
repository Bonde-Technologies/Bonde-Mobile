import 'dart:async';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/passcode/data/passcode_repository.dart';
import 'package:bonde/features/passcode/presentation/enter_passcode_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/passcode_entry_fakes.dart';

void main() {
  late EntryApi api;
  late EntryBiometrics bio;
  late EntrySession session;
  late GoRouter router;
  final delivered = <String>[];
  setUp(() {
    api = EntryApi();
    bio = EntryBiometrics();
    session = EntrySession();
    delivered.clear();
    getIt.registerSingleton<PasscodeRepository>(PasscodeRepository(api));
    getIt.registerSingleton<BiometricService>(bio);
  });
  tearDown(() async {
    bio.finish();
    await session.close();
    await getIt.reset();
  });
  Future<void> pump(
    WidgetTester t, {
    bool callback = true,
    bool allow = true,
    bool provideSession = true,
    Size size = const Size(390, 844),
    double scale = 1,
  }) async {
    if (callback) session.state = EntrySession.ready(unlocked: true);
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    t.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    addTearDown(t.view.reset);
    mockImageAssets(t);
    router = GoRouter(
      initialLocation: AppRoutes.enterPasscode,
      routes: [
        GoRoute(
          path: AppRoutes.enterPasscode,
          builder: (_, _) => EnterPasscodeScreen(
            allowBiometrics: allow,
            onValidated: callback ? (code) => delivered.add(code) : null,
          ),
        ),
        GoRoute(
          path: AppRoutes.home,
          builder: (_, _) => const Scaffold(body: Text('HOME')),
        ),
        GoRoute(
          path: '/cover',
          builder: (_, _) => const Scaffold(body: Text('COVER')),
        ),
        GoRoute(
          path: '/origin',
          builder: (_, _) => const Scaffold(body: Text('ORIGIN')),
        ),
      ],
    );
    addTearDown(router.dispose);
    Widget app = MaterialApp.router(
      theme: BondeTheme.dark(),
      routerConfig: router,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
    );
    if (provideSession) {
      app = BlocProvider<SessionCubit>.value(value: session.cubit, child: app);
    }
    await t.pumpWidget(app);
    await t.pumpAndSettle();
  }

  Future<void> digits(WidgetTester t, String code) async {
    for (final digit in code.split('')) {
      final f = find.byKey(ValueKey('passcode-entry-key-$digit'));
      await t.ensureVisible(f);
      await t.tap(f);
      await t.pump();
    }
  }

  Future<void> scan(WidgetTester t) async {
    final f = find.byKey(const ValueKey('passcode-scan-button'));
    await t.ensureVisible(f);
    await t.tap(f);
    await t.pump();
  }

  Color? dot(WidgetTester t, int n) =>
      (t
                  .widget<Container>(
                    find.byKey(ValueKey('passcode-entry-dot-$n')),
                  )
                  .decoration!
              as BoxDecoration)
          .color;

  testWidgets(
    'reference geometry, glyphs and masked count semantics without editable input',
    (t) async {
      await pump(t);
      expect(find.text('Enter Passcode'), findsOneWidget);
      expect(find.byType(EditableText), findsNothing);
      expect(find.byIcon(Icons.backspace_rounded), findsOneWidget);
      expect(
        t.getSize(find.byKey(const ValueKey('passcode-entry-key-1'))),
        const Size(86, 86),
      );
      expect(
        t.getSize(
          find
              .descendant(
                of: find.byKey(const ValueKey('passcode-entry-dot-0')),
                matching: find.byType(DecoratedBox),
              )
              .first,
        ),
        const Size(16.08, 16.08),
      );
      final text = t.widget<Text>(find.text('1'));
      expect(text.style!.fontFamily, 'Geist');
      expect(text.style!.fontSize, 34.4);
      await digits(t, '246');
      expect(find.text('246'), findsNothing);
      expect(
        t.getSemantics(find.bySemanticsLabel('Passcode entry')).value,
        '3 of 4 digits entered',
      );
    },
  );
  testWidgets(
    'PIN callback hides biometric control even when flag and preference are enabled',
    (t) async {
      await pump(t);
      expect(find.byKey(const ValueKey('passcode-scan-button')), findsNothing);
      expect(bio.reads, 0);
      expect(bio.checks, 0);
      expect(bio.replies, isEmpty);
    },
  );
  testWidgets('hardware keys and delete edit only the masked value', (t) async {
    await pump(t);
    await t.sendKeyEvent(LogicalKeyboardKey.digit2, character: '2');
    await t.sendKeyEvent(LogicalKeyboardKey.digit4, character: '4');
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.backspace);
    await t.pump();
    expect(
      t.getSemantics(find.bySemanticsLabel('Passcode entry')).value,
      '1 of 4 digits entered',
    );
    expect(find.bySemanticsLabel('Delete last digit'), findsOneWidget);
  });
  testWidgets('one verified PIN is delivered once; success cannot be reused', (
    t,
  ) async {
    await pump(t);
    await digits(t, '2468');
    expect(api.paths, hasLength(1));
    expect(delivered, isEmpty);
    expect(dot(t, 0), Brand.success);
    await t.pump(const Duration(milliseconds: 700));
    expect(delivered, ['2468']);
    await digits(t, '1357');
    await t.pump(const Duration(seconds: 1));
    expect(delivered, ['2468']);
    expect(api.paths, hasLength(1));
    expect(session.unlocks, 0);
  });
  testWidgets('standalone callback still requires explicit API confirmation', (
    t,
  ) async {
    await pump(t, provideSession: false);
    await digits(t, '2468');
    await t.pump(const Duration(milliseconds: 700));
    expect(delivered, ['2468']);
    expect(bio.replies, isEmpty);
  });
  testWidgets(
    'session unlock cannot proceed without an authenticated session owner',
    (t) async {
      await pump(t, callback: false, provideSession: false);
      await digits(t, '2468');
      expect(api.paths, isEmpty);
      expect(bio.replies, isEmpty);
      expect(find.text('HOME'), findsNothing);
    },
  );
  for (final result in [
    <String, dynamic>{'valid': false},
    <String, dynamic>{},
    null,
  ]) {
    testWidgets('non-confirming200 result never succeeds: $result', (t) async {
      api.result = result;
      await pump(t);
      await digits(t, '2468');
      await t.pump(const Duration(seconds: 1));
      expect(delivered, isEmpty);
      expect(dot(t, 0), Colors.transparent);
      expect(find.text('Identity verified'), findsNothing);
      expect(
        find.textContaining('Could not verify your passcode'),
        findsOneWidget,
      );
    });
  }
  testWidgets(
    'pending validation blocks duplicate keys/delete and is cancelable',
    (t) async {
      api.gate = Completer<void>();
      await pump(t);
      await digits(t, '2468');
      expect(find.text('Checking passcode…'), findsOneWidget);
      expect(
        t
            .widget<InkWell>(find.byKey(const ValueKey('passcode-entry-key-1')))
            .onTap,
        isNull,
      );
      api.gate!.complete();
      await t.pumpAndSettle();
      expect(delivered, ['2468']);
      expect(api.paths, hasLength(1));
    },
  );
  testWidgets(
    'incorrect input clears immediately and guidance persists until fresh input',
    (t) async {
      api.error = const ApiFailure(
        kind: FailureKind.unauthorized,
        statusCode: 401,
        code: 'PASSCODE_INVALID',
        message: 'Invalid passcode',
      );
      await pump(t);
      await digits(t, '2468');
      await t.pump(const Duration(seconds: 2));
      expect(
        find.text('Incorrect passcode. Enter all four digits again.'),
        findsOneWidget,
      );
      expect(delivered, isEmpty);
      expect(
        t.getSemantics(find.bySemanticsLabel('Passcode entry')).value,
        '0 of 4 digits entered',
      );
      api.error = null;
      await digits(t, '1357');
      await t.pump(const Duration(milliseconds: 700));
      expect(delivered, ['1357']);
    },
  );
  testWidgets(
    'server lockout has explicit manual retry and never resets server attempts',
    (t) async {
      api.error = const ApiFailure(
        kind: FailureKind.unauthorized,
        statusCode: 401,
        code: 'PASSCODE_LOCKED',
        message: 'Too many failed attempts. Passcode locked for5 minutes',
      );
      await pump(t);
      await digits(t, '2468');
      expect(find.text('Try Again'), findsOneWidget);
      expect(api.paths, hasLength(1));
      await digits(t, '1357');
      expect(api.paths, hasLength(1));
      await t.ensureVisible(find.text('Try Again'));
      await t.tap(find.text('Try Again'));
      await t.pump();
      expect(api.paths, hasLength(1));
      api.error = null;
      await digits(t, '1357');
      await t.pump(const Duration(milliseconds: 700));
      expect(delivered, ['1357']);
    },
  );
  for (final error in <Object>[
    const ApiFailure(kind: FailureKind.network, message: 'Offline'),
    StateError('Unexpected transport'),
  ]) {
    testWidgets(
      'transport failure is actionable and never authorizes: ${error.runtimeType}',
      (t) async {
        api.error = error;
        await pump(t);
        await digits(t, '2468');
        await t.pump(const Duration(seconds: 1));
        expect(delivered, isEmpty);
        expect(find.textContaining('Check your connection'), findsOneWidget);
      },
    );
  }
  for (final enabled in [false, true]) {
    testWidgets(
      'session scan requires preference and capability: enabled=$enabled',
      (t) async {
        bio.enabled = enabled;
        await pump(t, callback: false);
        expect(
          find.byKey(const ValueKey('passcode-scan-button')),
          enabled ? findsOneWidget : findsNothing,
        );
        expect(bio.replies, isEmpty);
      },
    );
  }
  testWidgets(
    'unavailable device and denied preference read fail closed to PIN',
    (t) async {
      bio.available = false;
      await pump(t, callback: false);
      expect(find.byKey(const ValueKey('passcode-scan-button')), findsNothing);
      expect(bio.replies, isEmpty);
      await digits(t, '2468');
      await t.pump(const Duration(milliseconds: 700));
      expect(session.unlocks, 1);
    },
  );
  testWidgets('preference storage failure never opens native auth', (t) async {
    bio.failPreference = true;
    await pump(t, callback: false);
    expect(find.byKey(const ValueKey('passcode-scan-button')), findsNothing);
    expect(
      find.textContaining('Biometric access could not be checked'),
      findsOneWidget,
    );
    expect(bio.replies, isEmpty);
  });
  testWidgets(
    'explicitly disallowed session fallback never probes or prompts',
    (t) async {
      await pump(t, callback: false, allow: false);
      expect(find.byKey(const ValueKey('passcode-scan-button')), findsNothing);
      expect(bio.reads, 0);
    },
  );
  testWidgets(
    'session native success unlocks once without a PIN callback or validate request',
    (t) async {
      await pump(t, callback: false);
      await scan(t);
      expect(bio.replies, hasLength(1));
      bio.complete();
      await t.pump();
      expect(session.unlocks, 0);
      await t.pump(const Duration(milliseconds: 700));
      await t.pumpAndSettle();
      expect(session.unlocks, 1);
      expect(api.paths, isEmpty);
      expect(delivered, isEmpty);
      expect(find.text('HOME'), findsOneWidget);
    },
  );
  for (final changed in ['preference', 'capability']) {
    testWidgets(
      'scan rechecks $changed at explicit intent before native auth',
      (t) async {
        await pump(t, callback: false);
        if (changed == 'preference') {
          bio.enabled = false;
        } else {
          bio.available = false;
        }
        await scan(t);
        await t.pumpAndSettle();
        expect(bio.replies, isEmpty);
        expect(session.unlocks, 0);
        expect(api.paths, isEmpty);
      },
    );
  }
  testWidgets('preference revoked during native prompt cannot unlock', (
    t,
  ) async {
    await pump(t, callback: false);
    await scan(t);
    bio.enabled = false;
    bio.complete();
    await t.pumpAndSettle();
    expect(session.unlocks, 0);
    expect(find.textContaining('Biometric access is off'), findsOneWidget);
  });
  testWidgets(
    'native inactive result waits for resume, with no automatic new prompt',
    (t) async {
      await pump(t, callback: false);
      await scan(t);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      bio.complete();
      await t.pump();
      expect(session.unlocks, 0);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pump();
      await t.pump(const Duration(milliseconds: 700));
      await t.pumpAndSettle();
      expect(session.unlocks, 1);
      expect(bio.replies, hasLength(1));
    },
  );
  testWidgets(
    'Cancel permits explicit retry but does not automatically retry on resume',
    (t) async {
      await pump(t, callback: false);
      await scan(t);
      bio.complete(BiometricIssue.canceled);
      await t.pumpAndSettle();
      expect(find.textContaining('Verification canceled'), findsOneWidget);
      expect(session.unlocks, 0);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpAndSettle();
      expect(bio.replies, hasLength(1));
      await scan(t);
      expect(bio.replies, hasLength(2));
      bio.complete(BiometricIssue.notRecognized);
      await t.pumpAndSettle();
      expect(session.unlocks, 0);
    },
  );
  for (final native in [false, true]) {
    testWidgets(
      'background cancels ${native ? 'native' : 'PIN'} result and clears secrets; resume never completes it',
      (t) async {
        api.gate = Completer<void>();
        await pump(t, callback: !native);
        if (native) {
          await scan(t);
        } else {
          await digits(t, '2468');
        }
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await t.pump();
        if (native) {
          expect(bio.stops, 1);
          bio.complete();
        } else {
          expect(api.lastCancel!.isCancelled, isTrue);
          api.gate!.complete();
        }
        await t.pump();
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await t.pumpAndSettle();
        expect(session.unlocks, 0);
        expect(delivered, isEmpty);
        expect(find.text('Identity verified'), findsNothing);
      },
    );
  }
  testWidgets('cover during success feedback discards pending callback', (
    t,
  ) async {
    await pump(t);
    await digits(t, '2468');
    unawaited(router.push('/cover'));
    await t.pumpAndSettle();
    expect(find.text('COVER'), findsOneWidget);
    await t.pump(const Duration(seconds: 1));
    expect(delivered, isEmpty);
    router.pop();
    await t.pumpAndSettle();
    expect(
      t.getSemantics(find.bySemanticsLabel('Passcode entry')).value,
      '0 of 4 digits entered',
    );
  });
  testWidgets('disposal cancels owned native prompt and ignores late success', (
    t,
  ) async {
    await pump(t, callback: false);
    await scan(t);
    router.go('/origin');
    await t.pumpAndSettle();
    expect(bio.stops, 1);
    bio.complete();
    await t.pumpAndSettle();
    expect(session.unlocks, 0);
    expect(find.text('ORIGIN'), findsOneWidget);
  });
  for (final id in ['entry-test', 'another-account']) {
    testWidgets(
      'session revision/account replacement rejects a late PIN reply: $id',
      (t) async {
        api.gate = Completer<void>();
        await pump(t);
        await digits(t, '2468');
        session.replace(id: id);
        await t.pump();
        expect(api.lastCancel!.isCancelled, isTrue);
        api.gate!.complete();
        await t.pumpAndSettle();
        expect(delivered, isEmpty);
        expect(session.unlocks, 0);
      },
    );
  }
  testWidgets('stale callbacks cannot seed input after interruption', (
    t,
  ) async {
    await pump(t);
    final old = t
        .widget<InkWell>(find.byKey(const ValueKey('passcode-entry-key-2')))
        .onTap!;
    old();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pump();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
    old();
    await t.pump();
    expect(
      t.getSemantics(find.bySemanticsLabel('Passcode entry')).value,
      '0 of 4 digits entered',
    );
    expect(api.paths, isEmpty);
  });
  testWidgets(
    'Navigator-only PIN caller can cancel pending validation without a GoRouter',
    (t) async {
      api.gate = Completer<void>();
      mockImageAssets(t);
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) =>
                        EnterPasscodeScreen(onValidated: delivered.add),
                  ),
                ),
                child: const Text('OPEN'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('OPEN'));
      await t.pumpAndSettle();
      await digits(t, '2468');
      await t.ensureVisible(find.byTooltip('Back'));
      await t.tap(find.byTooltip('Back'));
      await t.pumpAndSettle();
      expect(api.lastCancel!.isCancelled, isTrue);
      expect(find.text('OPEN'), findsOneWidget);
      api.gate!.complete();
      await t.pumpAndSettle();
      expect(delivered, isEmpty);
    },
  );
}
