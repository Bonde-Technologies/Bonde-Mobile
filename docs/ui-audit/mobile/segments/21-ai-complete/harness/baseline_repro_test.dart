import 'dart:async';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/passcode/data/passcode_repository.dart';
import 'package:bonde/features/passcode/presentation/enter_passcode_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import '../../../../../../test/helpers/asset_mock.dart';
import '../../../../../../test/helpers/passcode_entry_fakes.dart';
import 'before/lib/features/chats/data/chats_repository.dart';
import 'before/lib/features/chats/presentation/chat_cubit.dart';
import 'before/lib/features/chats/presentation/service_purchase_screen.dart';
class Repo extends Mock implements ChatsRepository {}
class Passcode extends Mock implements PasscodeRepository {}
void main(){
 test('reproduced baseline: failed billing is reported as zero credits',()async{
  final repo=Repo();when(repo.credits).thenThrow(StateError('offline'));
  final c=ChatCubit(repo);await c.refreshCredits();expect(c.state.remainingCredits,0);expect(c.state.error,isNotNull);await c.close();
 });
 testWidgets('reproduced baseline: service proof continues to payment behind another route',(t)async{
  mockImageAssets(t);final repo=Repo(), proof=Completer<Map<String,dynamic>>(), nav=GlobalKey<NavigatorState>();
  getIt.registerSingleton<PasscodeRepository>(Passcode());getIt.registerSingleton<BiometricService>(EntryBiometrics());addTearDown(getIt.reset);
  final q={'id':'quote-1','name':'Electricity','beneficiary':'123456','phone':'08000000001','amount':'1000.00','fee':'25.00','total':'1025.00','expiresAt':DateTime.now().add(const Duration(minutes:5)).toIso8601String()};
  final order={'id':'order-1','status':'SUCCEEDED'};
  when(()=>repo.recoverServiceOrder('quote-1')).thenAnswer((_)async=>null);
  when(()=>repo.serviceProof('quote-1','1234')).thenAnswer((_)=>proof.future);
  when(()=>repo.purchaseService('quote-1','fixture-proof','service_quote1')).thenAnswer((_)async=>order);
  when(()=>repo.serviceOrder('order-1')).thenAnswer((_)async=>order);
  await t.pumpWidget(MaterialApp(navigatorKey:nav,theme:BondeTheme.dark(),home:ServicePurchaseScreen(quote:q,repository:repo)));
  await t.pumpAndSettle();await t.ensureVisible(find.text('Approve and pay'));await t.tap(find.text('Approve and pay'));await t.pumpAndSettle();
  t.widget<EnterPasscodeScreen>(find.byType(EnterPasscodeScreen)).onValidated!('1234');await t.pump();await t.pump(const Duration(milliseconds:500));await t.pump();
  unawaited(nav.currentState!.push(MaterialPageRoute<void>(builder:(_)=>const Scaffold(body:Text('Cover')))));await t.pump();await t.pump(const Duration(milliseconds:400));
  proof.complete({'proof':'fixture-proof'});await t.pumpAndSettle();
  verify(()=>repo.purchaseService('quote-1','fixture-proof','service_quote1')).called(1);
  await t.pumpWidget(const SizedBox());
 });
}
