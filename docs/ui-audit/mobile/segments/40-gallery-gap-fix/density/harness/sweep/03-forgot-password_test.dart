import '../../../../39-consolidated-final-mobile-fix/harness/sweep/capture_fonts.dart';
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/data/auth_bloc.dart';
import 'package:bonde/features/auth/presentation/forgot_password_screen.dart';
import 'package:bonde/features/auth/presentation/forgot_password_otp_screen.dart';
import 'package:bonde/features/auth/presentation/set_new_password_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import '../../../../../entry_audit_test.dart' as fonts;
import '../../../../03-forgot-password/harness/forgot_password_screen_before.dart' as oldRequest;
import '../../../../03-forgot-password/harness/forgot_password_otp_screen_before.dart' as oldCode;
import '../../../../03-forgot-password/harness/set_new_password_screen_before.dart' as oldPassword;

class MockAuth extends Mock implements AuthBloc {}
final output='${Directory.current.path}/docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/03-forgot-password';
Future<void> snap(WidgetTester t,GlobalKey key,String name)async{
 await t.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:150));});
 await t.pumpAndSettle();
 final b=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
 await t.runAsync(()async{final i=await b.toImage(pixelRatio:1);final bytes=await i.toByteData(format:ui.ImageByteFormat.png);File('$output/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());i.dispose();});
 expect(t.takeException(),isNull);
}
void main(){ setUpAll(loadFallbackFont);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/03-forgot-password/after').createSync(recursive:true);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/03-forgot-password/before').createSync(recursive:true);
 const phase=String.fromEnvironment('PHASE',defaultValue:'before');
 final sizes=[('390x844',const Size(390,844),47.0,34.0,1.0),('320x568',const Size(320,568),20.0,0.0,1.0),('360x640-text150',const Size(360,640),24.0,24.0,1.5),('414x896',const Size(414,896),44.0,34.0,1.0),('430x932-text200',const Size(430,932),59.0,34.0,2.0),('568x320-landscape',const Size(568,320),0.0,24.0,1.0),('600x960-foldable',const Size(600,960),24.0,24.0,1.5),('320x568-text200',const Size(320,568),20.0,0.0,2.0),('844x390-notched',const Size(844,390),0.0,21.0,1.0)];
 for(final size in sizes){for(final screen in ['request','code','password']){testWidgets('$phase $screen ${size.$1}',(t)async{
  await fonts.setup(t);t.view.physicalSize=size.$2;t.view.padding=FakeViewPadding(top:size.$3,bottom:size.$4,left:size.$1.endsWith('notched')?44:0,right:size.$1.endsWith('notched')?44:0);
  if(!getIt.isRegistered<UiFeedbackService>())getIt.registerSingleton<UiFeedbackService>(UiFeedbackService());
  final b=MockAuth();when(()=>b.state).thenReturn(const AuthInitial());when(()=>b.stream).thenAnswer((_)=>const Stream<AuthState>.empty());
  final key=GlobalKey();final router=GoRouter(initialLocation:'/',routes:[GoRoute(path:'/',builder:(_,__){
    if(screen=='request')return phase=='before'?oldRequest.ForgotPasswordScreen(bloc:b):ForgotPasswordScreen(bloc:b);
    if(screen=='code')return phase=='before'?oldCode.ForgotPasswordOtpScreen(email:'audit@example.com',bloc:b):ForgotPasswordOtpScreen(email:'audit@example.com',bloc:b);
    return phase=='before'?oldPassword.SetNewPasswordScreen(resetToken:'offline-preview-ticket',bloc:b):SetNewPasswordScreen(resetToken:'offline-preview-ticket',bloc:b);
  })]);addTearDown(router.dispose);
  await t.pumpWidget(RepaintBoundary(key:key,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),scaffoldMessengerKey:AppGlobals.scaffoldMessengerKey,routerConfig:router,builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(size.$5)),child:child!))));
  await snap(t,key,'$phase/$screen-empty-${size.$1}');
  final fields=find.byType(TextField);
  if(screen=='request')await t.enterText(fields.first,'audit@example.com');
  if(screen=='password'){await t.enterText(fields.first,'AuditPass!123');await t.enterText(fields.last,'AuditPass!123');}
  if(screen=='code'){for(var i=0;i<3;i++){await t.enterText(fields.at(i),'820'[i]);}if(size.$1=='390x844'){FocusManager.instance.primaryFocus?.unfocus();await snap(t,key,'$phase/code-partial-390x844');}await t.enterText(fields.at(3),'1');}
  t.testTextInput.hide();FocusManager.instance.primaryFocus?.unfocus();await t.pumpAndSettle();
  final scroll=find.byType(SingleChildScrollView).first;await t.drag(scroll,const Offset(0,1600));await t.pumpAndSettle();
  await snap(t,key,'$phase/$screen-filled-${size.$1}');
  if(size.$5>1||size.$2.height<700){final action=find.widgetWithText(FilledButton,screen=='request'?'Send Code':screen=='code'?'Verify':'Change Password');await t.ensureVisible(action);await snap(t,key,'$phase/$screen-action-${size.$1}');}
  await t.pumpWidget(const SizedBox.shrink());AppGlobals.pendingAutoLogin=null;
 });}}
}
