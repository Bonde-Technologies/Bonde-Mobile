import 'package:bonde/core/theme/app_theme.dart';
import 'entry_audit_test.dart' as entry;
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/features/finance/finance_repository.dart';
import 'package:bonde/features/finance/finance_setup_screen.dart';
import 'package:bonde/features/profile/presentation/hosted_checkout_screen.dart';
import 'package:bonde/features/wallet/data/wallet_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockApi extends Mock implements ApiClient {}

class BankRepository extends FinanceRepository {
  BankRepository(super.api);
  Map<String, dynamic>? submitted;
  String status = 'PENDING';
  bool completeOnRefresh = false;
  bool reject = false;
  int reconciles = 0;
  int starts = 0;
  static const consentUrl =
      'https://nibss-bvn-consent-management.myflutterwave.com/cms/test';
  @override
  Future<Map<String, dynamic>> bankConsent() async => {
    'processing': true,
    'consentUrl': consentUrl,
  };
  @override
  Future<Map<String, dynamic>> overview() async => {
    'userId': 'test',
    'capabilities': {
      'bankingProvider': 'flutterwave',
      'bankingConfigured': true,
      'configured': false,
    },
    'customer': {'bankStatus': status},
  };
  @override
  Future<List<Map<String, dynamic>>> list(String resource) async =>
      resource == 'banks'
      ? [
          {'name': 'Test Bank', 'code': '044'},
        ]
      : [];
  @override
  Future<Map<String, dynamic>?> pending() async => null;
  @override
  Future<Map<String, dynamic>> profile() async => {'phone': '+2348000000001'};
  @override
  Future<Map<String, dynamic>> post(
    String resource,
    Map<String, dynamic> body,
  ) async {
    if (resource == 'identity/reconcile') {
      reconciles++;
      if (completeOnRefresh) status = 'READY';
      return {'reconciled': completeOnRefresh};
    }
    expect(resource, 'identity/bank/flutterwave');
    starts++;
    if (reject) {
      throw const ApiFailure(
        kind: FailureKind.server,
        message: 'Flutterwave could not accept BVN verification.',
      );
    }
    submitted = body;
    status = 'PROCESSING';
    return {'processing': true, 'consentUrl': consentUrl};
  }
}

Future<void> selectIdentityDob(WidgetTester tester) async {
  final field = find.byKey(const ValueKey('identity-dob'));
  await tester.ensureVisible(field);
  await tester.tap(field);
  await tester.pumpAndSettle();
  expect(find.byType(DatePickerDialog), findsOneWidget);
  await tester.scrollUntilVisible(
    find.text('1990'),
    -300,
    scrollable: find.descendant(
      of: find.byType(YearPicker),
      matching: find.byType(Scrollable),
    ),
  );
  await tester.tap(find.text('1990'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('1').last);
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

Future<void> submitIdentity(WidgetTester tester) async {
  await tester.tap(find.text('Complete banking verification'));
  await tester.pumpAndSettle();
  for (final entry in {
    'firstName': 'Nibby',
    'lastName': 'Certifier',
    'identityNumber': '22222223883',
    'line1': 'Fixture Street',
    'city': 'Lagos',
    'state': 'Lagos',
    'postalCode': '100001',
  }.entries) {
    final field = find.byKey(ValueKey('identity-${entry.key}'));
    await tester.ensureVisible(field);
    await tester.enterText(field, entry.value);
  }
  tester.testTextInput.hide();
  await tester.pumpAndSettle();
  await selectIdentityDob(tester);
  final consent = find.byType(CheckboxListTile);
  await tester.ensureVisible(consent);
  await tester.tap(consent);
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Continue verification'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Continue verification'));
  await tester.pumpAndSettle();
}


class AuditBankRepository extends BankRepository {
  AuditBankRepository():super(MockApi());
  bool fullyReady=false;
  @override
  Future<Map<String,dynamic>> overview() async {
    final data=await super.overview();
    if(fullyReady) data['customer']={'bankStatus':'READY','sudoStatus':'READY','status':'READY'};
    return data;
  }
}
void main() {
 testWidgets('KYC initial screen and scrollable identity form captures', (tester) async {
  await entry.setup(tester);
  final key=GlobalKey(); final repo=AuditBankRepository();
  await tester.pumpWidget(RepaintBoundary(key:key,child:MaterialApp(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),home:FinanceSetupScreen(repository:repo,openConsent:(_)async=>true))));
  await entry.capture(tester,key,'kyc-required');
  await tester.tap(find.text('Complete banking verification')); await tester.pumpAndSettle();
  expect(find.byType(TextFormField),findsNWidgets(9));
  expect(find.text('NIN number'),findsNothing);
  await entry.capture(tester,key,'kyc-form-top');
  await tester.ensureVisible(find.text('Continue verification')); await tester.pumpAndSettle();
  await entry.capture(tester,key,'kyc-form-bottom');
  expect(repo.starts,0);
 });
 for(final status in ['PROCESSING','REVIEW','READY']) {
 testWidgets('KYC status capture $status', (tester) async {
  await entry.setup(tester);
  final key=GlobalKey(); final repo=AuditBankRepository()..status=status..fullyReady=(status=='READY');
  await tester.pumpWidget(RepaintBoundary(key:key,child:MaterialApp(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),home:FinanceSetupScreen(repository:repo,openConsent:(_)async=>true))));
  await entry.capture(tester,key,'kyc-${status.toLowerCase()}');
  expect(find.text('Document submitted'),findsNothing);
  expect(find.text('Back to home'),findsNothing);
  expect(repo.starts,0);
 });
 }
}
