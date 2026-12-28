import '../../../../39-consolidated-final-mobile-fix/harness/sweep/capture_fonts.dart';
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/data/auth_bloc.dart';
import 'package:bonde/features/auth/presentation/phone_verification_screen.dart';
import 'package:bonde/features/auth/presentation/verify_email_screen.dart';
import 'package:bonde/features/auth/presentation/phone_otp_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import '../../../../../entry_audit_test.dart' as fonts;
import '../../../../04-email-phone-verification/harness/phone_verification_screen_before.dart' as oldRequest;
import '../../../../04-email-phone-verification/harness/verify_email_screen_before.dart' as oldCode;
import '../../../../04-email-phone-verification/harness/phone_otp_screen_before.dart' as oldPhone;

class MockAuth extends Mock implements AuthBloc {}
final output='${Directory.current.path}/docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/04-email-phone-verification';
Future<void> snap(WidgetTester t,GlobalKey key,String name)async{
 await t.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:150));});
 await t.pumpAndSettle();
 final b=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
 await t.runAsync(()async{final i=await b.toImage(pixelRatio:1);final bytes=await i.toByteData(format:ui.ImageByteFormat.png);File('$output/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());i.dispose();});
 expect(t.takeException(),isNull);
}
void main(){ setUpAll(loadFallbackFont);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/04-email-phone-verification/after').createSync(recursive:true);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/04-email-phone-verification/before').createSync(recursive:true);
 const phase=String.fromEnvironment('PHASE',defaultValue:'before');
 final sizes=[('390x844',const Size(390,844),47.0,34.0,1.0),('320x568',const Size(320,568),20.0,0.0,1.0),('360x640-text150',const Size(360,640),24.0,24.0,1.5),('414x896',const Size(414,896),44.0,34.0,1.0),('430x932-text200',const Size(430,932),59.0,34.0,2.0),('568x320-landscape',const Size(568,320),0.0,24.0,1.0),('600x960-foldable',const Size(600,960),24.0,24.0,1.5),('320x568-text200',const Size(320,568),20.0,0.0,2.0),('844x390-notched',const Size(844,390),0.0,21.0,1.0)];
 for(final size in sizes){for(final screen in ['phone','email','sms']){testWidgets('$phase $screen ${size.$1}',(t)async{
  await fonts.setup(t);t.view.physicalSize=size.$2;t.view.padding=FakeViewPadding(top:size.$3,bottom:size.$4,left:size.$1.endsWith('notched')?44:0,right:size.$1.endsWith('notched')?44:0);
  if(!getIt.isRegistered<UiFeedbackService>())getIt.registerSingleton<UiFeedbackService>(UiFeedbackService());
  final b=MockAuth();when(()=>b.state).thenReturn(const AuthInitial());when(()=>b.hasActiveSession).thenReturn(false);when(()=>b.stream).thenAnswer((_)=>const Stream<AuthState>.empty());
  final key=GlobalKey();final router=GoRouter(initialLocation:'/',routes:[GoRoute(path:'/',builder:(_,__){
    if(screen=='phone')return phase=='before'?oldRequest.PhoneVerificationScreen(bloc:b):PhoneVerificationScreen(bloc:b);
    if(screen=='email')return phase=='before'?oldCode.VerifyEmailScreen(email:'audit@example.com',registrationToken:'offline-registration-ticket',bloc:b):VerifyEmailScreen(email:'audit@example.com',registrationToken:'offline-registration-ticket',bloc:b);
    return phase=='before'?oldPhone.PhoneOtpScreen(phone:'+2348123456789',bloc:b):PhoneOtpScreen(phone:'+2348123456789',bloc:b);
  })]);addTearDown(router.dispose);
  await t.pumpWidget(RepaintBoundary(key:key,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),scaffoldMessengerKey:AppGlobals.scaffoldMessengerKey,routerConfig:router,builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(size.$5)),child:child!))));
  await snap(t,key,'$phase/$screen-empty-${size.$1}');
  final fields=find.byType(TextField);
  if(screen=='phone')await t.enterText(fields.first,'+2348123456789');
  else {final digits=screen=='email'?'8201':'820156';for(var i=0;i<3;i++){await t.enterText(fields.at(i),digits[i]);}if(size.$1=='390x844'){FocusManager.instance.primaryFocus?.unfocus();await snap(t,key,'$phase/$screen-partial-390x844');}for(var i=3;i<digits.length;i++){await t.enterText(fields.at(i),digits[i]);}}
  t.testTextInput.hide();FocusManager.instance.primaryFocus?.unfocus();await t.pumpAndSettle();
  final scroll=find.byType(SingleChildScrollView).first;await t.drag(scroll,const Offset(0,1600));await t.pumpAndSettle();
  await snap(t,key,'$phase/$screen-filled-${size.$1}');
  if(size.$5>1||size.$2.height<700){final action=find.widgetWithText(FilledButton,screen=='phone'?'Send Code':'Verify');await t.ensureVisible(action);await snap(t,key,'$phase/$screen-action-${size.$1}');}
  await t.pumpWidget(const SizedBox.shrink());AppGlobals.pendingAutoLogin=null;
 });}}
 testWidgets('$phase email token unavailable', (t) async {
  await fonts.setup(t);
  if(!getIt.isRegistered<UiFeedbackService>())getIt.registerSingleton<UiFeedbackService>(UiFeedbackService());
  final states=StreamController<AuthState>.broadcast();final b=MockAuth();
  when(()=>b.state).thenReturn(const AuthInitial());when(()=>b.stream).thenAnswer((_)=>states.stream);when(()=>b.hasActiveSession).thenReturn(false);
  final key=GlobalKey();final router=GoRouter(initialLocation:'/',routes:[GoRoute(path:'/',builder:(_,__)=>phase=='before'?oldCode.VerifyEmailScreen(bloc:b,email:'audit@example.com'):VerifyEmailScreen(bloc:b,email:'audit@example.com',clock:t.binding.clock.now))]);
  await t.pumpWidget(RepaintBoundary(key:key,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),scaffoldMessengerKey:AppGlobals.scaffoldMessengerKey,routerConfig:router)));
  await t.pumpAndSettle();states.add(const AuthFailure('Could not prepare email verification. Please request a new code.'));await t.pump();await t.pumpAndSettle();
  final fields=find.byType(TextField);for(var i=0;i<4;i++){final field=t.widget<TextField>(fields.at(i));field.controller!.text='8201'[i];field.onChanged!('8201'[i]);}
  FocusManager.instance.primaryFocus?.unfocus();await t.pumpAndSettle();
  await snap(t,key,'$phase/email-unavailable-390x844');
  final button=t.widget<FilledButton>(find.widgetWithText(FilledButton,'Verify'));
  expect(button.onPressed==null,phase=='after');
  await t.pumpWidget(const SizedBox.shrink());router.dispose();await states.close();
 });

}
