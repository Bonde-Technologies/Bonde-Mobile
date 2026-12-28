import 'dart:io';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/biometrics/presentation/widgets/biometric_scan_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../../../test/helpers/biometric_prompt_fakes.dart';
import '../../../entry_audit_test.dart' as fonts;
import 'biometric_scan_screen_before.dart' as old;
final output='${Directory.current.path}/docs/ui-audit/mobile/segments/09-biometrics-prompt';
Future<void> snap(WidgetTester t,GlobalKey key,String name)async{
 await t.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:150));});await t.pump();
 final b=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
 await t.runAsync(()async{final i=await b.toImage(pixelRatio:1);final data=await i.toByteData(format:ui.ImageByteFormat.png);File('$output/$name.png').writeAsBytesSync(data!.buffer.asUint8List());i.dispose();});expect(t.takeException(),isNull);
}
void main(){
 const phase=String.fromEnvironment('PHASE',defaultValue:'before');
 final sizes=[('390x844',const Size(390,844),47.0,34.0,1.0),('320x568',const Size(320,568),20.0,0.0,1.0),('360x640-text150',const Size(360,640),24.0,24.0,1.5),('414x896',const Size(414,896),44.0,34.0,1.0),('430x932-text200',const Size(430,932),59.0,34.0,2.0),('568x320-landscape',const Size(568,320),0.0,24.0,1.0),('600x960-foldable',const Size(600,960),24.0,24.0,1.5),('320x568-text200',const Size(320,568),20.0,0.0,2.0),('844x390-notched',const Size(844,390),0.0,21.0,1.0),('844x390-notched-text200',const Size(844,390),0.0,21.0,2.0)];
 for(final size in sizes){for(final method in ['face','fingerprint','device']){for(final scene in ['launch','canceled','background']){testWidgets('$phase $method $scene ${size.$1}',(t)async{
 SharedPreferences.setMockInitialValues({});await fonts.setup(t);await (FontLoader('Inter')..addFont(Future.value(ByteData.sublistView(File('assets/fonts/Inter-Variable.ttf').readAsBytesSync())))).load();t.view.physicalSize=size.$2;t.view.padding=FakeViewPadding(top:size.$3,bottom:size.$4,left:size.$1.contains('notched')?44:0,right:size.$1.contains('notched')?44:0);
 final service=PromptTestService();final api=promptApi();final key=GlobalKey();
 final router=GoRouter(initialLocation:'/scan',routes:[GoRoute(path:'/scan',builder:(_,_)=>phase=='before'?old.BiometricScanScreen(method:old.BiometricScanMethod.values.byName(method),biometricService:service,apiClient:api):BiometricScanScreen(method:BiometricScanMethod.values.byName(method),biometricService:service,apiClient:api)),GoRoute(path:AppRoutes.biometrics,builder:(_,_)=>const Scaffold(body:Text('SETUP'))),GoRoute(path:AppRoutes.home,builder:(_,_)=>const Scaffold(body:Text('HOME')))]);addTearDown(router.dispose);
 await t.pumpWidget(RepaintBoundary(key:key,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),routerConfig:router,builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(size.$5)),child:child!))));await t.pump(const Duration(milliseconds:300));await t.pump();
 if(scene=='launch'){expect(service.prompts,phase=='before'?0:1);}
 else {
  await t.pump(const Duration(seconds:3));await t.pump();expect(service.prompts,1);
  if(scene=='background'){
   t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);await t.pump();service.complete();await t.pump();
   t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);await t.pumpAndSettle();
   expect(service.stops,phase=='before'?0:1);expect(api.posts,phase=='before'?1:0);expect(service.writes,phase=='before'?1:0);
  }else{service.complete(BiometricIssue.canceled);await t.pumpAndSettle();}
 }
 await snap(t,key,'$phase/$method-$scene-top-${size.$1}');
 final action=scene=='canceled'||(scene=='background'&&phase=='before')?find.byKey(const ValueKey('biometric-result-primary')):scene=='background'?find.widgetWithText(TextButton,'Try Again'):find.text(phase=='before'?'Preparing secure\ndevice verification.':'Complete verification in\nyour device’s prompt.');
 await t.ensureVisible(action);await t.pump();await snap(t,key,'$phase/$method-$scene-action-${size.$1}');
 await t.pumpWidget(const SizedBox());service.finishPending();await t.pump();
 });}}}
}
