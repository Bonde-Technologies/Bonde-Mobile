import 'dart:async';
import 'dart:ui' show SemanticsAction;

import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/finance/kyc_entry_repository.dart';
import 'package:bonde/features/finance/kyc_entry_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/kyc_entry_fakes.dart';
import '../../helpers/passcode_entry_fakes.dart';
import '../../helpers/set_design_size.dart';

Future<void> enterKycBvn(WidgetTester t, [String value = '00000000001']) async {
  final field = find.byKey(const ValueKey('kyc-bvn'));
  await t.ensureVisible(field);
  await t.enterText(field, value);
  t.testTextInput.hide();
  await t.pump();
  await t.tap(find.byKey(const ValueKey('kyc-continue')));
  await t.pumpAndSettle();
}

Future<void> fillKycDetails(WidgetTester t, {bool consent = true}) async {
  for (final f in {
    'firstName': 'Fixture',
    'lastName': 'Tester',
    'line1': 'Fixture Street',
    'city': 'Lagos',
    'state': 'Lagos',
    'postalCode': '100001',
  }.entries) {
    final field = find.byKey(ValueKey('kyc-${f.key}'));
    await t.ensureVisible(field);
    await t.enterText(field, f.value);
  }
  final date = find.byKey(const ValueKey('kyc-dob'));
  await t.ensureVisible(date);
  // The UI uses a calendar-only picker; its interaction is tested separately.
  t.widget<TextFormField>(date).controller!.text = '1990-01-01';
  t.testTextInput.hide();
  await t.pump();
  if (consent) {
    final box = find.descendant(
      of: find.byKey(const ValueKey('kyc-consent')),
      matching: find.byType(Checkbox),
    );
    await t.ensureVisible(box);
    await t.pumpAndSettle();
    await t.tap(box);
    await t.pump();
  }
}

void main() {
  Future<(KycFixture, EntrySession, GoRouter, List<Uri>)> pump(
    WidgetTester t, {
    KycFixture? fixture,
    bool open = true,
    Completer<bool>? launcher,
  }) async {
    setDesignSize(t);
    final repo = fixture ?? KycFixture();
    final session = EntrySession(unlocked: true);
    final opened = <Uri>[];
    final router = GoRouter(
      initialLocation: '/kyc',
      routes: [
        GoRoute(
          path: '/kyc',
          builder: (_, _) => KycEntryScreen(
            repository: repo,
            openConsent: (uri) async {
              opened.add(uri);
              return launcher == null ? open : await launcher.future;
            },
          ),
        ),
        GoRoute(
          path: '/app/home',
          builder: (_, _) => const Scaffold(body: Text('HOME')),
        ),
        GoRoute(
          path: '/cover',
          builder: (_, _) => const Scaffold(body: Text('COVER')),
        ),
        GoRoute(
          path: '/app/profile',
          builder: (_, _) => const Scaffold(body: Text('PROFILE')),
        ),
        GoRoute(
          path: '/banking-activity',
          builder: (_, _) => const Scaffold(body: Text('BANKING ACTIVITY')),
        ),
      ],
    );
    addTearDown(session.close);
    addTearDown(router.dispose);
    await t.pumpWidget(
      BlocProvider<SessionCubit>.value(
        value: session.cubit,
        child: MaterialApp.router(
          theme: BondeTheme.dark(),
          routerConfig: router,
        ),
      ),
    );
    await t.pumpAndSettle();
    return (repo, session, router, opened);
  }

  testWidgets(
    'entry has BVN card and explanatory NIN, no NIN collection or initiation',
    (t) async {
      final (repo, _, _, opened) = await pump(t);
      expect(find.text('Your BVN & NIN Details'), findsOneWidget);
      expect(find.text('BVN'), findsOneWidget);
      expect(find.text('NIN'), findsOneWidget);
      expect(find.text('Not required'), findsOneWidget);
      expect(find.byType(TextFormField), findsOneWidget);
      expect(repo.starts, 0);
      expect(opened, isEmpty);
      await t.tap(find.byKey(const ValueKey('kyc-continue')));
      await t.pump();
      expect(find.textContaining('exactly 11 digits'), findsOneWidget);
    },
  );
  testWidgets('digits only, eleven maximum; invalid BVN cannot advance', (
    t,
  ) async {
    await pump(t);
    await enterKycBvn(t, '12345678');
    expect(find.textContaining('You entered 8.'), findsOneWidget);
    final field = find.byKey(const ValueKey('kyc-bvn'));
    await t.ensureVisible(field);
    await t.enterText(field, 'ab0000000000123');
    await t.pump();
    expect(t.widget<TextFormField>(field).controller!.text, '00000000001');
  });
  testWidgets('BVN reveal keeps accessible edit actions and redacts value', (
    t,
  ) async {
    await pump(t);
    final semantics = t.ensureSemantics();

    final field = find.byKey(const ValueKey('kyc-bvn'));
    await t.ensureVisible(field);
    await t.enterText(field, '00000000001');
    await t.pump();
    await t.tap(find.byKey(const ValueKey('kyc-bvn-reveal')));
    await t.pump();
    expect(
      t
          .widget<TextField>(
            find.descendant(of: field, matching: find.byType(TextField)),
          )
          .obscureText,
      isFalse,
    );
    final node = t.getSemantics(
      find.byKey(const ValueKey('kyc-bvn-semantics')),
    );
    expect(node.value, '11 digits entered');
    expect(node.value, isNot(contains('00000000001')));
    expect(node.getSemanticsData().hasAction(SemanticsAction.setText), isTrue);
    t
        .widget<Semantics>(find.byKey(const ValueKey('kyc-bvn-semantics')))
        .properties
        .onSetText!('00000000002');
    await t.pump();
    expect(t.widget<TextFormField>(field).controller!.text, '00000000002');
    semantics.dispose();
  });
  testWidgets(
    'matching complete details require consent and submit only supported BVN payload once',
    (t) async {
      final (repo, _, _, opened) = await pump(t);
      await enterKycBvn(t);
      await fillKycDetails(t, consent: false);
      await t.tap(find.byKey(const ValueKey('kyc-continue')));
      await t.pump();
      expect(repo.starts, 0);
      await t.ensureVisible(find.byKey(const ValueKey('kyc-consent')));
      await t.tap(find.byKey(const ValueKey('kyc-consent')));
      await t.pump();
      final callback = t
          .widget<FilledButton>(find.byKey(const ValueKey('kyc-continue')))
          .onPressed!;
      callback();
      callback();
      await t.pumpAndSettle();
      expect(repo.starts, 1);
      expect(repo.bodies.single['identityType'], 'BVN');
      expect(repo.bodies.single['identityNumber'], '00000000001');
      expect(repo.bodies.single['consent'], true);
      expect(repo.bodies.single.containsKey('phone'), isFalse);
      expect(
        repo.bodies.single.keys.any((k) => k.toLowerCase().contains('nin')),
        isFalse,
      );
      expect(find.text('Verification processing'), findsOneWidget);
      expect(opened, isEmpty);
      expect(find.byKey(const ValueKey('kyc-receipt-surface')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('kyc-receipt-close')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('kyc-open-consent')));
      await t.pumpAndSettle();
      expect(opened, hasLength(1));
      expect(repo.starts, 1);
    },
  );
  testWidgets(
    'calendar is owned; selection returns to legal details without clearing BVN',
    (t) async {
      await pump(t);
      await enterKycBvn(t);
      final date = find.byKey(const ValueKey('kyc-dob'));
      await t.ensureVisible(date);
      await t.tap(date);
      await t.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await t.tap(find.text('OK'));
      await t.pumpAndSettle();
      expect(t.widget<TextFormField>(date).controller!.text, isNotEmpty);
      await t.tap(find.byKey(const ValueKey('kyc-back')));
      await t.pump();
      expect(
        t
            .widget<TextFormField>(find.byKey(const ValueKey('kyc-bvn')))
            .controller!
            .text,
        '00000000001',
      );
    },
  );
  for (final status in ['PROCESSING', 'REVIEW', 'READY', 'UNKNOWN']) {
    testWidgets('$status never offers a new initiation', (t) async {
      final repo = KycFixture()..status = status;
      await pump(t, fixture: repo);
      expect(find.byKey(const ValueKey('kyc-bvn')), findsNothing);
      expect(find.byKey(const ValueKey('kyc-continue')), findsNothing);
      expect(repo.starts, 0);
      if (status == 'UNKNOWN') {
        expect(find.text('Verification status unavailable'), findsOneWidget);
      }
    });
  }
  testWidgets('unavailable configuration can refresh; no initiation', (
    t,
  ) async {
    final repo = KycFixture()..configured = false;
    await pump(t, fixture: repo);
    expect(find.text('Verification unavailable'), findsOneWidget);
    repo.configured = true;
    await t.tap(find.text('Refresh status'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('kyc-bvn')), findsOneWidget);
    expect(repo.starts, 0);
  });
  testWidgets('load failure is retryable without submission', (t) async {
    final repo = KycFixture()..failLoad = true;
    await pump(t, fixture: repo);
    expect(find.textContaining('Could not check'), findsOneWidget);
    repo.failLoad = false;
    await t.tap(find.text('Try again'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('kyc-bvn')), findsOneWidget);
    expect(repo.starts, 0);
  });
  for (final interruption in ['background', 'cover', 'account', 'dispose']) {
    testWidgets('delayed submission loses authority on $interruption', (
      t,
    ) async {
      final (repo, session, router, opened) = await pump(t);
      await enterKycBvn(t);
      await fillKycDetails(t);
      final gate = repo.startGate = Completer<void>();
      await t.tap(find.byKey(const ValueKey('kyc-continue')));
      await t.pump();
      expect(repo.starts, 1);
      if (interruption == 'background') {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await t.pump();
      }
      if (interruption == 'cover') {
        unawaited(router.push('/cover'));
        await t.pumpAndSettle();
      }
      if (interruption == 'account') {
        session.replace(id: 'different');
        await t.pump();
      }
      if (interruption == 'dispose') await t.pumpWidget(const SizedBox());
      expect(repo.lastCancel!.isCancelled, isTrue);
      gate.complete();
      await t.pumpAndSettle();
      expect(opened, isEmpty);
      expect(repo.starts, 1);
      if (interruption == 'background') {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await t.pumpAndSettle();
      }
      if (interruption == 'cover') {
        expect(find.text('COVER'), findsOneWidget);
        router.pop();
        await t.pumpAndSettle();
      }
      if (['background', 'cover'].contains(interruption)) {
        expect(find.byKey(const ValueKey('kyc-continue')), findsNothing);
        await t.tap(find.text('Refresh status'));
        await t.pumpAndSettle();
        expect(find.text('Verification processing'), findsOneWidget);
        expect(repo.starts, 1);
      }
    });
  }
  testWidgets(
    'uncertain submission must reconcile before retrying; server pending request recovered',
    (t) async {
      final (repo, _, _, _) = await pump(t);
      repo.startError = kycTimeout;
      await enterKycBvn(t);
      await fillKycDetails(t);
      await t.tap(find.byKey(const ValueKey('kyc-continue')));
      await t.pumpAndSettle();
      expect(find.text('Check your submission'), findsOneWidget);
      expect(find.byKey(const ValueKey('kyc-continue')), findsNothing);
      repo.status = 'PROCESSING';
      await t.tap(find.text('Refresh status'));
      await t.pumpAndSettle();
      expect(repo.reconciles, 1);
      expect(find.text('Verification processing'), findsOneWidget);
      expect(repo.starts, 1);
    },
  );
  testWidgets(
    'explicit rejection retains details for deliberate correction and retry',
    (t) async {
      final (repo, _, _, _) = await pump(t);
      repo.startError = kycRejected;
      await enterKycBvn(t);
      await fillKycDetails(t);
      await t.tap(find.byKey(const ValueKey('kyc-continue')));
      await t.pumpAndSettle();
      expect(find.textContaining('Check your details'), findsOneWidget);
      repo.startError = null;
      await t.tap(find.byKey(const ValueKey('kyc-continue')));
      await t.pumpAndSettle();
      expect(repo.starts, 2);
    },
  );
  testWidgets(
    'server status changed before Continue blocks duplicate initiation',
    (t) async {
      final (repo, _, _, _) = await pump(t);
      await enterKycBvn(t);
      await fillKycDetails(t);
      repo.status = 'PROCESSING';
      await t.tap(find.byKey(const ValueKey('kyc-continue')));
      await t.pumpAndSettle();
      expect(repo.starts, 0);
      expect(find.text('Verification processing'), findsOneWidget);
    },
  );
  testWidgets(
    'external consent return reconciles existing request and supports launcher failure retry',
    (t) async {
      final repo = KycFixture()..status = 'PROCESSING';
      final (_, _, _, opened) = await pump(t, fixture: repo, open: false);
      await t.tap(find.byKey(const ValueKey('kyc-open-consent')));
      await t.pumpAndSettle();
      expect(find.textContaining('Could not open'), findsOneWidget);
      expect(opened, hasLength(1));
      expect(repo.starts, 0);
    },
  );
  testWidgets('consent URL host validation prevents unsafe launch', (t) async {
    final repo = KycFixture()
      ..status = 'PROCESSING'
      ..consentUrl = 'https://untrusted.example.test';
    final (_, _, _, opened) = await pump(t, fixture: repo);
    expect(find.byKey(const ValueKey('kyc-open-consent')), findsNothing);
    expect(opened, isEmpty);
    expect(
      find.textContaining('Could not confirm Flutterwave'),
      findsOneWidget,
    );
  });
  for (final stage in ['profile', 'phone']) {
    testWidgets('leaving during delayed $stage never initiates verification', (
      t,
    ) async {
      final (repo, _, router, _) = await pump(t);
      if (stage == 'profile') {
        repo.profileGate = Completer<void>();
        // Force a fresh read via a status refresh rather than resubmission.
        repo.status = 'PROCESSING';
        await enterKycBvn(t);
        await fillKycDetails(t);
        await t.tap(find.byKey(const ValueKey('kyc-continue')));
        await t.pump();
        unawaited(router.push('/cover'));
        await t.pumpAndSettle();
        repo.profileGate!.complete();
        await t.pumpAndSettle();
      } else {
        await enterKycBvn(t);
        await fillKycDetails(t);
        final phone = find.byKey(const ValueKey('kyc-phone'));
        await t.ensureVisible(phone);
        await t.enterText(phone, '+2348000000002');
        t.testTextInput.hide();
        await t.pump();
        repo.phoneGate = Completer<void>();
        await t.tap(find.byKey(const ValueKey('kyc-continue')));
        await t.pump();
        expect(repo.phones, 1);
        unawaited(router.push('/cover'));
        await t.pumpAndSettle();
        repo.phoneGate!.complete();
        await t.pumpAndSettle();
      }
      expect(repo.starts, 0);
      expect(find.text('COVER'), findsOneWidget);
    });
  }
  testWidgets('explicit hosted consent return refreshes one existing request', (
    t,
  ) async {
    final repo = KycFixture()
      ..status = 'PROCESSING'
      ..completeOnRefresh = true;
    final launcher = Completer<bool>();
    final (_, _, _, opened) = await pump(t, fixture: repo, launcher: launcher);
    await t.tap(find.byKey(const ValueKey('kyc-open-consent')));
    await t.pump();
    expect(opened, hasLength(1));
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pump();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    launcher.complete(true);
    await t.pumpAndSettle();
    expect(repo.starts, 0);
    expect(repo.reconciles, 1);
    expect(find.text('Banking verification complete'), findsOneWidget);
  });
  testWidgets(
    'old account data from overview is rejected before profile or mutation',
    (t) async {
      final repo = KycFixture()..owner = 'different';
      await pump(t, fixture: repo);
      expect(find.textContaining('Your session changed.'), findsOneWidget);
      expect(repo.profiles, 0);
      expect(repo.starts, 0);
    },
  );
  testWidgets(
    'ready banking status remains truthful when new setup capability is off',
    (t) async {
      final repo = KycFixture()
        ..status = 'READY'
        ..configured = false;
      await pump(t, fixture: repo);
      expect(find.text('Banking verification complete'), findsOneWidget);
      expect(find.text('Verification unavailable'), findsNothing);
    },
  );
  testWidgets('system Back at a deep-linked root entry returns to Profile', (
    t,
  ) async {
    await pump(t);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('PROFILE'), findsOneWidget);
  });
  testWidgets(
    'real repository boundary sends one consented BVN request with owned cancellation',
    (t) async {
      setDesignSize(t);
      registerFallbackValue(CancelToken());
      final api = KycApiMock();
      final posted = <String>[];
      final bodies = <Map<String, dynamic>>[];
      CancelToken? ownedCancel;
      when(
        () => api.get<Map<String, dynamic>>(
          any(),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer((i) async {
        final path = i.positionalArguments.first as String;
        return Response<Map<String, dynamic>>(
          requestOptions: RequestOptions(path: path),
          data: path == '/profile'
              ? {
                  'id': 'entry-test',
                  'emailVerified': true,
                  'phone': '+2348000000001',
                }
              : {
                  'userId': 'entry-test',
                  'capabilities': {
                    'bankingProvider': 'flutterwave',
                    'bankingConfigured': true,
                  },
                  'customer': {'bankStatus': 'PENDING'},
                },
        );
      });
      when(
        () => api.post<Map<String, dynamic>>(
          any(),
          data: any(named: 'data'),
          cancelToken: any(named: 'cancelToken'),
          showProcessing: false,
        ),
      ).thenAnswer((i) async {
        posted.add(i.positionalArguments.first as String);
        bodies.add(Map<String, dynamic>.from(i.namedArguments[#data] as Map));
        ownedCancel = i.namedArguments[#cancelToken] as CancelToken;
        return Response<Map<String, dynamic>>(
          requestOptions: RequestOptions(path: posted.last),
          data: {'processing': true},
        );
      });
      final session = EntrySession(unlocked: true);
      addTearDown(session.close);
      final router = GoRouter(
        initialLocation: '/kyc',
        routes: [
          GoRoute(
            path: '/kyc',
            builder: (_, _) =>
                KycEntryScreen(repository: KycEntryRepository(api)),
          ),
        ],
      );
      addTearDown(router.dispose);
      await t.pumpWidget(
        BlocProvider<SessionCubit>.value(
          value: session.cubit,
          child: MaterialApp.router(
            theme: BondeTheme.dark(),
            routerConfig: router,
          ),
        ),
      );
      await t.pumpAndSettle();
      await enterKycBvn(t);
      await fillKycDetails(t);
      await t.tap(find.byKey(const ValueKey('kyc-continue')));
      await t.pumpAndSettle();
      expect(posted, ['/finance/identity/bank/flutterwave']);
      expect(bodies.single['identityNumber'], '00000000001');
      expect(bodies.single['identityType'], 'BVN');
      expect(bodies.single['consent'], true);
      expect(bodies.single.containsKey('phone'), isFalse);
      await t.pumpWidget(const SizedBox());
      expect(ownedCancel!.isCancelled, isTrue);
    },
  );
  testWidgets(
    'covering a status-only page does not invent a lost identity draft',
    (t) async {
      final repo = KycFixture()..status = 'READY';
      final (_, _, router, _) = await pump(t, fixture: repo);
      await t.tap(find.text('Banking & activity'));
      await t.pumpAndSettle();
      expect(find.text('BANKING ACTIVITY'), findsOneWidget);
      router.pop();
      await t.pumpAndSettle();
      expect(find.text('Banking verification complete'), findsOneWidget);
      expect(find.textContaining('Re-enter your details'), findsNothing);
    },
  );
  for (final invalid in [
    <String, dynamic>{},
    <String, dynamic>{'processing': false},
    <String, dynamic>{'processing': null},
  ]) {
    testWidgets('unconfirmed initiation $invalid never presents a receipt', (
      t,
    ) async {
      final repo = KycFixture()..startResult = invalid;
      await pump(t, fixture: repo);
      await enterKycBvn(t);
      await fillKycDetails(t);
      await t.tap(find.byKey(const ValueKey('kyc-continue')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('kyc-receipt-surface')), findsNothing);
      expect(find.text('Check your submission'), findsOneWidget);
      expect(repo.starts, 1);
      await t.tap(find.text('Refresh status'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('kyc-view-receipt')));
      await t.pumpAndSettle();
      expect(find.text('Details submitted'), findsOneWidget);
      expect(repo.starts, 1);
    });
  }
  for (final invalid in [
    <String, dynamic>{},
    <String, dynamic>{'bankStatus': null},
    'invalid',
  ]) {
    testWidgets(
      'malformed customer $invalid cannot become pending or produce a receipt',
      (t) async {
        final repo = KycFixture()
          ..overviewResult = {
            'userId': 'entry-test',
            'capabilities': {
              'bankingConfigured': true,
              'bankingProvider': 'flutterwave',
            },
            'customer': invalid,
          };
        await pump(t, fixture: repo);
        expect(find.byKey(const ValueKey('kyc-bvn')), findsNothing);
        expect(find.byKey(const ValueKey('kyc-view-receipt')), findsNothing);
        expect(find.text('Verification status unavailable'), findsOneWidget);
        expect(repo.starts, 0);
      },
    );
  }
  testWidgets(
    'receipt Refresh replaces confirmed status with ready without another initiation',
    (t) async {
      final repo = KycFixture()
        ..status = 'PROCESSING'
        ..completeOnRefresh = true;
      await pump(t, fixture: repo);
      await t.tap(find.byKey(const ValueKey('kyc-view-receipt')));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('kyc-receipt-refresh')));
      await t.tap(find.byKey(const ValueKey('kyc-receipt-refresh')));
      await t.pumpAndSettle();
      expect(find.text('Banking verified'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('kyc-receipt-timeline')),
        findsOneWidget,
      );
      expect(repo.reconciles, 1);
      expect(repo.starts, 0);
    },
  );
  testWidgets(
    'failed receipt Refresh leaves cached status explicit and clears stale consent link',
    (t) async {
      final repo = KycFixture()..status = 'PROCESSING';
      await pump(t, fixture: repo);
      await t.tap(find.byKey(const ValueKey('kyc-view-receipt')));
      await t.pumpAndSettle();
      repo.failLoad = true;
      await t.ensureVisible(find.byKey(const ValueKey('kyc-receipt-refresh')));
      await t.tap(find.byKey(const ValueKey('kyc-receipt-refresh')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('kyc-receipt-surface')), findsNothing);
      expect(find.textContaining('last confirmed'), findsOneWidget);
      expect(find.byKey(const ValueKey('kyc-open-consent')), findsNothing);
      await t.tap(find.byKey(const ValueKey('kyc-view-receipt')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('kyc-receipt-consent')), findsNothing);
      expect(repo.starts, 0);
    },
  );
  testWidgets(
    'consent failure keeps confirmed request recoverable without guessing provider completion',
    (t) async {
      final repo = KycFixture()
        ..status = 'PROCESSING'
        ..failConsent = true;
      await pump(t, fixture: repo);
      await t.tap(find.byKey(const ValueKey('kyc-view-receipt')));
      await t.pumpAndSettle();
      expect(find.text('Awaiting update'), findsOneWidget);
      expect(find.byKey(const ValueKey('kyc-receipt-consent')), findsNothing);
      expect(repo.starts, 0);
    },
  );
  testWidgets(
    'receipt consent action launches only after dismissal,return reconciles and reopens updated receipt',
    (t) async {
      final repo = KycFixture()
        ..status = 'PROCESSING'
        ..completeOnRefresh = true;
      final launcher = Completer<bool>();
      final (_, _, _, opened) = await pump(
        t,
        fixture: repo,
        launcher: launcher,
      );
      await t.tap(find.byKey(const ValueKey('kyc-view-receipt')));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('kyc-receipt-consent')));
      await t.tap(find.byKey(const ValueKey('kyc-receipt-consent')));
      await t.pump();
      expect(opened, isEmpty);
      await t.pumpAndSettle();
      expect(opened, hasLength(1));
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await t.pump();
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpAndSettle();
      launcher.complete(true);
      await t.pumpAndSettle();
      expect(find.text('Banking verified'), findsOneWidget);
      expect(repo.reconciles, 1);
      expect(repo.starts, 0);
    },
  );
  testWidgets('failed consent launch reopens receipt with explicit retry', (
    t,
  ) async {
    final repo = KycFixture()..status = 'PROCESSING';
    final (_, _, _, opened) = await pump(t, fixture: repo, open: false);
    await t.tap(find.byKey(const ValueKey('kyc-view-receipt')));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const ValueKey('kyc-receipt-consent')));
    await t.tap(find.byKey(const ValueKey('kyc-receipt-consent')));
    await t.pumpAndSettle();
    expect(opened, hasLength(1));
    expect(find.byKey(const ValueKey('kyc-receipt-surface')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('kyc-receipt-surface')),
        matching: find.textContaining('Could not open'),
      ),
      findsOneWidget,
    );
    expect(repo.starts, 0);
  });
  testWidgets('Home waits for dismissal and leaves confirmed KYC recoverable', (
    t,
  ) async {
    final repo = KycFixture()..status = 'PROCESSING';
    final (_, _, router, _) = await pump(t, fixture: repo);
    await t.tap(find.byKey(const ValueKey('kyc-view-receipt')));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const ValueKey('kyc-receipt-home')));
    await t.tap(find.byKey(const ValueKey('kyc-receipt-home')));
    await t.pump();
    expect(find.text('HOME'), findsNothing);
    await t.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
    expect(repo.starts, 0);
    expect(router.state.uri.path, '/app/home');
  });
  testWidgets(
    'mixed Close and system Back during dismissal cannot exit the KYC presenter',
    (t) async {
      final repo = KycFixture()..status = 'PROCESSING';
      await pump(t, fixture: repo);
      await t.tap(find.byKey(const ValueKey('kyc-view-receipt')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('kyc-receipt-close')));
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.byType(KycEntryScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('kyc-view-receipt')), findsOneWidget);
      expect(find.text('PROFILE'), findsNothing);
    },
  );
  testWidgets(
    'explicit absent customer record still allows new supported banking entry',
    (t) async {
      final repo = KycFixture()
        ..overviewResult = {
          'userId': 'entry-test',
          'capabilities': {
            'bankingProvider': 'flutterwave',
            'bankingConfigured': true,
          },
          'customer': null,
        };
      await pump(t, fixture: repo);
      expect(find.byKey(const ValueKey('kyc-bvn')), findsOneWidget);
      expect(repo.starts, 0);
    },
  );
  for (final interruption in ['background', 'cover', 'account']) {
    testWidgets('receipt delayed refresh is discarded after $interruption', (
      t,
    ) async {
      final repo = KycFixture()..status = 'PROCESSING';
      final (_, session, router, _) = await pump(t, fixture: repo);
      await t.tap(find.byKey(const ValueKey('kyc-view-receipt')));
      await t.pumpAndSettle();
      repo.loadGate = Completer<void>();
      await t.ensureVisible(find.byKey(const ValueKey('kyc-receipt-refresh')));
      await t.tap(find.byKey(const ValueKey('kyc-receipt-refresh')));
      await t.pumpAndSettle();
      if (interruption == 'background') {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await t.pump();
      }
      if (interruption == 'cover') {
        unawaited(router.push('/cover'));
        await t.pumpAndSettle();
      }
      if (interruption == 'account') {
        session.replace(id: 'different');
        await t.pump();
      }
      expect(repo.lastCancel!.isCancelled, isTrue);
      repo.loadGate!.complete();
      await t.pumpAndSettle();
      if (interruption == 'background') {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await t.pumpAndSettle();
      }
      if (interruption == 'cover') {
        expect(find.text('COVER'), findsOneWidget);
        router.pop();
        await t.pumpAndSettle();
      }
      expect(find.byKey(const ValueKey('kyc-receipt-surface')), findsNothing);
      expect(find.text('HOME'), findsNothing);
      expect(repo.starts, 0);
    });
  }
  for (final invalid in [
    <String, dynamic>{},
    <String, dynamic>{
      'processing': false,
      'consentUrl': 'https://myflutterwave.com/fixture',
    },
    <String, dynamic>{'processing': true, 'consentUrl': 123},
  ]) {
    testWidgets(
      'malformed consent $invalid keeps recorded request with refresh recovery',
      (t) async {
        final repo = KycFixture()
          ..status = 'PROCESSING'
          ..consentResult = invalid;
        final (_, _, _, opened) = await pump(t, fixture: repo);
        await t.tap(find.byKey(const ValueKey('kyc-view-receipt')));
        await t.pumpAndSettle();
        expect(find.text('Details submitted'), findsOneWidget);
        expect(find.text('Awaiting update'), findsOneWidget);
        expect(find.byKey(const ValueKey('kyc-receipt-consent')), findsNothing);
        expect(opened, isEmpty);
        expect(repo.starts, 0);
      },
    );
  }
  testWidgets(
    'Back from details returns to identifiers; root entry Back returns to Profile',
    (t) async {
      await pump(t);
      await enterKycBvn(t);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('Your BVN & NIN Details'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('kyc-back')));
      await t.pumpAndSettle();
      expect(find.text('PROFILE'), findsOneWidget);
    },
  );
}
