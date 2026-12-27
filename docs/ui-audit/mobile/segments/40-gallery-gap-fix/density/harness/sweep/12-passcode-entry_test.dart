import '../../../../39-consolidated-final-mobile-fix/harness/sweep/capture_fonts.dart';
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/passcode/data/passcode_repository.dart';
import 'package:bonde/features/passcode/presentation/enter_passcode_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import '../../../../../../../../test/helpers/passcode_entry_fakes.dart';
import '../../../../../entry_audit_test.dart' as fonts;
import '../../../../12-passcode-entry/harness/enter_passcode_screen_before.dart' as old;
const phase=String.fromEnvironment('PHASE',defaultValue:'before');
final output='${Directory.current.path}/docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/12-passcode-entry';
Future<void> snap(WidgetTester t,GlobalKey key,String name)async {
 await t.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:100));});await t.pump();
 final boundary=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
 await t.runAsync(()async{final image=await boundary.toImage(pixelRatio:1);final bytes=await image.toByteData(format:ui.ImageByteFormat.png);File('$output/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());image.dispose();});expect(t.takeException(),isNull);
}
void main(){ setUpAll(loadFallbackFont);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/12-passcode-entry/after').createSync(recursive:true);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/12-passcode-entry/before').createSync(recursive:true);
 final sizes=[('390x844',const Size(390,844),47.0,34.0,1.0),('320x568',const Size(320,568),20.0,0.0,1.0),('360x640-text150',const Size(360,640),24.0,24.0,1.5),('414x896',const Size(414,896),44.0,34.0,1.0),('430x932-text200',const Size(430,932),59.0,34.0,2.0),('568x320-landscape',const Size(568,320),0.0,24.0,1.0),('600x960-foldable',const Size(600,960),24.0,24.0,1.5),('320x568-text200',const Size(320,568),20.0,0.0,2.0),('844x390-notched',const Size(844,390),0.0,21.0,1.0),('844x390-notched-text200',const Size(844,390),0.0,21.0,2.0)];
 for(final size in sizes){for(final scene in ['session-empty','session-partial','pin-only','incorrect','locked','checking','success','native-canceled','native-unavailable']){testWidgets('$phase $scene ${size.$1}',(t)async{
 await fonts.setup(t);await (FontLoader('Inter')..addFont(rootBundle.load('assets/fonts/Inter-Variable.ttf'))).load();t.view.physicalSize=size.$2;t.view.padding=FakeViewPadding(top:size.$3,bottom:size.$4,left:size.$1.contains('notched')?44:0,right:size.$1.contains('notched')?44:0);
 final pinOnly=scene=='pin-only';final api=EntryApi();final bio=EntryBiometrics();final session=EntrySession(unlocked:pinOnly);
 if(scene=='native-unavailable')bio.available=false;
 final delivered=<String>[];
 getIt.registerSingleton<PasscodeRepository>(PasscodeRepository(api));getIt.registerSingleton<BiometricService>(bio);getIt.registerSingleton<UiFeedbackService>(UiFeedbackService());addTearDown(getIt.reset);addTearDown(session.close);addTearDown(bio.finish);
 final reason=pinOnly?'Enter your passcode to confirm this financial action':'Enter your passcode to unlock Bonde';
 final router=GoRouter(initialLocation:AppRoutes.enterPasscode,routes:[GoRoute(path:AppRoutes.enterPasscode,builder:(_,_)=>phase=='before'?old.EnterPasscodeScreen(reason:reason,allowBiometrics:!pinOnly,onValidated:pinOnly?(code)=>delivered.add(code):null):EnterPasscodeScreen(reason:reason,allowBiometrics:!pinOnly,onValidated:pinOnly?(code)=>delivered.add(code):null)),GoRoute(path:AppRoutes.home,builder:(_,_)=>const Scaffold(body:Text('HOME')))]);addTearDown(router.dispose);final key=GlobalKey();
 await t.pumpWidget(BlocProvider<SessionCubit>.value(value:session.cubit,child:RepaintBoundary(key:key,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),scaffoldMessengerKey:AppGlobals.scaffoldMessengerKey,routerConfig:router,builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(size.$5)),child:child!)))));await t.pump(const Duration(milliseconds:150));await t.pump();
 Future<void> digits(String value)async{for(final d in value.split('')){final f=phase=='before'?find.text(d):find.byKey(ValueKey('passcode-entry-key-$d'));await t.ensureVisible(f);await t.tap(f);await t.pump();}}
 if(['session-partial','pin-only'].contains(scene))await digits('246');
 if(scene=='incorrect')api.error=const ApiFailure(kind:FailureKind.unauthorized,statusCode:401,code:'PASSCODE_INVALID',message:'Invalid passcode');
 if(scene=='locked')api.error=const ApiFailure(kind:FailureKind.unauthorized,statusCode:401,code:'PASSCODE_LOCKED',message:'Too many failed attempts. Passcode locked for5 minutes');
 if(scene=='checking')api.gate=Completer<void>();
 if(['incorrect','locked','checking','success'].contains(scene))await digits('2468');
 if(scene=='native-canceled'){
  final scan=find.byKey(const ValueKey('passcode-scan-button'));await t.ensureVisible(scan);await t.tap(scan);await t.pump();bio.complete(BiometricIssue.canceled);await t.pump();
 }
 await t.pump(const Duration(milliseconds:150));
 final scroll=phase=='after'?find.byKey(const ValueKey('passcode-entry-scroll')):find.byType(SingleChildScrollView).first;
 final state=t.state<ScrollableState>(find.descendant(of:scroll,matching:find.byType(Scrollable)).first);state.position.jumpTo(0);await t.pump();
 await snap(t,key,'$phase/$scene-top-${size.$1}');
 final action=phase=='before'?find.byIcon(Icons.backspace_outlined):scene=='locked'?find.text('Try Again'):scene=='native-unavailable'?find.text('Check Biometrics'):find.byKey(const ValueKey('passcode-entry-key-delete'));
 await t.ensureVisible(action);await t.pump();await snap(t,key,'$phase/$scene-action-${size.$1}');if(phase=='after')expect(action.hitTestable(),findsOneWidget);
 expect(delivered,isEmpty);expect(session.unlocks,0);if(pinOnly)expect(bio.replies,isEmpty);
 await t.pumpWidget(const SizedBox());api.gate?.complete();await t.pump();
 });}}
}
