import 'dart:async';

import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/finance/finance_handoff_owner.dart';
import 'package:bonde/features/finance/finance_setup_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/legacy_finance_fakes.dart';
import '../../helpers/passcode_entry_fakes.dart';

void main() {
  for (final interruption in [
    'dispose',
    'cover',
    'background',
    'same-account-login',
  ]) {
    testWidgets('readiness cannot continue after $interruption', (t) async {
      final repo = LegacyFinanceFixture()
        ..bankStatus = 'READY'
        ..sudoStatus = 'READY'
        ..loadGate = Completer<void>();
      final session = EntrySession(unlocked: true, id: 'owner');
      addTearDown(session.close);
      final nav = GlobalKey<NavigatorState>();
      var continued = 0;
      await t.pumpWidget(
        BlocProvider<SessionCubit>.value(
          value: session.cubit,
          child: MaterialApp(
            navigatorKey: nav,
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () async {
                    if (await ensureFinanceReady(
                      context,
                      bankingOnly: true,
                      repository: repo,
                    )) {
                      continued++;
                    }
                  },
                  child: const Text('START'),
                ),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('START'));
      await t.pump();
      if (interruption == 'dispose') await t.pumpWidget(const SizedBox());
      if (interruption == 'cover') {
        unawaited(
          nav.currentState!.push(
            MaterialPageRoute<void>(
              builder: (_) => const Scaffold(body: Text('COVER')),
            ),
          ),
        );
        await t.pumpAndSettle();
      }
      if (interruption == 'background') {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await t.pump();
      }
      if (interruption == 'same-account-login') {
        session.replace(id: 'owner');
        await t.pump();
      }
      if (interruption != 'dispose') {
        expect(repo.scope!.cancel.isCancelled, isTrue);
      }
      repo.loadGate!.complete();
      await t.pumpAndSettle();
      expect(continued, 0);
      expect(repo.scope!.cancel.isCancelled, isTrue);
      if (interruption == 'background') {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await t.pumpAndSettle();
        expect(continued, 0);
      }
    });
  }
  testWidgets(
    'bank-only readiness uses bank READY without requiring cardholder READY',
    (t) async {
      final repo = LegacyFinanceFixture()..bankStatus = 'READY';
      final session = EntrySession(unlocked: true, id: 'owner');
      addTearDown(session.close);
      bool? ready;
      await t.pumpWidget(
        BlocProvider<SessionCubit>.value(
          value: session.cubit,
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () async {
                    ready = await ensureFinanceReady(
                      context,
                      bankingOnly: true,
                      repository: repo,
                    );
                  },
                  child: const Text('START'),
                ),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('START'));
      await t.pumpAndSettle();
      expect(ready, true);
      expect(repo.starts, 0);
    },
  );
  testWidgets(
    'known child navigation waits for reverse and keeps the original lease',
    (t) async {
      final session = EntrySession(unlocked: true, id: 'owner');
      addTearDown(session.close);
      final nav = GlobalKey<NavigatorState>();
      FinanceHandoffOwner? owner;
      var continued = 0;
      await t.pumpWidget(
        BlocProvider<SessionCubit>.value(
          value: session.cubit,
          child: MaterialApp(
            navigatorKey: nav,
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () async {
                    owner = FinanceHandoffOwner(context);
                    await owner!.navigate<void>(
                      () => nav.currentState!.push<void>(
                        MaterialPageRoute(
                          builder: (_) => const Scaffold(body: Text('KNOWN')),
                        ),
                      ),
                    );
                    if (owner!.active) continued++;
                    owner!.dispose();
                  },
                  child: const Text('START'),
                ),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('START'));
      await t.pumpAndSettle();
      expect(owner!.owned, true);
      nav.currentState!.pop();
      await t.pump();
      expect(continued, 0);
      await t.pumpAndSettle();
      expect(continued, 1);
    },
  );
}
