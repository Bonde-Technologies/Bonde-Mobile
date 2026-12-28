import 'dart:async';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'before/lib/features/cards/presentation/merchant_setup_screen.dart';
import 'package:bonde/features/cards/presentation/cards_action_owner.dart';
import 'package:bonde/features/passcode/presentation/enter_passcode_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import '../../../../../../test/features/cards/../../helpers/asset_mock.dart';
import '../../../../../../test/features/cards/../../helpers/finance_confirmation.dart';
import '../../../../../../test/features/cards/../../helpers/passcode_entry_fakes.dart';
import '../../../../../../test/features/cards/../../helpers/set_design_size.dart';
import '../../../../../../test/features/cards/cards_samples.dart';

class MerchantRepo extends Mock implements CardsRepository {}

CardDto merchantCard() => sampleCard(
  nickname: 'Shopping card',
).copyWith(creationLockType: CardLockType.merchant, rulesVersion: 1);
Map<String, dynamic> merchantEvidence({
  String status = 'PENDING',
  bool candidates = true,
  DateTime? expiry,
}) => {
  'id': 'enrollment-1',
  'status': status,
  'label': 'Example Store',
  'rulesVersion': 1,
  'expiresAt': (expiry ?? DateTime.now().add(const Duration(minutes: 10)))
      .toIso8601String(),
  'candidates': candidates
      ? <Map<String, dynamic>>[
          {
            'id': 'candidate-1',
            'label': 'Example Store Retail',
            'country': 'NG',
            'descriptor': 'EXAMPLE-STORE-001',
            'amount': '1200.00',
            'currency': 'NGN',
            'requestType': 'PURCHASE',
          },
        ]
      : <Map<String, dynamic>>[],
};
void main() {
  late MerchantRepo repo;
  late EntrySession session;
  setUp(() {
    repo = MerchantRepo();
    session = EntrySession(unlocked: true, id: 'owner');
    getIt.registerSingleton<CardsRepository>(repo);
    registerFinanceConfirmation();
    when(() => repo.get(any())).thenAnswer((_) async => merchantCard());
    when(
      () => repo.enrollment(any()),
    ).thenAnswer((_) async => merchantEvidence());
  });
  tearDown(() async {
    await session.close();
    await getIt.reset();
  });
  Future<void> mount(WidgetTester t, {bool queued = false}) async {
    setDesignSize(t);
    mockImageAssets(t);
    await t.pumpWidget(
      BlocProvider<SessionCubit>.value(
        value: session.cubit,
        child: MaterialApp(
          theme: BondeTheme.dark(),
          home: Builder(
            builder: (ctx) {
              if (queued) {
                final lease = CardsSessionLease(ctx);
                session.revision++;
                return MerchantSetupScreen(
                  card: merchantCard(),

                );
              }
              return MerchantSetupScreen(card: merchantCard());
            },
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> show(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pumpAndSettle();
  }

  Future<void> review(WidgetTester t) async {
    final f = find.byType(CheckboxListTile);
    await show(t, f);
    await t.tap(f);
    await t.pumpAndSettle();
  }

  Future<void> confirm(WidgetTester t) async {
    final f = find.widgetWithText(
      FilledButton,
      'Confirm merchant with passcode',
    );
    await show(t, f);
    await t.tap(f);
    await t.pumpAndSettle();
  }

  testWidgets('confirmation needs explicit evidence review', (t) async {
    await mount(t);
    expect(
      t
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Confirm merchant with passcode'),
          )
          .onPressed,
      isNull,
    );
    await review(t);
    expect(
      t
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Confirm merchant with passcode'),
          )
          .onPressed,
      isNotNull,
    );
  });
  testWidgets('refresh failure removes stale evidence and blocks setup', (
    t,
  ) async {
    await mount(t);
    when(() => repo.enrollment(any())).thenThrow(StateError('offline'));
    await t.tap(find.byIcon(Icons.refresh));
    await t.pumpAndSettle();
    expect(find.text('EXAMPLE-STORE-001'), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
    expect(find.text('Refresh status'), findsOneWidget);
  });
  testWidgets('initial read failure offers retry before setup', (t) async {
    when(() => repo.get(any())).thenThrow(StateError('offline'));
    await mount(t);
    expect(find.byType(TextField), findsNothing);
    when(() => repo.get(any())).thenAnswer((_) async => merchantCard());
    await t.tap(find.text('Refresh status'));
    await t.pumpAndSettle();
    expect(find.text('Review observed merchants'), findsOneWidget);
  });
  testWidgets(
    'same-account revision removes evidence and cannot adopt new session',
    (t) async {
      await mount(t);
      session.revision++;
      session.events.add(session.state);
      await t.pumpAndSettle();
      expect(find.text('EXAMPLE-STORE-001'), findsNothing);
      expect(find.text('Reopen this card'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    },
  );
  testWidgets('late read cannot repopulate a retired page', (t) async {
    final gate = Completer<Map<String, dynamic>>();
    when(() => repo.enrollment(any())).thenAnswer((_) => gate.future);
    setDesignSize(t);
    await t.pumpWidget(
      BlocProvider<SessionCubit>.value(
        value: session.cubit,
        child: MaterialApp(
          theme: BondeTheme.dark(),
          home: MerchantSetupScreen(card: merchantCard()),
        ),
      ),
    );
    await t.pump();
    session.replace(id: 'other');
    gate.complete(merchantEvidence());
    await t.pumpAndSettle();
    expect(find.text('EXAMPLE-STORE-001'), findsNothing);
    expect(find.text('Reopen this card'), findsOneWidget);
  });
  testWidgets('queued destination rejects a replaced opening lease', (t) async {
    await mount(t, queued: true);
    expect(find.text('Reopen this card'), findsOneWidget);
    verifyNever(() => repo.get(any()));
  });
  testWidgets('window expiry disables evidence without manual refresh', (
    t,
  ) async {
    when(() => repo.enrollment(any())).thenAnswer(
      (_) async => merchantEvidence(
        expiry: DateTime.now().add(const Duration(milliseconds: 100)),
      ),
    );
    await mount(t);
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    await t.pump(const Duration(seconds: 1));
    await t.pumpAndSettle();
    expect(find.text('Setup window expired'), findsOneWidget);
    expect(find.byType(CheckboxListTile), findsNothing);
  });
  testWidgets('rules-version mismatch cannot be confirmed', (t) async {
    when(
      () => repo.enrollment(any()),
    ).thenAnswer((_) async => {...merchantEvidence(), 'rulesVersion': 2});
    await mount(t);
    expect(
      t.widget<CheckboxListTile>(find.byType(CheckboxListTile)).onChanged,
      isNull,
    );
  });
  testWidgets('passcode cancellation sends no merchant command', (t) async {
    await mount(t);
    await review(t);
    await confirm(t);
    expect(find.byType(EnterPasscodeScreen), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();
    expect(find.byType(EnterPasscodeScreen), findsNothing);
    expect(
      t
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Confirm merchant with passcode'),
          )
          .onPressed,
      isNotNull,
    );
  });
  testWidgets('binding sends only reviewed provider identity after passcode', (
    t,
  ) async {
    when(
      () => repo.command(
        'MERCHANT_BIND',
        '1234',
        cardId: 'card_1',
        currency: 'NGN',
        rulesVersion: 1,
        enrollmentId: 'enrollment-1',
        candidateId: 'candidate-1',
      ),
    ).thenAnswer((_) async => {'status': 'SUCCEEDED'});
    await mount(t);
    await review(t);
    await confirm(t);
    when(
      () => repo.enrollment(any()),
    ).thenAnswer((_) async => merchantEvidence(status: 'BOUND'));
    await completeFinanceConfirmation(t);
    verify(
      () => repo.command(
        'MERCHANT_BIND',
        '1234',
        cardId: 'card_1',
        currency: 'NGN',
        rulesVersion: 1,
        enrollmentId: 'enrollment-1',
        candidateId: 'candidate-1',
      ),
    ).called(1);
    expect(find.text('Merchant confirmed'), findsOneWidget);
  });
  testWidgets(
    'command failure requires read recovery instead of blind replay',
    (t) async {
      when(
        () => repo.command(
          'MERCHANT_BIND',
          '1234',
          cardId: 'card_1',
          currency: 'NGN',
          rulesVersion: 1,
          enrollmentId: 'enrollment-1',
          candidateId: 'candidate-1',
        ),
      ).thenThrow(StateError('uncertain'));
      await mount(t);
      await review(t);
      await confirm(t);
      await completeFinanceConfirmation(t);
      expect(find.byType(CheckboxListTile), findsNothing);
      expect(find.text('Refresh status'), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
    },
  );
  testWidgets('new setup trims name and sends current rules after passcode', (
    t,
  ) async {
    when(() => repo.enrollment(any())).thenAnswer(
      (_) async => merchantEvidence(status: 'NONE', candidates: false),
    );
    when(
      () => repo.command(
        'MERCHANT_ENROLL',
        '1234',
        cardId: 'card_1',
        currency: 'NGN',
        rulesVersion: 1,
        merchantLabel: 'Example Store',
      ),
    ).thenAnswer((_) async => {'status': 'SUCCEEDED'});
    await mount(t);
    await show(t, find.byType(TextField));
    await t.enterText(find.byType(TextField), '  Example Store  ');
    await t.pumpAndSettle();
    final f = find.widgetWithText(FilledButton, 'Start setup with passcode');
    await show(t, f);
    await t.tap(f);
    await t.pumpAndSettle();
    await completeFinanceConfirmation(t);
    verify(
      () => repo.command(
        'MERCHANT_ENROLL',
        '1234',
        cardId: 'card_1',
        currency: 'NGN',
        rulesVersion: 1,
        merchantLabel: 'Example Store',
      ),
    ).called(1);
  });
  testWidgets('unknown setup status exposes no actions', (t) async {
    when(
      () => repo.enrollment(any()),
    ).thenAnswer((_) async => merchantEvidence(status: 'UNKNOWN'));
    await mount(t);
    expect(find.text('Status unavailable'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });
  testWidgets('blocked card exposes no merchant actions', (t) async {
    when(() => repo.get(any())).thenAnswer(
      (_) async => merchantCard().copyWith(status: CardStatus.cancelled),
    );
    await mount(t);
    expect(find.text('Card unavailable'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });
}
