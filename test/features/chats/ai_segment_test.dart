import 'dart:async';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:bonde/features/chats/data/ai_credit_usage.dart';
import 'package:bonde/features/chats/data/chat_models.dart';
import 'package:bonde/features/chats/data/chats_repository.dart';
import 'package:bonde/features/chats/presentation/chat_cubit.dart';
import 'package:bonde/features/chats/presentation/chat_payment_screen.dart';
import 'package:bonde/features/chats/presentation/service_purchase_screen.dart';
import 'package:bonde/features/passcode/data/passcode_repository.dart';
import 'package:bonde/features/passcode/presentation/enter_passcode_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/passcode_entry_fakes.dart';

class Repo extends Mock implements ChatsRepository {}

class Cards extends Mock implements CardsRepository {}

class Passcode extends Mock implements PasscodeRepository {}

Map<String, dynamic> quote() => {
  'id': 'quote-1',
  'name': 'Electricity',
  'beneficiary': '123456',
  'phone': '08000000001',
  'amount': '1000.00',
  'fee': '25.00',
  'total': '1025.00',
  'expiresAt': DateTime.now().add(const Duration(minutes: 5)).toIso8601String(),
};
void main() {
  test('free welcome denominator excludes purchased credits', () {
    const u = AiCreditUsage({
      'accountPlan': 'FREE',
      'welcomeAllowance': 10,
      'welcome': 2,
      'purchased': 90,
      'spendable': 92,
      'used': 0,
      'granted': 0,
    });
    expect(u.available, 92);
    expect(u.used, 8);
    expect(u.progress, .8);
  });
  test('premium usage uses the plan cohort rather than all balances', () {
    const u = AiCreditUsage({
      'accountPlan': 'PREMIUM',
      'granted': 1000,
      'used': 120,
      'plan': 880,
      'welcome': 5,
      'purchased': 200,
      'spendable': 1085,
    });
    expect(u.progress, .12);
    expect(u.available, 1085);
  });
  test('unknown allowance and unknown plan do not invent usage or a tier', () {
    const u = AiCreditUsage({'total': 20});
    expect(u.progress, isNull);
    expect(u.plan, 'AI Assistant');
  });
  test(
    'billing failures are unavailable rather than confirmed exhaustion',
    () async {
      final repo = Repo();
      when(repo.credits).thenThrow(StateError('offline'));
      final cubit = ChatCubit(repo);
      await cubit.refreshCredits();
      expect(cubit.state.creditsUnavailable, isTrue);
      expect(cubit.state.remainingCredits, isNull);
      expect(cubit.state.canChat, isFalse);
      await cubit.close();
    },
  );
  for (final invalid in [
    <String, dynamic>{},
    {'spendable': -1},
    {'spendable': '10'},
    {'spendable': 0.5},
  ]) {
    test(
      'invalid balance $invalid is unavailable, never zero credits',
      () async {
        final repo = Repo();
        when(repo.credits).thenAnswer((_) async => invalid);
        final cubit = ChatCubit(repo);
        await cubit.refreshCredits();
        expect(cubit.state.creditsUnavailable, isTrue);
        expect(cubit.state.remainingCredits, isNull);
        await cubit.close();
      },
    );
  }

  test('a confirmed welcome allowance enables the first AI message', () async {
    final repo = Repo();
    when(
      repo.credits,
    ).thenAnswer((_) async => {'welcome': 10, 'total': 10, 'spendable': 10});
    final cubit = ChatCubit(repo);
    await cubit.refreshCredits();
    expect(cubit.state.remainingCredits, 10);
    expect(cubit.state.canChat, isTrue);
    await cubit.close();
  });

  test(
    'an old session cannot continue from credit check into chat creation',
    () async {
      final repo = Repo(), credits = Completer<Map<String, dynamic>>();
      when(repo.credits).thenAnswer((_) => credits.future);
      var current = true;
      final cubit = ChatCubit(repo)..isSessionActive = () => current;
      final pending = cubit.send('A request');
      current = false;
      credits.complete({'spendable': 10});
      await pending;
      verifyNever(() => repo.create(any()));
      verifyNever(() => repo.send(any(), any()));
      await cubit.close();
    },
  );
  test(
    'successful credit retry clears its outage error and restores chat',
    () async {
      final repo = Repo();
      when(repo.credits).thenThrow(StateError('offline'));
      final c = ChatCubit(repo);
      await c.refreshCredits();
      expect(c.state.creditsUnavailable, isTrue);
      when(repo.credits).thenAnswer((_) async => {'spendable': 10});
      await c.refreshCredits();
      expect(c.state.error, isNull);
      expect(c.state.creditsUnavailable, isFalse);
      expect(c.state.canChat, isTrue);
      await c.close();
    },
  );
  testWidgets('retail setup never proceeds to another account after a read', (
    t,
  ) async {
    final repo = Repo(),
        cards = Cards(),
        session = EntrySession(unlocked: true),
        read = Completer<Map<String, dynamic>>();
    when(
      () => repo.paymentInstructions('chat', 'message', 'item'),
    ).thenAnswer((_) => read.future);
    await t.pumpWidget(
      MaterialApp(
        builder: (_, child) => BlocProvider<SessionCubit>.value(
          value: session.cubit,
          child: child!,
        ),
        home: ChatPaymentScreen(
          chatId: 'chat',
          messageId: 'message',
          product: const ChatProduct(
            id: 'item',
            title: 'Item',
            merchant: 'Shop',
            amount: '10.00',
            currency: 'NGN',
          ),
          repository: repo,
          cardsRepository: cards,
        ),
      ),
    );
    session.replace(id: 'other');
    read.complete({'requiresDelivery': false});
    await t.pump();
    verifyNever(
      () => cards.list(
        pageSize: any(named: 'pageSize'),
        filter: any(named: 'filter'),
      ),
    );
    await t.pumpWidget(const SizedBox());
    await session.close();
  });
  for (final interruption in [
    'cover',
    'account',
    'same-account',
    'dispose',
    'background',
  ]) {
    testWidgets('service proof cannot continue after $interruption', (t) async {
      mockImageAssets(t);
      final repo = Repo(),
          session = EntrySession(unlocked: true),
          proof = Completer<Map<String, dynamic>>();
      final nav = GlobalKey<NavigatorState>();
      getIt.registerSingleton<PasscodeRepository>(Passcode());
      getIt.registerSingleton<BiometricService>(EntryBiometrics());
      addTearDown(() async {
        await session.close();
        await getIt.reset();
      });
      when(
        () => repo.recoverServiceOrder('quote-1'),
      ).thenAnswer((_) async => null);
      when(
        () => repo.serviceProof('quote-1', '1234'),
      ).thenAnswer((_) => proof.future);
      await t.pumpWidget(
        MaterialApp(
          navigatorKey: nav,
          theme: BondeTheme.dark(),
          builder: (_, child) => BlocProvider<SessionCubit>.value(
            value: session.cubit,
            child: child!,
          ),
          home: ServicePurchaseScreen(quote: quote(), repository: repo),
        ),
      );
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Approve and pay'));
      await t.tap(find.text('Approve and pay'));
      await t.pumpAndSettle();
      final auth = t.widget<EnterPasscodeScreen>(
        find.byType(EnterPasscodeScreen),
      );
      auth.onValidated!('1234');
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      await t.pump();
      verify(() => repo.serviceProof('quote-1', '1234')).called(1);
      switch (interruption) {
        case 'cover':
          unawaited(
            nav.currentState!.push(
              MaterialPageRoute<void>(
                builder: (_) => const Scaffold(body: Text('Cover')),
              ),
            ),
          );
          await t.pump();
          await t.pump(const Duration(milliseconds: 400));
        case 'account':
          session.replace(id: 'other');
        case 'same-account':
          session.replace();
        case 'dispose':
          await t.pumpWidget(const SizedBox());
        case 'background':
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      }
      proof.complete({'proof': 'controlled-proof'});
      await t.pump();
      await t.pump();
      verifyNever(() => repo.purchaseService(any(), any(), any()));
      await t.pumpWidget(const SizedBox());
      if (interruption == 'background') {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      }
    });
  }
  testWidgets('service recovery stays single flight before authentication', (
    t,
  ) async {
    final repo = Repo(),
        session = EntrySession(unlocked: true),
        recovered = Completer<Map<String, dynamic>?>();
    when(
      () => repo.recoverServiceOrder('quote-1'),
    ).thenAnswer((_) => recovered.future);
    await t.pumpWidget(
      MaterialApp(
        builder: (_, child) => BlocProvider<SessionCubit>.value(
          value: session.cubit,
          child: child!,
        ),
        home: ServicePurchaseScreen(quote: quote(), repository: repo),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Approve and pay'));
    await t.pump();
    await t.tap(find.text('Approve and pay'));
    await t.pump();
    verify(() => repo.recoverServiceOrder('quote-1')).called(1);
    await t.pumpWidget(const SizedBox());
    recovered.complete(null);
    await t.pump();
    await session.close();
  });
}
