import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/features/passcode/data/passcode_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../../../../../test/helpers/passcode_entry_fakes.dart';
import '../../../../../../test/helpers/asset_mock.dart';
import 'enter_passcode_screen_before.dart' as old;
import 'passcode_repository_before.dart' as oldRepo;
void main(){
 testWidgets('baseline native scan ignores disabled preference and sends an empty PIN callback',(t)async {
  mockImageAssets(t);t.view.physicalSize=const Size(390,844);t.view.devicePixelRatio=1;addTearDown(t.view.reset);
  final api=EntryApi();final bio=EntryBiometrics()..enabled=false;final delivered=<String>[];
  getIt.registerSingleton<PasscodeRepository>(PasscodeRepository(api));getIt.registerSingleton<BiometricService>(bio);getIt.registerSingleton<UiFeedbackService>(UiFeedbackService());addTearDown(getIt.reset);addTearDown(bio.finish);
  await t.pumpWidget(MaterialApp(home:old.EnterPasscodeScreen(onValidated:(code)=>delivered.add(code))));await t.pump();
  final scan=find.byKey(const ValueKey('passcode-scan-button'));await t.ensureVisible(scan);await t.tap(scan);await t.pump();bio.complete();await t.pump();await t.pump(const Duration(milliseconds:700));
  expect(bio.reads,0);expect(bio.checks,0);expect(delivered,['']);expect(api.paths,isEmpty);await t.pumpWidget(const SizedBox());
 });
 test('baseline validation accepts an explicitly false200 response',()async {
  final api=EntryApi()..result=<String,dynamic>{'valid':false};
  await oldRepo.PasscodeRepository(api).validate('2468');
  expect(api.paths,['/passcode/validate']);
 });
 testWidgets('baseline success timer after background still calls its owner',(t)async {
  mockImageAssets(t);t.view.physicalSize=const Size(390,844);t.view.devicePixelRatio=1;addTearDown(t.view.reset);
  final api=EntryApi();final bio=EntryBiometrics();final delivered=<String>[];
  getIt.registerSingleton<PasscodeRepository>(PasscodeRepository(api));getIt.registerSingleton<BiometricService>(bio);getIt.registerSingleton<UiFeedbackService>(UiFeedbackService());addTearDown(getIt.reset);
  await t.pumpWidget(MaterialApp(home:old.EnterPasscodeScreen(onValidated:(code)=>delivered.add(code))));await t.pump();
  for(final d in '2468'.split('')){await t.ensureVisible(find.text(d));await t.tap(find.text(d));await t.pump();}
  t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);await t.pump(const Duration(milliseconds:700));
  expect(delivered,['2468']);t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);await t.pumpWidget(const SizedBox());
 });
}
