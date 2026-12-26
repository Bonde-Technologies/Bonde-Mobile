import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import '../../../../../../test/helpers/kyc_entry_fakes.dart';
import '../../../../../../test/helpers/legacy_finance_fakes.dart';
import '../../../../../../test/helpers/passcode_entry_fakes.dart';
import '../../../../../../test/features/finance/kyc_entry_screen_test.dart'
    show enterKycBvn;
import 'kyc_entry_screen_before.dart' as old;
import 'finance_setup_screen_before.dart' as oldBank;

void main() {
  testWidgets(
    'archived BVN details ignore the profile name while only prefilling phone',
    (t) async {
      final repo = KycFixture()
        ..profileResult = {
          'id': 'entry-test',
          'emailVerified': true,
          'fullName': 'Ada Okoro',
          'phone': '+2348000000001',
        };
      final session = EntrySession(unlocked: true);
      addTearDown(session.close);
      final router = GoRouter(
        initialLocation: '/kyc',
        routes: [
          GoRoute(
            path: '/kyc',
            builder: (_, _) => old.KycEntryScreen(repository: repo),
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
      expect(
        t
            .widget<TextFormField>(find.byKey(const ValueKey('kyc-firstName')))
            .controller!
            .text,
        isEmpty,
      );
      expect(
        t
            .widget<TextFormField>(find.byKey(const ValueKey('kyc-lastName')))
            .controller!
            .text,
        isEmpty,
      );
      expect(
        t
            .widget<TextFormField>(find.byKey(const ValueKey('kyc-phone')))
            .controller!
            .text,
        '+2348000000001',
      );
    },
  );
  testWidgets('archived Banking opens its own all-in-one bank form', (t) async {
    final repo = LegacyFinanceFixture();
    final session = EntrySession(unlocked: true, id: 'owner');
    addTearDown(session.close);
    await t.pumpWidget(
      BlocProvider<SessionCubit>.value(
        value: session.cubit,
        child: MaterialApp(
          theme: BondeTheme.dark(),
          home: oldBank.FinanceSetupScreen(repository: repo),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Complete banking verification'));
    await t.pumpAndSettle();
    expect(find.text('Identity & bank setup'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('identity-identityNumber')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('kyc-bvn')), findsNothing);
    expect(repo.starts, 0);
  });
}
