import 'dart:async';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/finance/finance_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../../../../../test/helpers/kyc_entry_fakes.dart';
import '../../../../../../test/features/finance/flutterwave_test.dart' as legacy;
import 'finance_setup_screen_before.dart' as old;

class LegacyRaceRepo extends legacy.BankRepository {
  LegacyRaceRepo():super(KycApiMock());
  final phoneGate=Completer<void>();
  int phoneWrites=0;
  @override Future<Map<String,dynamic>> profile()async=>{'phone':'+2348000000002'};
  @override Future<void> updatePhone(String phone)async {phoneWrites++;await phoneGate.future;}
}
void main(){
 testWidgets('archived identity form starts bank setup after owner disposal during phone update',(t)async{
  final repo=LegacyRaceRepo();
  await t.pumpWidget(MaterialApp(theme:BondeTheme.dark(),home:old.FinanceSetupScreen(repository:repo,openConsent:(_)async=>true)));await t.pumpAndSettle();
  await t.tap(find.text('Complete banking verification'));await t.pumpAndSettle();
  for(final f in {'phone':'+2348000000001','firstName':'Fixture','lastName':'Tester','dob':'1990-01-01','identityNumber':'00000000001','line1':'Fixture Street','city':'Lagos','state':'Lagos','postalCode':'100001'}.entries){t.widget<TextFormField>(find.byKey(ValueKey('identity-${f.key}'))).controller!.text=f.value;}
  final box=find.byType(Checkbox);await t.ensureVisible(box);await t.pumpAndSettle();await t.tap(box);await t.pump();
  final action=find.text('Continue verification');await t.ensureVisible(action);await t.pumpAndSettle();await t.tap(action);await t.pumpAndSettle();expect(repo.phoneWrites,1);expect(repo.starts,0);
  await t.pumpWidget(const SizedBox());repo.phoneGate.complete();await t.pumpAndSettle();expect(repo.starts,1);
 });
}
