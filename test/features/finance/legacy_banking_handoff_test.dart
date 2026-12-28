import 'dart:async';

import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/finance/finance_setup_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/legacy_finance_fakes.dart';
import '../../helpers/passcode_entry_fakes.dart';
import '../../helpers/set_design_size.dart';
import 'kyc_entry_screen_test.dart' show enterKycBvn;

Future<void> fillLegacyIdentity(
  WidgetTester t, {
  bool changePhone = false,
}) async {
  if (find.byKey(const ValueKey('kyc-bvn')).evaluate().isNotEmpty) {
    await enterKycBvn(t);
  }
  final prefix =
      find.byKey(const ValueKey('kyc-firstName')).evaluate().isNotEmpty
      ? 'kyc'
      : 'identity';
  for (final f in {
    'firstName': 'Fixture',
    'lastName': 'Tester',
    'dob': '1990-01-01',
    if (prefix == 'identity') 'identityNumber': '00000000001',
    'line1': 'Fixture Street',
    'city': 'Lagos',
    'state': 'Lagos',
    'postalCode': '100001',
    if (changePhone) 'phone': '+2348000000002',
  }.entries) {
    t
            .widget<TextFormField>(find.byKey(ValueKey('$prefix-${f.key}')))
            .controller!
            .text =
        f.value;
  }
  if (find.byType(Checkbox).evaluate().isNotEmpty) {
    await t.ensureVisible(find.byType(Checkbox));
    await t.pumpAndSettle();
    await t.tap(find.byType(Checkbox));
    await t.pump();
  }
}

Finder bankingSubmit() =>
    find.byKey(const ValueKey('kyc-continue')).evaluate().isNotEmpty
    ? find.byKey(const ValueKey('kyc-continue'))
    : find.byKey(const ValueKey('legacy-identity-continue'));

void main() {
  Future<(LegacyFinanceFixture, EntrySession, GoRouter, List<Uri>)> pump(
    WidgetTester t, {
    LegacyFinanceFixture? fixture,
  }) async {
    setDesignSize(t);
    final repo = fixture ?? LegacyFinanceFixture();
    final session = EntrySession(unlocked: true, id: 'owner');
    final opened = <Uri>[];
    final router = GoRouter(
      initialLocation: '/bank',
      routes: [
        GoRoute(
          path: '/bank',
          builder: (_, _) => FinanceSetupScreen(
            repository: repo,
            openConsent: (uri) async {
              opened.add(uri);
              return true;
            },
          ),
        ),
        GoRoute(
          path: '/cover',
          builder: (_, _) => const Scaffold(body: Text('COVER')),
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

  Future<void> open(WidgetTester t) async {
    final action = find.text('Complete banking verification');
    await t.ensureVisible(action);
    await t.pumpAndSettle();
    await t.tap(action);
    await t.pumpAndSettle();
  }

  testWidgets(
    'explicit valid banking submission is single-shot and never auto-launches consent',
    (t) async {
      final (repo, _, _, opened) = await pump(t);
      await open(t);
      await fillLegacyIdentity(t);
      final cb = t.widget<FilledButton>(bankingSubmit()).onPressed!;
      cb();
      cb();
      await t.pumpAndSettle();
      expect(repo.starts, 1);
      expect(opened, isEmpty);
      await t.tap(find.text('Back to banking').last);
      await t.pumpAndSettle();
      expect(repo.bodies.single['identityType'], 'BVN');
      expect(repo.bodies.single['consent'], true);
      await t.ensureVisible(find.text('Continue Flutterwave consent'));
      await t.pumpAndSettle();
      await t.tap(find.text('Continue Flutterwave consent'));
      await t.pumpAndSettle();
      expect(opened, hasLength(1));
      expect(repo.starts, 1);
    },
  );
  for (final stage in ['profile', 'phone', 'initiation']) {
    for (final interrupt in [
      'background',
      'cover',
      'dispose',
      'account',
      'same-account-login',
    ]) {
      testWidgets('$stage reply loses authority after $interrupt', (t) async {
        final (repo, session, router, opened) = await pump(t);
        final gate = Completer<void>();
        if (stage == 'profile') {
          repo.profileGate = gate;
        } else if (stage == 'phone') {
          repo.phoneGate = gate;
        } else {
          repo.startGate = gate;
        }
        if (stage == 'profile') {
          await t.tap(find.text('Complete banking verification'));
          await t.pump();
        } else {
          await open(t);
          await fillLegacyIdentity(t, changePhone: stage == 'phone');
          await t.tap(bankingSubmit());
          await t.pumpAndSettle();
        }
        if (interrupt == 'background') {
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
          await t.pump();
        }
        if (interrupt == 'cover') {
          unawaited(router.push('/cover'));
          await t.pumpAndSettle();
        }
        if (interrupt == 'dispose') await t.pumpWidget(const SizedBox());
        if (interrupt == 'account' || interrupt == 'same-account-login') {
          session.replace(id: interrupt == 'account' ? 'new-owner' : 'owner');
          await t.pumpAndSettle();
        }
        expect(repo.scope!.cancel.isCancelled, isTrue);
        gate.complete();
        await t.pumpAndSettle();
        expect(opened, isEmpty);
        expect(repo.starts, stage == 'initiation' ? 1 : 0);
        expect(repo.cardStarts, 0);
        if (interrupt == 'background') {
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
          await t.pumpAndSettle();
          expect(repo.starts, stage == 'initiation' ? 1 : 0);
        }
        if (interrupt == 'cover') expect(find.text('COVER'), findsOneWidget);
      });
    }
  }
  testWidgets(
    'covered form retires instead of popping the covering route or mutating',
    (t) async {
      final (repo, _, router, _) = await pump(t);
      await open(t);
      await fillLegacyIdentity(t);
      final cb = t.widget<FilledButton>(bankingSubmit()).onPressed!;
      unawaited(router.push('/cover'));
      await t.pumpAndSettle();
      cb();
      await t.pump();
      expect(find.text('COVER'), findsOneWidget);
      expect(repo.starts, 0);
      router.pop();
      await t.pumpAndSettle();
      expect(find.textContaining('Verification paused.'), findsOneWidget);
    },
  );
  testWidgets(
    'Close and system Back during reverse do not exit the presenter',
    (t) async {
      await pump(t);
      await open(t);
      await t.tap(find.byKey(const ValueKey('kyc-back')));
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('Banking & activity'), findsOneWidget);
      expect(find.text('Identity & bank setup'), findsNothing);
    },
  );
  for (final customer in [
    <String, dynamic>{},
    <String, dynamic>{'bankStatus': null},
    'invalid',
  ]) {
    testWidgets('malformed status $customer cannot open setup', (t) async {
      final repo = LegacyFinanceFixture()
        ..overviewResult = {
          'userId': 'owner',
          'capabilities': {
            'bankingProvider': 'flutterwave',
            'bankingConfigured': true,
            'configured': true,
          },
          'customer': customer,
        };
      await pump(t, fixture: repo);
      expect(
        t
            .widget<FilledButton>(
              find.widgetWithText(
                FilledButton,
                'Complete banking verification',
              ),
            )
            .onPressed,
        isNull,
      );
      expect(repo.starts, 0);
      expect(find.text('Check status'), findsOneWidget);
    });
  }
  testWidgets(
    'uncertain submission requires refresh and recovers an existing request without replay',
    (t) async {
      final (repo, _, _, _) = await pump(t);
      repo.startError = const ApiFailure(
        kind: FailureKind.timeout,
        message: 'Controlled timeout',
      );
      await open(t);
      await fillLegacyIdentity(t);
      await t.tap(bankingSubmit());
      await t.pumpAndSettle();
      expect(
        find.textContaining('could not confirm submission'),
        findsOneWidget,
      );
      repo.bankStatus = 'PROCESSING';
      await t.ensureVisible(find.text('Refresh status'));
      await t.pumpAndSettle();
      await t.tap(find.text('Refresh status'));
      await t.pumpAndSettle();
      expect(repo.reconciles, 1);
      expect(repo.starts, 1);
      expect(find.text('Verification processing'), findsWidgets);
    },
  );
  testWidgets(
    'cardholder completion stays separate and does not initiate banking again',
    (t) async {
      final repo = LegacyFinanceFixture()..bankStatus = 'READY';
      await pump(t, fixture: repo);
      await t.tap(find.text('Complete card setup'));
      await t.pumpAndSettle();
      expect(find.byType(Checkbox), findsNothing);
      await fillLegacyIdentity(t);
      await t.tap(bankingSubmit());
      await t.pumpAndSettle();
      expect(repo.cardStarts, 1);
      expect(repo.starts, 0);
      expect(repo.bodies.single.containsKey('consent'), isFalse);
    },
  );
}
