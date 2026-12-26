import 'dart:async';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import '../../../../../../test/helpers/kyc_entry_fakes.dart';
import '../../../../../../test/helpers/legacy_finance_fakes.dart';
import '../../../../../../test/features/finance/legacy_banking_handoff_test.dart' as flow;
import 'finance_setup_screen_before.dart' as old;
void main(){
 testWidgets('archived phone completion starts banking after presenter disposal',(t)async{
  final repo=LegacyFinanceFixture()..phoneGate=Completer<void>();
  await t.pumpWidget(MaterialApp(theme:BondeTheme.dark(),home:old.FinanceSetupScreen(repository:repo,openConsent:(_)async=>true)));await t.pumpAndSettle();await t.tap(find.text('Complete banking verification'));await t.pumpAndSettle();await flow.fillLegacyIdentity(t,changePhone:true);
  final submit=find.text('Continue verification');await t.ensureVisible(submit);await t.pumpAndSettle();await t.tap(submit);await t.pumpAndSettle();expect(repo.phones,1);expect(repo.starts,0);await t.pumpWidget(const SizedBox());repo.phoneGate!.complete();await t.pumpAndSettle();expect(repo.starts,1);
 });
 testWidgets('archived ready result resumes a caller after its context was disposed',(t)async{
  final api=KycApiMock();getIt.registerSingleton<ApiClient>(api);addTearDown(getIt.reset);final gate=Completer<Response<Map<String,dynamic>>>();when(()=>api.get<Map<String,dynamic>>('/finance/overview')).thenAnswer((_)=>gate.future);var continued=0;
  await t.pumpWidget(MaterialApp(home:Builder(builder:(context)=>Scaffold(body:TextButton(onPressed:()async{if(await old.ensureFinanceReady(context,bankingOnly:true))continued++;},child:const Text('START'))))));await t.tap(find.text('START'));await t.pump();await t.pumpWidget(const SizedBox());gate.complete(Response(requestOptions:RequestOptions(path:'fixture'),data:{'userId':'owner','customer':{'bankStatus':'READY','status':'READY'}}));await t.pumpAndSettle();expect(continued,1);
 });
}
