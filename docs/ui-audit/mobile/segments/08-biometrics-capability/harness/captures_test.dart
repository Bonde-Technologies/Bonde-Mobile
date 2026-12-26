import 'dart:io';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/biometrics/presentation/enable_biometrics_screen.dart';
import 'package:bonde/features/biometrics/presentation/widgets/biometric_scan_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../entry_audit_test.dart' as fonts;
import 'enable_biometrics_screen_before.dart' as oldSetup;
import 'biometric_scan_screen_before.dart' as oldScan;
import 'fixtures.dart';
final output='${Directory.current.path}/docs/ui-audit/mobile/segments/08-biometrics-capability';
Future<void> snap(WidgetTester t,GlobalKey key,String name)async{
 await t.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:150));});await t.pumpAndSettle();
 final b=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
 await t.runAsync(()async{final i=await b.toImage(pixelRatio:1);final data=await i.toByteData(format:ui.ImageByteFormat.png);File('$output/$name.png').writeAsBytesSync(data!.buffer.asUint8List());i.dispose();});expect(t.takeException(),isNull);
}
void main(){
 const phase=String.fromEnvironment('PHASE',defaultValue:'before');
 final sizes=[('390x844',const Size(390,844),47.0,34.0,1.0),('320x568',const Size(320,568),20.0,0.0,1.0),('360x640-text150',const Size(360,640),24.0,24.0,1.5),('414x896',const Size(414,896),44.0,34.0,1.0),('430x932-text200',const Size(430,932),59.0,34.0,2.0),('568x320-landscape',const Size(568,320),0.0,24.0,1.0),('600x960-foldable',const Size(600,960),24.0,24.0,1.5),('320x568-text200',const Size(320,568),20.0,0.0,2.0),('844x390-notched',const Size(844,390),0.0,21.0,1.0),('844x390-notched-text200',const Size(844,390),0.0,21.0,2.0)];
 for(final size in sizes){for(final scenario in ['generic','face','fingerprint','no-hardware','not-enrolled','not-ready','unavailable','canceled','temporary-lockout','locked-out']){testWidgets('$phase $scenario ${size.$1}',(t)async{
  SharedPreferences.setMockInitialValues({});await fonts.setup(t);await (FontLoader('Inter')..addFont(Future.value(ByteData.sublistView(File('assets/fonts/Inter-Variable.ttf').readAsBytesSync())))).load();t.view.physicalSize=size.$2;t.view.padding=FakeViewPadding(top:size.$3,bottom:size.$4,left:size.$1.contains('notched')?44:0,right:size.$1.contains('notched')?44:0);
  final service=SyntheticBiometrics(scenario);final api=SyntheticApi();getIt.registerSingleton<BiometricService>(service);addTearDown(()=>getIt.unregister<BiometricService>());
  final scan=['canceled','temporary-lockout','locked-out'].contains(scenario);
  final key=GlobalKey();final router=GoRouter(initialLocation:'/preview',routes:[GoRoute(path:'/preview',builder:(_,__)=>scan?(phase=='before'?oldScan.BiometricScanScreen(method:oldScan.BiometricScanMethod.face,biometricService:service,apiClient:api):BiometricScanScreen(method:BiometricScanMethod.device,biometricService:service,apiClient:api)):(phase=='before'?const oldSetup.EnableBiometricsScreen():EnableBiometricsScreen(biometricService:service))),GoRoute(path:AppRoutes.home,builder:(_,__)=>const Scaffold(body:Text('HOME'))),GoRoute(path:AppRoutes.biometrics,builder:(_,__)=>const Scaffold(body:Text('SETUP')))]);addTearDown(router.dispose);
  await t.pumpWidget(RepaintBoundary(key:key,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),routerConfig:router,builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(size.$5)),child:child!))));await t.pump();await t.pumpAndSettle();
  await snap(t,key,'$phase/$scenario-top-${size.$1}');
  final action=scan?find.byKey(const ValueKey('biometric-result-primary')):find.text('Not Right Now');
  await t.ensureVisible(action);await snap(t,key,'$phase/$scenario-action-${size.$1}');
  expect(service.writes,0);expect(api.posts,0);
  if(!scan)expect(service.prompts,0);
  await t.pumpWidget(const SizedBox());
 });}}
}
