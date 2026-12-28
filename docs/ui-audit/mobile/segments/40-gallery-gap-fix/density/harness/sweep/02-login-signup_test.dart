import '../../../../39-consolidated-final-mobile-fix/harness/sweep/capture_fonts.dart';
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/data/auth_bloc.dart';
import 'package:bonde/features/auth/presentation/login_screen.dart';
import 'package:bonde/features/auth/presentation/sign_up_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import '../../../../../entry_audit_test.dart' as fonts;
import '../../../../02-login-signup/harness/login_screen_before.dart' as oldLogin;
import '../../../../02-login-signup/harness/sign_up_screen_before.dart' as oldSignup;

class MockAuth extends Mock implements AuthBloc {}
const output='/home/pappy-coder/Projects/bonde/Bonde-Mobile/docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/02-login-signup';
Future<void> snap(WidgetTester t,GlobalKey key,String name)async{
 await t.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:150));});
 await t.pumpAndSettle();
 final b=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
 await t.runAsync(()async{final i=await b.toImage(pixelRatio:1);final bytes=await i.toByteData(format:ui.ImageByteFormat.png);File('$output/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());i.dispose();});
 expect(t.takeException(),isNull);
}
void main(){ setUpAll(loadFallbackFont);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/02-login-signup/after').createSync(recursive:true);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/02-login-signup/before').createSync(recursive:true);
 const phase=String.fromEnvironment('PHASE',defaultValue:'before');
 final sizes=[('390x844',const Size(390,844),47.0,34.0,1.0),('320x568',const Size(320,568),20.0,0.0,1.0),('360x640-text150',const Size(360,640),24.0,24.0,1.5),('414x896',const Size(414,896),44.0,34.0,1.0),('430x932-text200',const Size(430,932),59.0,34.0,2.0),('568x320-landscape',const Size(568,320),0.0,24.0,1.0),('600x960-foldable',const Size(600,960),24.0,24.0,1.5),('320x568-text200',const Size(320,568),20.0,0.0,2.0),('844x390-notched',const Size(844,390),0.0,21.0,1.0)];
 for(final size in sizes){for(final screen in ['login','signup']){testWidgets('$phase $screen ${size.$1}',(t)async{
  await fonts.setup(t);t.view.physicalSize=size.$2;t.view.padding=FakeViewPadding(top:size.$3,bottom:size.$4,left:size.$1.endsWith('notched')?44:0,right:size.$1.endsWith('notched')?44:0);
  if(!getIt.isRegistered<UiFeedbackService>())getIt.registerSingleton<UiFeedbackService>(UiFeedbackService());
  final b=MockAuth();when(()=>b.state).thenReturn(const AuthInitial());when(()=>b.stream).thenAnswer((_)=>const Stream<AuthState>.empty());
  final key=GlobalKey();final router=GoRouter(initialLocation:'/',routes:[GoRoute(path:'/',builder:(_,__)=>screen=='login'?(phase=='before'?oldLogin.LoginScreen(bloc:b):LoginScreen(bloc:b)):(phase=='before'?oldSignup.SignUpScreen(bloc:b):SignUpScreen(bloc:b)))]);addTearDown(router.dispose);
  await t.pumpWidget(RepaintBoundary(key:key,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),scaffoldMessengerKey:AppGlobals.scaffoldMessengerKey,routerConfig:router,builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(size.$5)),child:child!))));
  await snap(t,key,'$phase/$screen-empty-${size.$1}');
  final fields=find.byType(TextField);if(screen=='signup')await t.enterText(fields.at(0),'Audit User');await t.enterText(fields.at(screen=='login'?0:1),'audit@example.com');await t.enterText(fields.last,'AuditPass!123');t.testTextInput.hide();FocusManager.instance.primaryFocus?.unfocus();await t.pumpAndSettle();
  if(screen=='signup'){await t.ensureVisible(find.byType(Checkbox));await t.tap(find.byType(Checkbox));await t.pumpAndSettle();}
  final scroll=find.byType(SingleChildScrollView).first;await t.drag(scroll,const Offset(0,1600));await t.pumpAndSettle();
  await snap(t,key,'$phase/$screen-filled-${size.$1}');
  if(size.$5>1||size.$2.height<700){final action=find.widgetWithText(FilledButton,screen=='login'?'Login':'Sign Up');await t.ensureVisible(action);await snap(t,key,'$phase/$screen-action-${size.$1}');}
  await t.pumpWidget(const SizedBox.shrink());AppGlobals.pendingAutoLogin=null;
 });}}
}
