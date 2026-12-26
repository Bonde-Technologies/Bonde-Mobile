import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/finance/finance_setup_screen.dart';
import 'package:bonde/features/finance/identity_details_fields.dart';
import 'package:bonde/features/finance/kyc_entry_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/finance_owner_fixture.dart';
import '../../helpers/legacy_finance_fakes.dart';
import 'kyc_entry_screen_test.dart' show enterKycBvn;
import 'legacy_banking_handoff_test.dart'
    show fillLegacyIdentity, bankingSubmit;

void main() {
  Future<LegacyFinanceFixture> pump(WidgetTester t, {bool card = false}) async {
    final repo = LegacyFinanceFixture()
      ..bankStatus = card ? 'READY' : 'PENDING'
      ..profileResult = {
        'id': 'owner',
        'emailVerified': true,
        'fullName': 'Ada Chika Okoro',
        'phone': '+2348000000001',
      };
    await t.pumpWidget(
      ownedFinance(
        MaterialApp(
          theme: BondeTheme.dark(),
          home: FinanceSetupScreen(repository: repo),
        ),
        id: 'owner',
      ),
    );
    await t.pumpAndSettle();
    await t.tap(
      find.text(card ? 'Complete card setup' : 'Complete banking verification'),
    );
    await t.pumpAndSettle();
    return repo;
  }

  String field(WidgetTester t, String key) =>
      t.widget<TextFormField>(find.byKey(ValueKey(key))).controller!.text;

  testWidgets(
    'Banking entry uses the existing BVN journey without a duplicate bank form',
    (t) async {
      final repo = await pump(t);
      expect(find.byType(KycEntryScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('kyc-bvn')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('legacy-identity-scroll')),
        findsNothing,
      );
      expect(find.text('NIN'), findsOneWidget);
      expect(repo.starts, 0);
    },
  );
  testWidgets(
    'profile suggestions prefill editable names and phone without inferring identity or address',
    (t) async {
      final repo = await pump(t);
      await enterKycBvn(t);
      expect(field(t, 'kyc-firstName'), 'Ada');
      expect(field(t, 'kyc-lastName'), 'Chika Okoro');
      expect(field(t, 'kyc-phone'), '+2348000000001');
      for (final name in ['dob', 'line1', 'city', 'state', 'postalCode']) {
        expect(field(t, 'kyc-$name'), isEmpty);
      }
      expect(
        t
            .widget<CheckboxListTile>(find.byKey(const ValueKey('kyc-consent')))
            .value,
        isFalse,
      );
      expect(repo.starts, 0);
    },
  );
  testWidgets(
    'edited legal names survive identifier Back and Continue without profile overwrite',
    (t) async {
      await pump(t);
      await enterKycBvn(t);
      await t.enterText(
        find.byKey(const ValueKey('kyc-firstName')),
        'Ada Chika',
      );
      await t.enterText(find.byKey(const ValueKey('kyc-lastName')), 'Okoro');
      await t.tap(find.byKey(const ValueKey('kyc-back')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('kyc-continue')));
      await t.pumpAndSettle();
      expect(field(t, 'kyc-firstName'), 'Ada Chika');
      expect(field(t, 'kyc-lastName'), 'Okoro');
    },
  );
  testWidgets(
    'bank receipt returns to its caller and refreshes without Home or duplicate initiation',
    (t) async {
      final repo = await pump(t);
      await fillLegacyIdentity(t);
      await t.tap(bankingSubmit());
      await t.pumpAndSettle();
      expect(find.text('Back to home'), findsNothing);
      expect(repo.starts, 1);
      await t.ensureVisible(find.byKey(const ValueKey('kyc-receipt-home')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('kyc-receipt-home')));
      await t.pump();
      expect(find.byType(KycEntryScreen), findsOneWidget);
      await t.pumpAndSettle();
      expect(find.byType(KycEntryScreen), findsNothing);
      expect(find.text('Verification processing'), findsOneWidget);
      expect(repo.starts, 1);
    },
  );
  testWidgets(
    'cardholder uses the shared design and profile suggestions but requires its existing identity proof',
    (t) async {
      final repo = await pump(t, card: true);
      expect(find.byType(IdentityDetailsFields), findsOneWidget);
      expect(find.byType(KycEntryScreen), findsNothing);
      expect(field(t, 'identity-firstName'), 'Ada');
      expect(field(t, 'identity-lastName'), 'Chika Okoro');
      expect(field(t, 'identity-phone'), '+2348000000001');
      expect(field(t, 'identity-identityNumber'), isEmpty);
      expect(field(t, 'identity-dob'), isEmpty);
      expect(find.byType(CheckboxListTile), findsNothing);
      await t.tap(bankingSubmit());
      await t.pumpAndSettle();
      expect(repo.cardStarts, 0);
      expect(repo.starts, 0);
      await fillLegacyIdentity(t);
      await t.tap(bankingSubmit());
      await t.pumpAndSettle();
      expect(repo.cardStarts, 1);
      expect(repo.starts, 0);
      expect(repo.bodies.single['identityType'], 'BVN');
      expect(repo.bodies.single.containsKey('consent'), isFalse);
    },
  );
  test(
    'single names and missing profile values do not invent legal names or replace edits',
    () {
      final fields = {
        for (final k in ['firstName', 'lastName', 'phone', 'dob', 'line1'])
          k: TextEditingController(),
      };
      addTearDown(() {
        for (final f in fields.values) {
          f.dispose();
        }
      });
      prefillIdentityProfile(fields, {
        'fullName': 'Prince',
        'phone': null,
        'dob': '1990-01-01',
        'line1': 'A delivery address',
      });
      expect(fields.values.every((f) => f.text.isEmpty), isTrue);
      fields['firstName']!.text = 'Reviewed';
      prefillIdentityProfile(fields, {
        'fullName': 'Ada Okoro',
        'phone': '+2348000000001',
      });
      expect(fields['firstName']!.text, 'Reviewed');
      expect(fields['lastName']!.text, 'Okoro');
      expect(fields['dob']!.text, isEmpty);
      expect(fields['line1']!.text, isEmpty);
    },
  );
}
