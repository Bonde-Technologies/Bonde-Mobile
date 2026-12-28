import 'dart:async';

import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/cards/presentation/cards_action_owner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/passcode_entry_fakes.dart';

void main() {
  for (final interruption in [
    'cover',
    'background',
    'same-account-login',
    'new-account',
    'dispose',
  ]) {
    testWidgets('card intent cannot resume after $interruption', (t) async {
      final session = EntrySession(unlocked: true, id: 'owner');
      addTearDown(session.close);
      final nav = GlobalKey<NavigatorState>();
      CardsActionOwner? owner;
      await t.pumpWidget(
        BlocProvider<SessionCubit>.value(
          value: session.cubit,
          child: MaterialApp(
            navigatorKey: nav,
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => owner = CardsActionOwner(context),
                  child: const Text('START'),
                ),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('START'));
      await t.pumpAndSettle();
      expect(owner!.active, true);
      if (interruption == 'cover') {
        unawaited(
          nav.currentState!.push(
            MaterialPageRoute<void>(
              builder: (_) => const Scaffold(body: Text('COVER')),
            ),
          ),
        );
        await t.pumpAndSettle();
        nav.currentState!.pop();
        await t.pumpAndSettle();
      }
      if (interruption == 'background') {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      }
      if (interruption == 'same-account-login') session.replace(id: 'owner');
      if (interruption == 'new-account') session.replace(id: 'different');
      if (interruption == 'dispose') await t.pumpWidget(const SizedBox());
      expect(owner!.active, false);
      var calls = 0;
      await owner!.navigate<void>(() async {
        calls++;
      });
      expect(calls, 0);
      owner!.dispose();
    });
  }
  testWidgets(
    'known child navigation waits for reverse and keeps the original lease',
    (t) async {
      final session = EntrySession(unlocked: true, id: 'owner');
      addTearDown(session.close);
      final nav = GlobalKey<NavigatorState>();
      CardsActionOwner? owner;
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
                    owner = CardsActionOwner(context);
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
